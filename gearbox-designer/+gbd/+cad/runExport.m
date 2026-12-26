function R = runExport(J, opts)
%RUNEXPORT The parts and the assembly of a CATIA job in the formats of other programs.
%   R = gbd.cad.runExport(J)
%   R = gbd.cad.runExport(J, opts)
%
%   J is a gbd.cad.writeJob output or what job.json holds, its parts and its assembly built
%   (gbd.cad.runJob). The files go to J.user\Aktarım, named after the parts; one that is there
%   is kept. CATIA writes STEP (AP214), IGES and, of a part, STL. The app itself writes the
%   STL of the assembly, from those of the parts at their places, and every DXF: the views of a
%   part, the profile of its teeth, the section of the assembly.
%   Each file is read back (gbd.cad.checkExports). CATIA then opens files again and measures
%   them: the solids of a STEP file against the volumes of the plan, the places in the
%   assembly, the surfaces of an IGES file against the area of the part. Every file has a time
%   limit of its own, as a message of CATIA that waits for an answer would hold the job up.
%
%   opts, every field optional:
%     formats   cellstr of 'stp', 'igs', 'stl', 'dxf', all when left out. For 'dxf' alone no
%               CATIA is needed
%     reopen    'assembly' (the default: the STEP file of the assembly, which holds the solids
%               of all parts, and the IGES files of the parts), 'all' (the STEP file of each
%               part too; CATIA leaves a small window open for each) or 'none'
%     include   ids of the parts, 'assembly' for the assembly; all when left out
%     lang      of the texts in the DXF files, 'tr'
%     reopen_timeout_s   time limit for one file opened again, rule('reopen_timeout_s')
%     progress, cancel, timeout_s, probe, cscript   of gbd.cad.runJob
%   Fields of R:
%     job       J, with the working folder in use
%     runs      gbd.cad.runScript results
%     stopped, reason_tr, reason_en   as gbd.cad.runJob has them; stopped is 'not_built' when
%               nothing of the job has been built yet, 'older_job' when another version of the app
%               wrote its folder (gbd.cad.olderJob)
%     failed    scripts that ended with an error: file, reason_tr, reason_en
%     checks    gbd.cad.checkExports
%     collect   gbd.cad.collectJob

if nargin < 2
    opts = struct();
end
default = struct('formats', {{'stp', 'igs', 'stl', 'dxf'}}, 'reopen', 'assembly', 'include', {{}}, 'lang', 'tr', ...
    'progress', @(i, n, file) [], 'cancel', @() false, 'timeout_s', gbd.cad.rule('script_timeout_s'), ...
    'reopen_timeout_s', gbd.cad.rule('reopen_timeout_s'), 'probe', [], 'cscript', gbd.cad.cscriptPath());
for f = fieldnames(default)'
    if ~isfield(opts, f{1}) || isempty(opts.(f{1}))
        opts.(f{1}) = default.(f{1});
    end
end
formats = cellstr(opts.formats);
R = struct('job', gbd.cad.stageJob(J), 'runs', [], 'stopped', '', 'reason_tr', '', 'reason_en', '', ...
    'failed', struct('file', {}, 'reason_tr', {}, 'reason_en', {}), 'checks', [], 'collect', []);
J = R.job;
[list, text] = exportScripts(J.plan);
if ~isempty(opts.include)
    keep = ismember({list.partId}, opts.include);
    [list, text] = deal(list(keep), text(keep));
end

if any(ismember(formats, {'stp', 'igs', 'stl'}))
    built = arrayfun(@(s) isfile(fullfile(J.stage, 'CAD', s.document)), list);
    older = gbd.cad.olderJob(J);
    if ~isempty(older{1})
        [R.stopped, R.reason_tr, R.reason_en] = deal('older_job', older{:});
    elseif ~any(built)
        why = gbd.calc.shared.say('cadexport_not_built');
        [R.stopped, R.reason_tr, R.reason_en] = deal('not_built', why{:});
    else
        run = exporting(J, list(built), text(built), formats, opts.timeout_s);
        run = [run, reopening(J, list(built), formats, opts)];
        if isempty(opts.probe) && ~isempty(run)
            opts.probe = gbd.cad.probe(struct('cscript', opts.cscript));
        end
        [R.runs, R.stopped, why] = runScripts(J, run, opts);
        [R.reason_tr, R.reason_en] = deal(why{:});
        for k = 1:numel(R.runs)
            if any(strcmp(R.runs(k).status, {'script_error', 'no_script'})) && R.runs(k).exitCode ~= 4
                R.failed(end + 1) = failure(run(k), R.runs(k));
            end
        end
    end
end
R.collect = gbd.cad.collectJob(J);
to = fullfile(J.user, 'Aktarım');
if any(strcmp(formats, 'stl')) && any(strcmp({list.partId}, 'assembly'))
    assemblyStl(J, to);
end
if any(strcmp(formats, 'dxf'))
    drawings(J, list, to, opts.lang);
end
R.checks = gbd.cad.checkExports(J, formats, opts.include);
end

function run = exporting(J, list, text, formats, timeout_s)
% The scripts that write the files, for runScripts. They are written anew when the working
% folder does not have them, as in a job of an earlier version.
run = struct('file', {}, 'made', {}, 'args', {}, 'timeout_s', {});
for k = 1:numel(list)
    s = list(k);
    want = intersect(s.formats, formats, 'stable');
    if isempty(want)
        continue
    end
    file = fullfile(J.stage, 'Betikler', s.file);
    if ~isfile(file)
        addScript(J, s.file, text{k});
    end
    run(end + 1) = struct('file', s.file, 'made', {strcat('Aktarim\', s.name, '.', want)}, 'args', {want}, ...
        'timeout_s', timeout_s); %#ok<AGROW>
end
end

function run = reopening(J, list, formats, opts)
% The files to be opened again, one run of kontrol.wsf each.
run = struct('file', {}, 'made', {}, 'args', {}, 'timeout_s', {});
what = opts.reopen;
if strcmp(what, 'none')
    return
end
names = {};
for s = list
    whole = strcmp(s.partId, 'assembly');
    if any(strcmp(formats, 'stp')) && (whole || strcmp(what, 'all'))
        names{end + 1} = [s.name '.stp']; %#ok<AGROW>
    end
    if any(strcmp(formats, 'igs')) && ~whole
        names{end + 1} = [s.name '.igs']; %#ok<AGROW>
    end
end
file = fullfile(J.stage, 'Betikler', 'kontrol.wsf');
if ~isempty(names) && ~isfile(file)
    addScript(J, 'kontrol.wsf', gbd.cad.vbs.reopenScript());
end
for n = names
    report = fullfile(J.stage, 'GeriOkuma', ['kontrol-' strrep(n{1}, '.', '-') '.csv']);
    done = {'-'};
    if isfile(report) && gbd.cad.readback(report).complete
        done = {['GeriOkuma\kontrol-' strrep(n{1}, '.', '-') '.csv']};
    end
    run(end + 1) = struct('file', 'kontrol.wsf', 'made', {done}, 'args', {n}, ...
        'timeout_s', opts.reopen_timeout_s); %#ok<AGROW>
end
end

function f = failure(s, r)
% Why a script ended with an error, with what CATIA said.
name = s.file;
if strcmp(name, 'kontrol.wsf')
    name = s.args{1};
end
if strcmp(r.status, 'no_script')
    why = gbd.calc.shared.say('cadbatch_no_script');
    f = struct('file', name, 'reason_tr', [name ': ' why{1}], 'reason_en', [name ': ' why{2}]);
    return
end
said = strsplit(r.stdout, ';');
if numel(said) < 5
    said = {'', '', r.step, '', strtrim([r.stdout ' ' r.stderr])};
end
why = gbd.calc.shared.say('cadexport_script_failed', name, said{3}, said{5});
f = struct('file', name, 'reason_tr', why{1}, 'reason_en', why{2});
end

function assemblyStl(J, to)
% The STL files of the parts at their places, as one binary file. Not without all of them.
A = gbd.cad.assemblyPlan(J.plan);
if isempty(A)
    return
end
target = fullfile(to, [A.normal.file '.stl']);
places = gbd.cad.placesOf(A);
files = unique({places.file}, 'stable');
from = fullfile(to, strcat(files, '.stl'));
if isfile(target) || ~all(isfile(from))
    return
end
try
    part = cellfun(@gbd.cad.stl.read, from, 'UniformOutput', false);
catch err
    if ~strcmp(err.identifier, 'gbd:cad:stl')
        rethrow(err);
    end
    return                                 % the check of that part says that its file is not whole
end
v = cell(1, numel(places));
for k = 1:numel(v)
    q = places(k);
    x = part{strcmp(files, q.file)};
    v{k} = reshape(reshape(q.M(1:9), 3, 3) * reshape(x, 3, []) + q.M(10:12).', size(x));
end
gbd.cad.stl.write(target, cat(3, v{:}), [A.normal.file ' in mm, ' gbd.version()]);
end

function drawings(J, list, to, lang)
% Every DXF that is not there yet.
P = wholePlan(J.plan);
for s = list
    if strcmp(s.partId, 'assembly')
        put([s.name '-kesit.dxf'], @(f) gbd.cad.assemblyDxf(f, P, lang));
        continue
    end
    p = P.parts(strcmp({P.parts.id}, s.partId));
    if ~gbd.cad.hasSection(p)
        continue
    end
    put([s.name '.dxf'], @(f) gbd.cad.partDxf(f, p, lang));
    if ~isempty(p.gear)
        put([s.name '-profil.dxf'], @(f) gbd.cad.toothDxf(f, p, lang));
    end
end

    function put(name, write)
        if ~isfile(fullfile(to, name))
            write(fullfile(to, name));
        end
    end
end
