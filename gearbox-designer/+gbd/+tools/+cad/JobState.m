classdef JobState < handle
%JOBSTATE What the CAD pages of one window share: the part plan and the CATIA job.
%   S = gbd.tools.cad.JobState.of(ctx) is the one object of the window ctx. It is kept as the
%   result of the tool cad.parts (toolResult), so a new project starts with a new one: a page
%   asks for it each time and keeps no copy.
%
%   designChanged(S, ctx) brings the plan up to date with what the window holds and is quick
%   when nothing has changed:
%     the design                designResult, with its accessory gearbox once that is
%                               calculated (res.agb)
%     the bearings selected     cad.parts, and the last result of calc.bearing
%     the edited parts          cad.partedit (gbd.cad.edit.apply)
%     template and project      cad.numbering
%     the parts ticked off      cad.parts
%     the oil system            drawn unless the user has switched it off (setOil), with the
%                               inputs of calc.lube once that is calculated
%     the exploded view         the room between two parts, cad.assembly (field gap [mm])
%   The numbers are given to the whole plan before parts are left out, so a part keeps its
%   number whatever is ticked.
%
%   The calculator of the bearings holds one calculation at a time. Its selection is therefore
%   kept here for its position, with the duty (loads, speed, bore) it was made for; under
%   another duty it is not used and named in Lost.
%
%   Inputs of the tool cad.parts, as the project file holds them: root, the output folder;
%   exclude, the ids of the parts ticked off with a space between them; bearings, a table with
%   position, designation, d, D, B, catalog_ref and duty; oil, 'off' for a model without the
%   oil system.
%
%   The other methods:
%     setIncluded(S, ctx, id, tf)    a part ticked or not
%     setOil(S, ctx, tf)             the oil system drawn or not. Pages that make their own plan
%                                    of the reducer (loads, life, heat) do not ask for it
%     tf = drawsOil(ctx)             whether it is wanted (static)
%     setRoot(S, ctx, folder)        the output folder
%     folder = rootOf(S, ctx)        that folder, that of the window when it is gone
%     F = selectBearings(S, ctx)     a bearing from the catalogue for every position without
%                                    one; F.found, and F.missing, their names as rows {tr, en}
%     bad = notScriptable(S)         the parts CATIA cannot be told to build: rows {name_tr,
%                                    name_en, operations_tr, operations_en}
%     writeJob(S, root, opts)        gbd.cad.writeJob of Plan
%     runJob(S, opts, fcn)           fcn(Job, opts), by default gbd.cad.runJob
%     exportJob(S, opts, fcn)        fcn(Job, opts), by default gbd.cad.runExport
%     openJob(S, file)               the job of a job.json, compared with its read-back.
%                                    gbd:cad:notJob for any other file
%     tf = isBuilt(S)                whether the parts of the job and its assembly are there
%     tf = isCurrent(S)              whether the job builds the parts of Plan
%     tf = isCurrent(S, 'assembly')  and puts them together as Plan does, the exploded view
%                                    included
%     A = assembly(S)                gbd.cad.assemblyPlan of Plan, [] when a part that others
%                                    sit on is ticked off
%     setGap(S, ctx, mm)             that room; [] for the one of the app
%     s = partState(S, id)           'none' (no job of these parts), 'not_built' (no read-back
%                                    yet: JobState.notBuilt), or the state of the comparison
%     F = drawJob(S, D)              the sheets of the drawing plan D in the job, F of
%                                    gbd.cad.addDrawings
%     readDrawings(S)                compares the drawings CATIA has made with their sheets
%     t = sheetInJob(S, id)          the records of the sheet <id> in the job, '' for none
%   The working folder of a job is cleared (gbd.cad.clearStage) when another job takes its
%   place and when the window closes.

    properties (SetAccess = private)
        All = []                % the numbered plan of every part, [] without a design
        Plan = []               % the same with the parts ticked only
        Mass = []               % gbd.cad.designMass of All; shown, the mass of the other pages [kg]
        Why = {'', ''}          % why there is no plan, {tr, en}
        Failure = []            % the unexpected error of a plan, for the shell
        Numbering               % the warnings of the numbering
        Lost = cell(0, 2)       % the bearings selected for another duty, names {tr, en}
        NoOil = {'', ''}        % why the oil system that is wanted is not drawn, {tr, en}
        Job = []                % gbd.cad.writeJob, or what a job.json holds
        Compare = []            % gbd.cad.compare of the job
        Products = []           % gbd.cad.compareProduct of its products
        Fasteners = []          % gbd.cad.compareFasteners of the one with bolts and pins
        Tree = []               % gbd.cad.compareTree of its assembly
        Exports = []            % gbd.cad.checkExports of its files, [] before an export
        ExportFailed = []       % the export scripts that ended with an error
        Report = []             % gbd.cad.batchReport of the last run
        Drawings = []           % gbd.cad.compareSheet of its drawings, those that were made
        Stopped = {'', ''}      % why the last run ended early or what it had to leave out, {tr, en}
        Ended = false           % whether it ended early
    end

    properties (Access = private)
        Base = []               % the plan of the design with its bearings and edited parts
        Seen = {}               % what Base was made of
        Duties                  % of the bearings of the design: position, duty, names
        DutiesOf = {}           % the design they belong to
        CrownOf = {}            % the housing whose crown was taken last, and its design
        Made = {}               % the plan, its gbd.cad.assemblyPlan and gbd.cad.fastenerPlan
    end

    properties (Constant, Access = private)
        % the types of features gbd.cad.vbs.partScript has a routine for
        SCRIPTED = {'Shaft', 'Groove', 'Pad', 'Fillet', 'Pocket', 'CircPattern', 'CloseSurface', 'Remove', ...
            'Rod', 'Drill', 'Rib', 'Slot'}
    end

    methods (Static)
        function S = of(ctx)
            S = toolResult(ctx, 'cad.parts');
            if ~isa(S, 'gbd.tools.cad.JobState') || ~isvalid(S)
                S = gbd.tools.cad.JobState();
                setToolResult(ctx, 'cad.parts', S);
            end
        end

        function tf = drawsOil(ctx)
            in = toolInputs(ctx, 'cad.parts');
            tf = ~(isstruct(in) && isfield(in, 'oil') && strcmp(in.oil, 'off'));
        end

        function tf = notBuilt(c)
            % Whether CATIA has written nothing about the part of an element of Compare.
            tf = isscalar(c.rows) && strcmp(c.rows.reason_en, gbd.ui.str('cadcompare_no_report', 'en'));
        end
    end

    methods
        function designChanged(S, ctx)
            S.Failure = [];
            S.Numbering = gbd.calc.warn();
            res = designResult(ctx);
            if ~(isstruct(res) && isfield(res, 'ok') && isequal(res.ok, true))
                [S.All, S.Plan, S.Base] = deal([]);
                S.Why = gbd.calc.shared.say('cadpages_no_design');
                return
            end
            try
                B = selections(S, ctx, res);
                um = crownOf(S, ctx, res);
                detail = [];
                if isfield(res, 'detail')
                    detail = res.detail;
                end
                box = [];
                if isfield(res, 'agb')      % the accessory gearbox calculated for this design
                    box = res.agb;
                end
                lube = lubeOf(ctx);
                edits = toolInputs(ctx, 'cad.partedit');
                seen = {res.arch, res.R.best, res.R.in, B, um, detail, box, lube, edits};
                if isempty(S.Base) || ~isequaln(seen, S.Seen)
                    S.Base = [];
                    makeBase(S, res, struct('bearings', B, 'crown', um, 'agb', true, 'edits', {edits}), lube);
                    S.Seen = seen;
                end
            catch err
                [S.All, S.Plan, S.Base] = deal([]);
                say = strsplit(err.message, ' / ');
                if ~startsWith(err.identifier, 'gbd:cad:') || numel(say) ~= 2
                    S.Failure = err;
                    say = {err.message, err.message};
                end
                S.Why = gbd.calc.shared.say('cadpages_plan_failed', say);
                return
            end
            S.Why = {'', ''};
            [P, S.Numbering] = numbered(S.Base, toolInputs(ctx, 'cad.numbering'));
            in = toolInputs(ctx, 'cad.assembly');
            if isstruct(in) && isfield(in, 'gap') && isnumeric(in.gap) && isscalar(in.gap) && in.gap > 0
                P = gbd.cad.explode(P, in.gap);
            end
            S.All = P;
            S.Mass = gbd.cad.designMass(res, P);
            S.Mass.shown = gbd.arch.massOf(res.R.best);
            keep = ~ismember({P.parts.id}, excluded(ctx));
            P.parts = P.parts(keep);
            S.Plan = gbd.cad.partsMass(P);
        end

        % ------------------------------------------------------------ what the user sets

        function setIncluded(S, ctx, id, tf)
            list = setdiff(excluded(ctx), {id}, 'stable');
            if ~tf
                list{end + 1} = id;
            end
            keep(ctx, 'exclude', strjoin(list, ' '));
            designChanged(S, ctx);
        end

        function setOil(S, ctx, tf)
            word = '';                          % on is the default and leaves nothing in the project
            if ~tf
                word = 'off';
            end
            keep(ctx, 'oil', word);
            designChanged(S, ctx);
        end

        function setRoot(~, ctx, folder)
            keep(ctx, 'root', char(folder));
        end

        function setGap(S, ctx, gap)
            in = [];
            if ~isempty(gap)
                in = struct('gap', gap);
            end
            setToolInputs(ctx, 'cad.assembly', in);
            designChanged(S, ctx);
        end

        function A = assembly(S)
            A = [];
            if isempty(S.Plan)
                return
            end
            if isempty(S.Made) || ~isequaln(S.Made{1}, S.Plan)
                S.Made = {S.Plan, gbd.cad.assemblyPlan(S.Plan), gbd.cad.fastenerPlan(S.Plan)};
            end
            A = S.Made{2};
        end

        function X = fasteners(S)
            % The assembly with its bolts and pins, [] when the plan has no assembly or none of them.
            X = [];
            if ~isempty(assembly(S))
                X = S.Made{3};
            end
        end

        function folder = rootOf(~, ctx)
            in = toolInputs(ctx, 'cad.parts');
            folder = '';
            if isstruct(in) && isfield(in, 'root') && isfolder(char(in.root))
                folder = char(in.root);
            end
            if isempty(folder)
                folder = char(outputFolder(ctx));
            end
        end

        function F = selectBearings(S, ctx)
            F = struct('found', 0, 'missing', {cell(0, 2)});
            res = designResult(ctx);
            sets = gbd.calc.bearing.designSets(res);
            T = kept(ctx);
            blank = gbd.calc.defaults(gbd.calc.bearing.spec());
            for k = 1:numel(sets)
                d = S.Duties(k);
                if any(strcmp(T.position, d.position) & strcmp(T.duty, d.duty))
                    continue
                end
                in = blank;
                for f = reshape(fieldnames(sets(k).values), 1, [])
                    in.(f{1}) = sets(k).values.(f{1});
                end
                b = gbd.cad.bearingSelections(in, gbd.calc.bearing.compute(in, 'bore'), res);
                b = b(strcmp({b.position}, d.position));
                if isempty(b)
                    F.missing(end + 1, :) = {d.name_tr, d.name_en};
                else
                    F.found = F.found + 1;
                    T = with(T, b(1), d.duty);
                end
            end
            if F.found > 0
                keep(ctx, 'bearings', T);
                designChanged(S, ctx);
            end
        end

        % ------------------------------------------------------------ the job

        function bad = notScriptable(S)
            bad = cell(0, 4);
            for p = reshape(S.Plan.parts, 1, [])
                try
                    gbd.cad.vbs.partScript(p);
                catch err
                    odd = p.features(~ismember({p.features.type}, S.SCRIPTED));    % without a routine
                    if isempty(odd)
                        rethrow(err);
                    end
                    names = operationNames({odd.name});
                    bad(end + 1, :) = [{p.name_tr, p.name_en}, names]; %#ok<AGROW>
                end
            end
        end

        function writeJob(S, root, opts)
            J = gbd.cad.writeJob(S.Plan, root, opts);
            takeJob(S, J);
            S.Compare = gbd.cad.compare(J.plan, J.stage);
        end

        function runJob(S, opts, fcn)
            if nargin < 3
                fcn = @gbd.cad.runJob;
            end
            R = fcn(S.Job, opts);
            [S.Job, S.Compare, S.Report] = deal(R.job, R.compare, R.report);
            S.Stopped = {R.reason_tr, R.reason_en};
            S.Ended = ended(R);
            if isfield(R, 'products') && ~isempty(R.products)
                [S.Products, S.Tree] = deal(R.products, R.tree);
            end
            if isfield(R, 'fasteners') && ~isempty(R.fasteners)
                S.Fasteners = R.fasteners;
            end
            readDrawings(S);
        end

        function F = drawJob(S, D)
            [S.Job, F] = gbd.cad.addDrawings(S.Job, D);
            readDrawings(S);
        end

        function readDrawings(S)
            S.Drawings = [];
            J = S.Job;
            if isempty(J)
                return
            end
            list = J.scripts(strcmp({J.scripts.kind}, 'drawing'));
            for id = erase({list.partId}, 'drawing_')
                folder = J.user;
                report = fullfile('GeriOkuma', [id{1} '.check.csv']);
                if ~isfile(fullfile(folder, report))
                    folder = J.stage;
                end
                if isfile(fullfile(folder, report))
                    sheet = gbd.cad.drw.readSheetFile(fullfile(J.user, 'Resimler', [id{1} '.sheet.tsv']));
                    C = gbd.cad.compareSheet(sheet, folder);
                    C.id = id{1};
                    S.Drawings = [S.Drawings, C];
                end
            end
        end

        function t = sheetInJob(S, id)
            t = '';
            if ~isempty(S.Job)
                file = fullfile(S.Job.user, 'Resimler', [id '.sheet.tsv']);
                if any(strcmp({S.Job.scripts.partId}, ['drawing_' id])) && isfile(file)
                    t = fileread(file, 'Encoding', 'UTF-8');
                end
            end
        end

        function exportJob(S, opts, fcn)
            if nargin < 3
                fcn = @gbd.cad.runExport;
            end
            before = {'', ''};
            if isfield(opts, 'before')
                before = opts.before;
                opts = rmfield(opts, 'before');
            end
            R = fcn(S.Job, opts);
            [S.Job, S.Exports, S.ExportFailed] = deal(R.job, R.checks, R.failed);
            S.Stopped = strtrim(strcat(before, {' '}, {R.reason_tr, R.reason_en}));
            S.Ended = ended(R);
        end

        function tf = isBuilt(S)
            % Whether every part of the job and its assembly are there, in either folder.
            J = S.Job;
            k = strcmp({J.scripts.kind}, 'part') | strcmp({J.scripts.partId}, 'assembly');
            made = {J.scripts(k).result};
            tf = all(isfile(fullfile(J.stage, made)) | isfile(fullfile(J.user, made)));
        end

        function openJob(S, file)
            J = [];
            try
                J = jsondecode(fileread(file, 'Encoding', 'UTF-8'));
            catch
            end
            if ~(isstruct(J) && isscalar(J) && all(isfield(J, {'name', 'user', 'stage', 'scripts', 'plan'})) ...
                    && isfield(J.plan, 'parts'))
                error('gbd:cad:notJob', 'No CATIA job in %s.', file);
            end
            J.user = fileparts(char(file));             % the folder may have been moved
            takeJob(S, J);
            S.Compare = gbd.cad.compare(J.plan, J.user);
            A = gbd.cad.assemblyPlan(J.plan);
            if ~isempty(A)
                for w = {'normal', 'exploded', 'motion'}
                    if isfile(fullfile(J.user, 'GeriOkuma', [A.(w{1}).file '.csv']))
                        S.Products = [S.Products, gbd.cad.compareProduct(A, J.user, w{1})];
                    end
                end
                file = fullfile(J.user, 'GeriOkuma', [A.normal.file '.csv']);
                if isfile(file)
                    S.Tree = gbd.cad.compareTree(J.plan, file);
                end
                if isfile(fullfile(J.user, 'GeriOkuma', [A.normal.file '-civatali.csv']))
                    S.Fasteners = gbd.cad.compareFasteners(J.plan, J.user);
                end
            end
            readDrawings(S);
            files = dir(fullfile(J.user, 'Aktarım'));
            if any(endsWith({files.name}, {'.stp', '.igs', '.stl', '.dxf'}))
                S.Exports = gbd.cad.checkExports(J);
            end
        end

        function tf = isCurrent(S, what)
            tf = false;
            if isempty(S.Job) || isempty(S.Plan)
                return
            end
            mine = S.Plan.parts;
            job = S.Job.plan.parts;
            if ~iscell(job)
                job = num2cell(job);
            end
            ids = cellfun(@(p) char(p.id), job, 'UniformOutput', false);
            for k = 1:numel(mine)
                j = find(strcmp(ids, mine(k).id), 1);
                if isempty(j) || ~strcmp(job{j}.partNo, mine(k).partNo) ...
                        || ~strcmp(job{j}.material, mine(k).material) ...
                        || ~(abs(job{j}.volume_mm3 / mine(k).volume_mm3 - 1) <= 1e-9)
                    return
                end
                if nargin > 1 && ~samePlaces(job{j}.instances, mine(k).instances)
                    return
                end
            end
            tf = ~isempty(mine) && (nargin < 2 || numel(job) == numel(mine));
        end

        function s = partState(S, id)
            s = 'none';
            if isempty(S.Compare) || ~isCurrent(S)
                return
            end
            c = S.Compare.parts(strcmp({S.Compare.parts.id}, id));
            if isscalar(c)
                s = c.state;
                if gbd.tools.cad.JobState.notBuilt(c)
                    s = 'not_built';
                end
            end
        end

        function delete(S)
            clearJob(S);
        end
    end

    methods (Access = private)
        function makeBase(S, res, opts, lube)
            % The plan of the design. An oil system that cannot be laid out keeps nobody from the
            % rest: the plan is then made without it and NoOil says so.
            S.NoOil = {'', ''};
            if isequal(lube, false)
                S.Base = gbd.cad.partPlan(res, opts);
                return
            end
            whole = opts;
            whole.lube = lube;
            try
                S.Base = gbd.cad.partPlan(res, whole);
            catch err
                S.Base = gbd.cad.partPlan(res, opts);
                S.NoOil = gbd.calc.shared.say('cadpages_oil_failed');
                if ~startsWith(err.identifier, 'gbd:cad:')
                    S.Failure = err;
                end
            end
        end

        function takeJob(S, J)
            if ~isempty(S.Job) && ~strcmp(S.Job.stage, J.stage)
                clearJob(S);
            end
            S.Job = J;
            [S.Report, S.Products, S.Fasteners, S.Tree, S.Exports, S.ExportFailed, S.Drawings] = deal([]);
            S.Stopped = {'', ''};
            S.Ended = false;
        end

        function clearJob(S)
            % The working folder of the job, once everything in it is in the user's folder.
            if ~isempty(S.Job)
                try
                    gbd.cad.clearStage(S.Job);
                catch                                   % a file in use: it stays
                end
            end
        end

        function B = selections(S, ctx, res)
            % The bearings selected for the duties of this design. That of the calculator is
            % kept for its position; one that fits no position goes along for the finding.
            design = {res.arch, res.R.best, res.R.in};
            if ~isequaln(design, S.DutiesOf)
                S.Duties = dutiesOf(res);
                S.DutiesOf = design;
            end
            new = gbd.cad.bearingSelections(toolInputs(ctx, 'calc.bearing'), toolResult(ctx, 'calc.bearing'), res);
            T = kept(ctx);
            before = T;
            for b = new
                d = S.Duties(strcmp({S.Duties.position}, b.position));
                if ~isempty(d)
                    T = with(T, b, d(1).duty);
                end
            end
            if ~isequal(T, before)
                keep(ctx, 'bearings', T);
            end
            S.Lost = cell(0, 2);
            use = false(height(T), 1);
            for k = 1:height(T)
                d = S.Duties(strcmp({S.Duties.position}, T.position{k}));
                use(k) = ~isempty(d) && strcmp(d(1).duty, T.duty{k});
                if ~isempty(d) && ~use(k)
                    S.Lost(end + 1, :) = {d(1).name_tr, d(1).name_en};
                end
            end
            B = [new(strcmp({new.position}, '')), table2struct(T(use, 1:6)).'];
        end

        function um = crownOf(S, ctx, res)
            % The crown of the planets [µm], [] while it is not known. It comes from the page of
            % the housing once that has computed the housing of this design, and is kept with
            % the project; another design needs another one. The parts found on the page of the
            % planet mounts (cad.mounts) come with their own crown.
            um = [];
            if isfield(res, 'detail') && isstruct(res.detail) && isfield(res.detail, 'crown_um') && ~isempty(res.detail.crown_um)
                um = res.detail.crown_um;
                return
            end
            own = gbd.tools.cad.designMark(res);
            in = toolInputs(ctx, 'cad.parts');
            if isstruct(in) && all(isfield(in, {'crown_um', 'crown_of'})) && strcmp(in.crown_of, own)
                um = in.crown_um;
            end
            [page, out] = deal(toolInputs(ctx, 'advanced.housingfea'), toolResult(ctx, 'advanced.housingfea'));
            if ~isstruct(page) || ~isstruct(out) || ~isfield(out, 'rows') || isempty(out.rows) ...
                    || isequaln(S.CrownOf, {page, own})
                return
            end
            S.CrownOf = {page, own};
            c = gbd.calc.housingfea.planetCrown(res, page);
            if ~isempty(c) && ~isequal(c.um, um)
                um = c.um;
                keep(ctx, 'crown_um', um);
                keep(ctx, 'crown_of', own);
            end
        end
    end
end

% ================================================================ local functions

function [P, W] = numbered(P, in)
% The numbers of the parts by the inputs of cad.numbering. A template or a project name that
% cannot be used leaves the numbers of the app and its warnings.
[template, project] = deal([], 'RGB');
if isstruct(in)
    if isfield(in, 'template') && ~isempty(in.template)
        template = in.template;
    end
    if isfield(in, 'project')
        project = in.project;
    end
end
[Q, W] = gbd.cad.numbering(P, template, project);
if any(strcmp({W.severity}, 'error'))
    project = 'RGB';
    [Q, ~] = gbd.cad.numbering(P, [], project);
end
P = Q;
P.project = strtrim(char(project));
if isempty(P.project)
    P.project = 'RGB';
end
end

function tf = samePlaces(a, b)
% Whether two lists of instances stand at the same places, in the assembly and exploded.
if iscell(a)
    a = [a{:}];
end
tf = numel(a) == numel(b);
for k = 1:numel(b) * tf
    tf = tf && norm([a(k).t(:); a(k).explode(:)] - [b(k).t(:); b(k).explode(:)]) < 1e-6;
end
end

function names = operationNames(features)
% The operations of the part editor behind these features, {tr, en}: 'Groove_14' is
% 'Segman kanalı 14' / 'Ring groove 14'.
names = cell(numel(features), 2);
for k = 1:numel(features)
    q = regexp(features{k}, '^([A-Za-z]+)_(\d+)$', 'tokens', 'once');
    names(k, :) = strrep(features([k k]), '_', ' ');
    if ~isempty(q)
        type = lower(regexprep(q{1}, '([a-z])([A-Z])', '$1_$2'));
        if isfield(gbd.ui.str('tr'), ['cadedit_type_' type])
            names(k, :) = gbd.cad.edit.itemName(struct('type', type, 'id', [type q{2}]));
        end
    end
end
names = {strjoin(names(:, 1), ', '), strjoin(names(:, 2), ', ')};
end

function list = excluded(ctx)
in = toolInputs(ctx, 'cad.parts');
list = cell(1, 0);
if isstruct(in) && isfield(in, 'exclude') && ischar(in.exclude) && ~isempty(strtrim(in.exclude))
    list = strsplit(strtrim(in.exclude), ' ');
end
end

function lube = lubeOf(ctx)
% The oil system wanted, as gbd.cad.partPlan takes it: false, true for the default inputs of
% the lubrication calculation, or the user's own once that is calculated.
lube = gbd.tools.cad.JobState.drawsOil(ctx);
if lube && ~isempty(toolResult(ctx, 'calc.lube')) && isstruct(toolInputs(ctx, 'calc.lube'))
    lube = toolInputs(ctx, 'calc.lube');
end
end

function keep(ctx, name, value)
% One input of cad.parts for the project file; an empty one is taken out, and the last one
% leaves no inputs at all, so the project counts as unchanged again.
in = toolInputs(ctx, 'cad.parts');
if ~isstruct(in)
    in = struct();
end
if isempty(value)
    in = rmfield(in, intersect(fieldnames(in), {name}));
else
    in.(name) = value;
end
if isempty(fieldnames(in))
    in = [];
end
setToolInputs(ctx, 'cad.parts', in);
end

function T = kept(ctx)
% The table of the bearings selected, whole or empty.
names = {'position', 'designation', 'd', 'D', 'B', 'catalog_ref', 'duty'};
T = table('Size', [0 7], 'VariableNames', names, ...
    'VariableTypes', {'cell', 'cell', 'double', 'double', 'double', 'cell', 'cell'});
in = toolInputs(ctx, 'cad.parts');
if isstruct(in) && isfield(in, 'bearings') && istable(in.bearings) ...
        && all(ismember(names, in.bearings.Properties.VariableNames)) ...
        && isnumeric(in.bearings.d) && isnumeric(in.bearings.D) && isnumeric(in.bearings.B)
    T = in.bearings(:, names);
    for n = names([1 2 6 7])
        T.(n{1}) = cellstr(T.(n{1}));
    end
end
end

function T = with(T, b, duty)
% The table with the bearing b, in the place of that of its position.
row = cell2table({b.position, b.designation, b.d, b.D, b.B, b.catalog_ref, duty}, ...
    'VariableNames', T.Properties.VariableNames);
k = find(strcmp(T.position, b.position), 1);
if isempty(k)
    T = [T; row];
else
    T(k, :) = row;
end
end

function tf = ended(R)
% Whether a run ended early, by the state gbd.cad.runJob and runExport give.
tf = isfield(R, 'stopped') && ~isempty(R.stopped);
end

function D = dutiesOf(res)
% Of each main bearing of the design: its position in the part plan, its duty as a text and
% its names, in the order of gbd.calc.bearing.designSets.
D = struct('position', {}, 'duty', {}, 'name_tr', {}, 'name_en', {});
sets = gbd.calc.bearing.designSets(res);
if isempty(sets)
    return
end
B = gbd.arch.parts(res).bearings;
positions = regexprep({B.key}, {'^inp_', '_QJ$'}, {'pinion_', '_qj'});
for k = 1:numel(sets)
    v = sets(k).values;
    duty = strtrim(sprintf('%.6g ', v.d_mm, v.n_rpm, v.Fr0_N, v.Fa0_N, v.load_spectrum.share_pct, ...
        v.load_spectrum.Fr_N, v.load_spectrum.Fa_N));
    D(k) = struct('position', positions{k}, 'duty', duty, 'name_tr', sets(k).label_tr, ...
        'name_en', sets(k).label_en);
end
end
