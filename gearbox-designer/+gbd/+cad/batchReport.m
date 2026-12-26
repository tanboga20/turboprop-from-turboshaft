function B = batchReport(P, scripts, runs, C)
%BATCHREPORT What became of each script of a CATIA job, one row per script.
%   B = gbd.cad.batchReport(P, scripts, runs, C)
%     P         the part plan (names and numbers of the parts). Its parts may also be a cell,
%               with an element for a product of the job: id, partNo, name_tr, name_en
%     scripts   struct array in the order they run: file, and partId, the id of the part of P
%               it builds and of its element in C.parts; '' for a script of no part
%     runs      the gbd.cad.runScript results in that order; fewer than scripts, or [], when
%               the job stopped before the last one
%     C         the comparison (gbd.cad.compare), [] without one. Its parts may hold more
%               elements than P, as those of gbd.cad.compareProduct
%
%   B.rows, one element per script:
%     file, id, partNo, name_tr, name_en    partNo and names '' for a script of no part
%     state     'done'      the script ran to its end and everything in CATIA is as planned
%               'partial'   it ran to its end, but the comparison has a finding or something
%                           that could not be evaluated, or there is none
%               'skipped'   it was not run, as the job had stopped, or it left the file as it
%                           was, because the file was already there (exit code 4 and an output
%                           that begins with 'exists;'), or it had nothing to do, as this
%                           CATIA has no parts catalogue (an output that begins with
%                           'no_catalogue;')
%               'error'     it failed, was stopped at the time limit or had no CATIA
%     seconds   duration of the run, NaN for a script that was not run
%     step      the step a failed script was in, '' when not known
%     planned, created, volume_rel, mass_cad_kg   of the comparison, NaN without
%     reason_tr, reason_en   why the state is not 'done', '' for 'done'
%   B.counts: done, partial, skipped, error, total. B.seconds: the time of all runs.
%   B.planned_tr, planned_en: the line of the comparison, 'planned = created: 41/41', ''
%   without one. gbd.cad.writeBatchReport writes B as CSV and Excel.

parts = listOf(P.parts);
scripts = listOf(scripts);
runs = listOf(runs);
results = {};
[B.planned_tr, B.planned_en] = deal('');
if ~isempty(C)
    results = listOf(C.parts);
    [B.planned_tr, B.planned_en] = deal(C.summary.text_tr, C.summary.text_en);
end
rows = cell(1, numel(scripts));
for k = 1:numel(scripts)
    s = scripts{k};
    r = struct('file', s.file, 'id', char(s.partId), 'partNo', '', 'name_tr', '', 'name_en', '', ...
        'state', '', 'seconds', NaN, 'step', '', 'planned', NaN, 'created', NaN, 'volume_rel', NaN, ...
        'mass_cad_kg', NaN, 'reason_tr', '', 'reason_en', '');
    p = withId(parts, r.id);
    if ~isempty(p)
        [r.partNo, r.name_tr, r.name_en] = deal(p.partNo, p.name_tr, p.name_en);
    end
    c = withId(results, r.id);
    why = {};
    if k > numel(runs)
        r.state = 'skipped';
        why = {say('cadbatch_not_run')};
        if ~isempty(runs)
            why = {say('cadbatch_not_run_after', scripts{numel(runs)}.file)};
        end
    else
        run = runs{k};
        [r.seconds, r.step] = deal(run.seconds, run.step);
        for f = {'planned', 'created', 'volume_rel', 'mass_cad_kg'}
            if isfield(c, f{1})
                r.(f{1}) = c.(f{1});
            end
        end
        if run.exitCode == 4 && startsWith(run.stdout, 'exists;')
            r.state = 'skipped';
            why = {say('cadbatch_exists')};
        elseif strcmp(run.status, 'ok') && startsWith(run.stdout, 'no_catalogue;')
            r.state = 'skipped';
            why = {say('cadassembly_catalogue_none')};
        elseif ~strcmp(run.status, 'ok')
            r.state = 'error';
            why = [whyStopped(run), notPassed(c, {'finding'})];
        elseif isempty(c)
            r.state = 'partial';
            why = {say('cadbatch_not_compared')};
        elseif strcmp(c.state, 'pass')
            r.state = 'done';
        else
            r.state = 'partial';
            why = notPassed(c, {'finding', 'not_evaluated'});
        end
    end
    for w = why
        r.reason_tr = strtrim([r.reason_tr ' ' w{1}{1}]);
        r.reason_en = strtrim([r.reason_en ' ' w{1}{2}]);
    end
    rows{k} = r;
end
B.rows = [rows{:}];
for f = {'done', 'partial', 'skipped', 'error'}
    B.counts.(f{1}) = nnz(cellfun(@(r) strcmp(r.state, f{1}), rows));
end
B.counts.total = numel(rows);
B.seconds = sum(cellfun(@(r) r.seconds, runs));
end

function why = whyStopped(run)
% The reasons of a run that is not 'ok'.
switch run.status
    case 'timeout'
        why = {say('cadbatch_timeout', run.seconds)};
    case 'script_error'
        why = {say('cadbatch_script_error', run.exitCode)};
    otherwise                              % no_catia, no_cscript, no_script
        why = {say(['cadbatch_' run.status])};
end
if ~isempty(run.step)
    why{end + 1} = say('cadbatch_step', run.step);
end
if ~isempty(run.stderr)
    why{end + 1} = say('cadbatch_message', regexprep(run.stderr, '\s+', ' '));
end
end

function why = notPassed(c, states)
% The rows of a comparison in one of the states, each with its reason.
why = {};
if ~isempty(c)
    for r = listOf(c.rows)
        if any(strcmp(r{1}.state, states))
            why{end + 1} = {[r{1}.label_tr ': ' r{1}.reason_tr], [r{1}.label_en ': ' r{1}.reason_en]}; %#ok<AGROW>
        end
    end
end
end

function x = withId(list, id)
% The element of a list with this id, [] without one.
x = [];
k = find(cellfun(@(e) strcmp(e.id, id), list), 1);
if ~isempty(k)
    x = list{k};
end
end

function t = say(key, varargin)
t = gbd.calc.shared.say(key, varargin{:});
end
