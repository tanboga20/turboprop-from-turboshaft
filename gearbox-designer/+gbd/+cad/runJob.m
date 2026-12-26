function R = runJob(J, opts)
%RUNJOB Runs the scripts of a CATIA job one after the other and compares what they built.
%   R = gbd.cad.runJob(J)
%   R = gbd.cad.runJob(J, opts)
%
%   J is a gbd.cad.writeJob output, or what job.json holds. The scripts run in J.stage (made
%   again when it is gone), one at a time, in a CATIA that is already open. A script whose
%   file (scripts.result) is there is not run again: a job that has stopped goes on where it
%   stood. A failed script does not stop the job, as the parts do not need each other; the
%   script of a product ends at once when one of its parts is missing.
%   Afterwards, also after a stop, the reports are compared with the plan (gbd.cad.compare,
%   gbd.cad.compareProduct, gbd.cad.compareTree), the results copied to J.user (gbd.cad.collectJob) and the state of every part written to
%   GeriOkuma\kosu-raporu.csv and .xlsx there (gbd.cad.writeBatchReport; each run its own).
%
%   opts, every field optional:
%     kinds       the scripts to run, {'part', 'assembly', 'drawing'} when left out: 'part' alone builds
%                 the parts, 'assembly' alone the products of parts that are there, 'drawing' alone
%                 the drawings of what is there
%     only        the scripts of these partId alone, a cellstr, {} for all
%     progress    called as progress(i, n, file) before script i of n
%     cancel      called without argument between two scripts; true ends the job there, a
%                 running script is never cut off
%     timeout_s   time limit of one script, rule('script_timeout_s')
%     probe       a gbd.cad.probe result, else CATIA is probed first
%     lang        language of that report, 'tr'
%     cscript     another script host (for the tests)
%   Fields of R:
%     job        J, with the working folder in use
%     runs       the gbd.cad.runScript results in the order of J.scripts (of these kinds), as
%                far as the job came; one left out because its file is there has the exit code 4 and the
%                output 'exists;...', which it would have given itself, and 0 s
%     stopped    '' or why the job ended early: 'not_running', 'no_answer', 'timeout',
%                'no_cscript', the states of gbd.cad.probe; 'no_catia' (a script lost CATIA),
%                'no_library' (catlib.vbs, which every script needs, is gone) or 'cancelled'
%     reason_tr, reason_en   that in words with what to do, '' for a whole job. A script that is
%                gone does not end the job, stopped stays '', but the words name it
%     compare    gbd.cad.compare of the plan with the reports of the parts
%     products   gbd.cad.compareProduct of each product of the job, [] without one
%     fasteners  gbd.cad.compareFasteners, [] when the assembly with its bolts was not asked for
%     tree       gbd.cad.compareTree, the parts of the assembly against the parts list; []
%                without an assembly
%     drawings   gbd.cad.compareSheet of each drawing against its data file, [] without one
%     report     gbd.cad.batchReport of the scripts
%     collect    gbd.cad.collectJob
%     files      the two files of the report {csv, xlsx}

if nargin < 2
    opts = struct();
end
default = struct('progress', @(i, n, file) [], 'cancel', @() false, 'timeout_s', [], 'probe', [], ...
    'lang', 'tr', 'cscript', gbd.cad.cscriptPath(), 'kinds', {{'part', 'assembly', 'drawing'}}, 'only', {{}});
for f = fieldnames(default)'
    if ~isfield(opts, f{1}) || isempty(opts.(f{1}))
        opts.(f{1}) = default.(f{1});
    end
end
if isempty(opts.timeout_s)
    opts.timeout_s = gbd.cad.rule('script_timeout_s');
end
R = struct('job', gbd.cad.stageJob(J), 'runs', [], 'stopped', '', 'reason_tr', '', 'reason_en', '', ...
    'compare', [], 'products', [], 'fasteners', [], 'tree', [], 'drawings', [], 'report', [], 'collect', [], 'files', {{}});
J = R.job;
if isempty(opts.probe)
    opts.probe = gbd.cad.probe(struct('cscript', opts.cscript));
end
J.scripts = reshape(J.scripts, 1, []);
wanted = J.scripts(ismember({J.scripts.kind}, cellstr(opts.kinds)) ...
    & (isempty(opts.only) | ismember({J.scripts.partId}, opts.only)));
list = struct('file', {wanted.file}, 'made', cellfun(@(f) {f}, {wanted.result}, 'UniformOutput', false), ...
    'args', {{}}, 'timeout_s', opts.timeout_s);
[R.runs, R.stopped, why] = runScripts(J, list, opts);
[R.reason_tr, R.reason_en] = deal(why{:});
R.compare = gbd.cad.compare(J.plan, J.stage);
[listed, made] = deal(listOf(J.plan.parts), listOf(R.compare.parts));
products = wanted(strcmp({wanted.kind}, 'assembly'));
if ~isempty(products)
    A = gbd.cad.assemblyPlan(J.plan);
    for w = setdiff(fieldnames(A)', {'beside'}, 'stable')      % the pump and the tank are in no product
        X = A.(w{1});
        if any(strcmp({products.partId}, X.id))
            R.products = [R.products, gbd.cad.compareProduct(A, J.stage, w{1})];
            listed{end + 1} = struct('id', X.id, 'partNo', X.file, 'name_tr', X.name_tr, ...
                'name_en', X.name_en); %#ok<AGROW>
        end
    end
    made = [made, listOf(R.products)];
    if any(strcmp({products.partId}, A.normal.id))
        file = {A.normal.file};
        if isfield(A, 'oil')
            file{2} = A.oil.file;
        end
        R.tree = gbd.cad.compareTree(J.plan, fullfile(J.stage, 'GeriOkuma', strcat(file, '.csv')));
    end
    if any(strcmp({products.partId}, 'assembly_fasteners'))
        X = gbd.cad.fastenerPlan(J.plan);
        R.fasteners = gbd.cad.compareFasteners(J.plan, J.stage);
        made{end + 1} = R.fasteners;
        listed{end + 1} = struct('id', X.id, 'partNo', X.file, 'name_tr', X.name_tr, 'name_en', X.name_en);
    end
end
for s = wanted(strcmp({wanted.kind}, 'drawing'))
    file = erase(s.partId, 'drawing_');
    sheet = gbd.cad.drw.readSheetFile(fullfile(J.stage, 'Resimler', [file '.sheet.tsv']));
    C = gbd.cad.compareSheet(sheet, J.stage);
    C.id = s.partId;
    R.drawings = [R.drawings, C];
    p = J.plan.parts(strcmp({J.plan.parts.file}, file));
    if isempty(p)
        p = gbd.cad.assemblyPlan(J.plan).normal;
        p.partNo = file;
    end
    listed{end + 1} = struct('id', s.partId, 'partNo', p(1).partNo, 'name_tr', ...
        sprintf(gbd.ui.str('cadjob_drawing_of', 'tr'), p(1).name_tr), 'name_en', ...
        sprintf(gbd.ui.str('cadjob_drawing_of', 'en'), p(1).name_en)); %#ok<AGROW>
end
made = [made, listOf(R.drawings)];
R.report = gbd.cad.batchReport(struct('parts', {listed}), wanted, R.runs, ...
    struct('parts', {made}, 'summary', R.compare.summary));
R.collect = gbd.cad.collectJob(J);
R.files = gbd.cad.writeBatchReport(R.report, fullfile(J.user, 'GeriOkuma'), 'kosu-raporu', opts.lang);
end
