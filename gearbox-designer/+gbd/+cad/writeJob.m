function J = writeJob(P, root, opts)
%WRITEJOB The folders and scripts that build the parts of a plan and their assembly in CATIA.
%   J = gbd.cad.writeJob(P, root)
%   J = gbd.cad.writeJob(P, root, opts)
%
%   P is a numbered part plan (gbd.cad.numbering), root the folder the user has chosen; its
%   name may hold any letter. Two folders of the same new name are made:
%     J.user    <root>\<job>, what the user keeps: Betikler, CAD, Aktarım, Excel, GeriOkuma,
%               ANSYS (gbd.cad.writeMaterials, in the language opts.lang, 'tr' when left out),
%               job.json, run_all.bat and NASIL_CALISTIRILIR.txt
%     J.stage   the ASCII folder CATIA works in (gbd.cad.stagingRoot): Betikler, CAD, Aktarim,
%               GeriOkuma
%   <job> is <project>_<architecture>_<yyyymmdd-HHMMSS> in ASCII, with -01, -02 ... behind
%   it when there is such a folder, so nothing is ever written over.
%   Betikler holds catlib.vbs, one script per part (gbd.cad.vbs.partScript), one per product
%   (gbd.cad.vbs.assemblyScript), one that adds the bolts and pins of the user's parts catalogue
%   (gbd.cad.vbs.fastenerScript), those that export them (gbd.cad.vbs.exportScript) and the
%   one that opens an exported file again (gbd.cad.vbs.reopenScript), in both folders alike; it is also the package
%   for running them by hand with run_all.bat, which copies it to the temporary folder,
%   runs the scripts there and copies the results back.
%   gbd.cad.runJob runs the job from the app.
%   A script that another program takes away while it is written, as a virus scanner may do, is
%   left out and the job is written without it. gbd.cad.lostScripts(J) finds it and says so.
%
%   opts, every field optional: staging and shortPath of gbd.cad.stagingRoot; time, a datetime
%   for the name of the job; products, the products of gbd.cad.assemblyPlan to make, a cellstr,
%   {'normal', 'exploded', 'motion'} when left out, {} for the parts alone. A plan that gives no
%   assembly, as one of a few parts, gets the scripts of its parts. drawings, a
%   gbd.cad.drawingPlan output: its sheets go into the job as well (gbd.cad.addDrawings).
%   Fields of J, which job.json holds as well:
%     name, version (of the app), created (ISO time)
%     user, stage   the two folders
%     scripts       in the order they run: file; kind, 'part', 'assembly' or 'drawing'; partId, the id of
%                   the part or of the product, for a drawing 'drawing_<file of its sheet>'; and
%                   result, the file it makes
%                   ('CAD\RGB-01-001.CATPart')
%     exports       the scripts gbd.cad.runExport runs when the user asks for it: file, partId
%                   ('assembly' for the assembly), name, document and formats
%     plan          P
%   Errors: gbd:cad:staging, gbd:io:write.

if nargin < 3
    opts = struct();
end
if ~isfield(opts, 'lang') || isempty(opts.lang)
    opts.lang = 'tr';
end
if ~isfield(opts, 'time') || isempty(opts.time)
    opts.time = datetime('now');
end
base = gbd.cad.asciiName(sprintf('%s_%s_%s', P.project, P.arch, ...
    char(opts.time, 'yyyyMMdd-HHmmss')));
opts.job = [base '-00'];
staging = gbd.cad.stagingRoot(opts);
name = base;
k = 0;
while isfolder(fullfile(root, name)) || isfolder(fullfile(staging, name))
    k = k + 1;
    name = sprintf('%s-%02d', base, k);
end

files = reshape({P.parts.file}, 1, []);
scripts = struct('file', strcat(files, '.wsf'), 'kind', 'part', 'partId', reshape({P.parts.id}, 1, []), ...
    'result', strcat('CAD\', files, '.CATPart'));
[text, data] = arrayfun(@gbd.cad.vbs.partScript, reshape(P.parts, 1, []), 'UniformOutput', false);
A = gbd.cad.assemblyPlan(P);
if ~isfield(opts, 'products')
    opts.products = {'normal', 'exploded', 'motion'};
end
if isfield(A, 'oil') && any(strcmp(cellstr(opts.products), 'normal'))
    opts.products = [{'oil'}, reshape(cellstr(opts.products), 1, [])];      % the assembly takes it from its file
end
products = reshape(cellstr(opts.products), 1, []);
for w = products(cellfun(@(f) isfield(A, f), products))    % none without a plan for them
    X = A.(w{1});
    scripts(end + 1) = struct('file', [X.file '.wsf'], 'kind', 'assembly', 'partId', X.id, ...
        'result', ['CAD\' X.file '.CATProduct']); %#ok<AGROW>
    [text{end + 1}, data{end + 1}] = gbd.cad.vbs.assemblyScript(X); %#ok<AGROW>
end
X = gbd.cad.fastenerPlan(P);
if ~isempty(X) && any(strcmp({scripts.partId}, 'assembly'))
    scripts(end + 1) = struct('file', [X.file '.wsf'], 'kind', 'assembly', 'partId', X.id, 'result', ['CAD\' X.file '.CATProduct']);
    [text{end + 1}, data{end + 1}] = gbd.cad.vbs.fastenerScript(X);
end
[exports, exportText] = exportScripts(P);
if ~any(strcmp({scripts.partId}, 'assembly'))
    keep = ~strcmp({exports.partId}, 'assembly');
    [exports, exportText] = deal(exports(keep), exportText(keep));
end
J = struct('name', name, 'version', gbd.version(), 'created', char(opts.time, 'yyyy-MM-dd''T''HH:mm:ss'), ...
    'user', fullfile(char(root), name), 'stage', fullfile(staging, name), ...
    'scripts', scripts, 'exports', exports, 'plan', P);

for folder = {'Betikler', 'CAD', 'Aktarım', 'Excel', 'GeriOkuma'}
    makeFolder(fullfile(J.user, folder{1}));
end
to = fullfile(J.user, 'Betikler');
gbd.io.writeAtomic(fullfile(to, 'catlib.vbs'), @(f) copyfile(libraryFile('catlib.vbs'), f, 'f'));
for k = 1:numel(scripts)
    writeScript(fullfile(to, scripts(k).file), text{k}, data{k});
end
for k = 1:numel(exports)
    writeScript(fullfile(to, exports(k).file), exportText{k});
end
writeScript(fullfile(to, 'kontrol.wsf'), gbd.cad.vbs.reopenScript());
[batch, howTo] = jobTexts(J);
gbd.io.writeAtomic(fullfile(J.user, 'run_all.bat'), batch);
gbd.io.writeAtomic(fullfile(J.user, 'NASIL_CALISTIRILIR.txt'), howTo);
gbd.cad.writeMaterials(P, J.user, opts.lang);
gbd.io.writeAtomic(fullfile(J.user, 'job.json'), jsonencode(J, 'PrettyPrint', true));
J = gbd.cad.stageJob(J);
if isfield(opts, 'drawings') && ~isempty(opts.drawings)
    J = gbd.cad.addDrawings(J, opts.drawings);
end
end

function file = libraryFile(name)
file = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'cad_templates', name);
end

function makeFolder(folder)
[ok, why] = mkdir(folder);
if ~ok
    error('gbd:io:write', 'Cannot make the folder %s: %s', folder, why);
end
end
