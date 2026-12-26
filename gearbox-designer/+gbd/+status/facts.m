function F = facts(ctx, L, quick)
%FACTS What the app has kept about the design shown, for the table of its steps (gbd.status.table).
%   F = gbd.status.facts(ctx, L)
%   F = gbd.status.facts(ctx, L, true)   leaves fea [] when the keys of the finite element analyses are
%                                        not known yet: that takes seconds once per design, the rest none
%   for the shell ctx and its log L (gbd.status.Log). F is a struct with
%     res       the design shown with its housing and planet carrier (designResult), [] without one
%     stale     whether an input changed after its run
%     inputs    the texts of the inputs as they are now (gbd.arch.inputTexts)
%     snap      gbd.status.snapshot
%     check     its full check (gbd.audit.run), [] for none
%     limits    the user's own limits (gbd.audit.limits)
%     planets   whether it has a planetary stage
%     sized     whether the housing and the planet carrier were sized for its loads (cad.mounts)
%     other     whether the housing was sized with other bearings than are chosen now (gbd.tools.cad.bearingMark)
%     open      whether the plates of the carrier were left out then (gbd.tools.cad.carriersOpen)
%     box       the accessory gearbox: 1 found, 0 none was found, -1 not calculated
%     oil       whether the oil system is drawn
%     store     the finite element results (gbd.fea.Store)
%     fea       the finite element analyses of the design (gbd.status.feaOf)
%     edits     the edited parts: id, row, name_tr, name_en and weaker, whether the part editor asks for
%               a new strength check
%     job       the CATIA job: mark ('' for none), current, snap (what it was made for), parts and
%               whole (the assembly), struct arrays of row, id and state ('none' before CATIA ran)
%     sheets    its drawings: row, id and state ('not_drawn' before CATIA drew them)
%   It reads what is there and calculates no strength. The keys of the finite element analyses and the
%   plan of an edited part are worked out once per design.

blank = struct('row', {}, 'id', {}, 'state', {});
F = struct('res', [], 'stale', false, 'inputs', struct(), 'snap', [], 'check', [], 'limits', struct(), 'planets', false, ...
    'sized', false, 'other', false, 'open', false, 'store', [], 'box', -1, 'oil', true, 'fea', struct(), 'edits', noEdits(), ...
    'job', struct('mark', '', 'current', false, 'snap', [], 'parts', blank, 'whole', blank), 'sheets', blank);
res = designResult(ctx);
if ~isstruct(res) || ~isfield(res, 'ok') || ~isequal(res.ok, true) || ~isfield(res, 'R') || isempty(res.R.best)
    return
end
F.res = res;
F.stale = designStale(ctx);
F.inputs = currentInputs(ctx);
F.check = designCheck(ctx);
F.limits = ownLimits(ctx);
F.planets = ~isempty(gbd.arch.parts(res).planetary);
edits = toolInputs(ctx, 'cad.partedit');
F.snap = gbd.status.snapshot(res, edits);
m = toolInputs(ctx, 'cad.mounts');
F.sized = isstruct(m) && isfield(m, 'of') && isfield(m, 'walls') && strcmp(m.of, gbd.tools.cad.designMark(res));
F.other = false;
if F.sized
    [~, F.other] = gbd.tools.cad.bearingMark(res, m);
end
F.open = F.sized && gbd.tools.cad.carriersOpen(res, m);
if isfield(res, 'agb') && ~isempty(res.agb)
    F.box = double(isequal(res.agb.found, true));
end
F.oil = gbd.tools.cad.JobState.drawsOil(ctx);
folders = feaFolders(ctx);
F.store = gbd.fea.Store(folders{:});
F.fea = gbd.status.feaOf(res, F.store, F.snap.sized, nargin > 2 && quick);
if ~isempty(fieldnames(F.snap.edits))
    F.edits = weakened(res, edits, F.snap.sized);
end
S = toolResult(ctx, 'cad.parts');
if isa(S, 'gbd.tools.cad.JobState') && isvalid(S) && ~isempty(S.Job)
    [F.job, F.sheets] = jobOf(S, L, F.snap, blank);
end
end

% ---------------------------------------------------------------- the edited parts

function e = noEdits()
e = struct('id', {}, 'row', {}, 'name_tr', {}, 'name_en', {}, 'weaker', {});
end

function e = weakened(res, edits, key)
% The edited parts, and whether one is weaker than the part the design was checked with.
persistent kept
if isempty(kept) || ~strcmp(kept.key, key)
    kept = struct('key', key, 'parts', gbd.cad.partPlan(res).parts);
end
e = noEdits();
for p = reshape(kept.parts, 1, [])
    if ~any(strcmp(p.kind, {'shaft', 'pin', 'gear'})) || ~gbd.cad.edit.takes(p)
        continue
    end
    [E, state] = gbd.cad.edit.load(edits, p);
    if any(strcmp(state, {'edited', 'outdated'}))
        W = gbd.cad.edit.check(E, p);
        e(end + 1) = struct('id', p.id, 'row', gbd.status.rowOf(p), 'name_tr', p.name_tr, 'name_en', p.name_en, ...
            'weaker', any(startsWith({W.code}, 'strength'))); %#ok<AGROW>
    end
end
end

% ---------------------------------------------------------------- the job of CATIA

function [job, sheets] = jobOf(S, L, snap, blank)
% The job counts for the design it was written for: the plan of the pages says so while it is the plan
% of the design shown, the log says so afterwards.
job = struct('mark', S.Job.stage, 'current', false, 'snap', snap, 'parts', blank, 'whole', blank);
sheets = blank;
fits = isCurrent(S);
if fits && isempty(of(L, 'job', job.mark))
    note(L, 'job', job.mark, snap);
end
old = of(L, 'job', job.mark);
if ~isempty(old)
    [job.snap, job.current] = deal(old, fits && isequal(old, snap));
end
parts = S.Job.plan.parts;
if ~iscell(parts)
    parts = num2cell(parts);
end
rows = struct();
for k = 1:numel(parts)
    p = parts{k};
    x = struct('row', gbd.status.rowOf(p), 'id', char(p.id), 'state', 'none');
    drawn = cellfun(@(d) isfile(fullfile(d, 'GeriOkuma', [char(p.file) '.csv'])), {S.Job.stage, S.Job.user});
    if any(drawn) && ~isempty(S.Compare) && any(strcmp({S.Compare.parts.id}, x.id))     % CATIA wrote its report
        x.state = S.Compare.parts(strcmp({S.Compare.parts.id}, x.id)).state;
    end
    job.parts(end + 1) = x;
    rows.(matlab.lang.makeValidName(x.id)) = x.row;
end
if ~isempty(S.Tree)
    job.whole = struct('row', 'whole', 'id', 'assembly', 'state', S.Tree.state);
end
list = S.Job.scripts(strcmp({S.Job.scripts.kind}, 'drawing'));
for id = erase({list.partId}, 'drawing_')
    x = struct('row', 'whole', 'id', id{1}, 'state', 'not_drawn');
    name = matlab.lang.makeValidName(id{1});
    if isfield(rows, name)
        x.row = rows.(name);
    end
    if ~isempty(S.Drawings) && any(strcmp({S.Drawings.id}, id{1}))
        x.state = S.Drawings(strcmp({S.Drawings.id}, id{1})).state;
    end
    sheets(end + 1) = x; %#ok<AGROW>
end
end
