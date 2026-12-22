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
%   (gbd.cad.vbs.assemblyScript), those that export them (gbd.cad.vbs.exportScript) and the
%   one that opens an exported file again (gbd.cad.vbs.reopenScript), in both folders alike; it is also the package
%   for running them by hand with run_all.bat, which copies it to the temporary folder,
%   runs the scripts there and copies the results back.
%   gbd.cad.runJob runs the job from the app.
%
%   opts, every field optional: staging and shortPath of gbd.cad.stagingRoot; time, a datetime
%   for the name of the job; products, the products of gbd.cad.assemblyPlan to make, a cellstr,
%   {'normal', 'exploded', 'motion'} when left out, {} for the parts alone. A plan that gives no
%   assembly, as one of a few parts, gets the scripts of its parts.
%   Fields of J, which job.json holds as well:
%     name, version (of the app), created (ISO time)
%     user, stage   the two folders
%     scripts       in the order they run: file; kind, 'part' or 'assembly'; partId, the id of
%                   the part or of the product; and result, the file it makes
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
scripts = struct('file', strcat(files, '.vbs'), 'kind', 'part', 'partId', reshape({P.parts.id}, 1, []), ...
    'result', strcat('CAD\', files, '.CATPart'));
text = arrayfun(@gbd.cad.vbs.partScript, reshape(P.parts, 1, []), 'UniformOutput', false);
A = gbd.cad.assemblyPlan(P);
if ~isfield(opts, 'products')
    opts.products = {'normal', 'exploded', 'motion'};
end
if isempty(A)
    opts.products = {};
end
for w = reshape(cellstr(opts.products), 1, [])
    X = A.(w{1});
    scripts(end + 1) = struct('file', [X.file '.vbs'], 'kind', 'assembly', 'partId', X.id, ...
        'result', ['CAD\' X.file '.CATProduct']); %#ok<AGROW>
    text{end + 1} = gbd.cad.vbs.assemblyScript(X); %#ok<AGROW>
end
[exports, exportText] = exportScripts(P);
if isempty(opts.products)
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
gbd.io.writeAtomic(fullfile(to, 'catlib.vbs'), @(f) copyfile(libraryFile(), f, 'f'));
for k = 1:numel(scripts)
    gbd.io.writeAtomic(fullfile(to, scripts(k).file), text{k});
end
for k = 1:numel(exports)
    gbd.io.writeAtomic(fullfile(to, exports(k).file), exportText{k});
end
gbd.io.writeAtomic(fullfile(to, 'kontrol.vbs'), gbd.cad.vbs.reopenScript());
gbd.io.writeAtomic(fullfile(J.user, 'run_all.bat'), batchText(J));
gbd.io.writeAtomic(fullfile(J.user, 'NASIL_CALISTIRILIR.txt'), howToText(J));
gbd.cad.writeMaterials(P, J.user, opts.lang);
gbd.io.writeAtomic(fullfile(J.user, 'job.json'), jsonencode(J, 'PrettyPrint', true));
J = gbd.cad.stageJob(J);
end

function file = libraryFile()
file = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'cad_templates', 'catlib.vbs');
end

function makeFolder(folder)
[ok, why] = mkdir(folder);
if ~ok
    error('gbd:io:write', 'Cannot make the folder %s: %s', folder, why);
end
end

function txt = batchText(J)
% run_all.bat, ASCII. It finds the folder Aktarım by its first letters and takes the short
% name of the temporary folder, so that it holds no letter outside ASCII and CATIA gets none.
% robocopy /XC /XN /XO copies only files that are not there yet; its codes from 8 on are
% errors.
run = strcat('call :run "', [{J.scripts.file}, {J.exports.file}], '" || goto stopped');
txt = strjoin([{'@echo off'
    'setlocal'
    ['rem ' J.name ': builds parts and assembly in a running CATIA V5. CATIA is not started.']
    ['set "JOB=' J.name '"']
    'for %%I in ("%TEMP%") do set "STAGE=%%~sI\GearboxDesigner\cad\%JOB%"'
    'set "HOST=%SystemRoot%\SysWOW64\cscript.exe"'
    'for %%F in (Betikler CAD GeriOkuma) do ('
    '  robocopy "%~dp0%%F" "%STAGE%\%%F" /E /XC /XN /XO >nul'
    '  if errorlevel 8 goto nocopy'
    ')'
    'if not exist "%STAGE%\Aktarim" mkdir "%STAGE%\Aktarim"'}; run(:); {'echo All scripts have run.'
    'goto back'
    ':stopped'
    'echo CATIA V5 is not open or does not answer. Open it and start run_all.bat again.'
    ':back'
    'robocopy "%STAGE%\CAD" "%~dp0CAD" /E /XC /XN /XO /XD tmp >nul'
    'if errorlevel 8 goto nocopy'
    'robocopy "%STAGE%\GeriOkuma" "%~dp0GeriOkuma" /E /XF *.step *.alerts >nul'
    'if errorlevel 8 goto nocopy'
    'for /d %%D in ("%~dp0Aktar*") do robocopy "%STAGE%\Aktarim" "%%D" /E /XC /XN /XO >nul'
    'echo Results: "%~dp0CAD"'
    'pause'
    'exit /b 0'
    ':nocopy'
    'echo Files could not be copied between "%~dp0" and "%STAGE%".'
    'pause'
    'exit /b 1'
    ':run'
    'echo %~1'
    '"%HOST%" //nologo "%STAGE%\Betikler\%~1"'
    'if %ERRORLEVEL%==2 exit /b 2'
    'exit /b 0'
    ''}], sprintf('\r\n'));
end

function txt = howToText(J)
% NASIL_CALISTIRILIR.txt in both languages, with a byte order mark for the Windows editor.
order = strjoin(strcat({'   '}, [{J.scripts.file}, {J.exports.file}]), newline);
part = cell(1, 2);
lang = {'tr', 'en'};
script = {'<betik>', '<script>'};
for k = 1:2
    say = @(key, varargin) sprintf(gbd.ui.str(['cadjob_howto_' key], lang{k}), varargin{:});
    part{k} = strjoin({say('title', J.name), '', say('open'), say('run'), say('hand'), ...
        sprintf('   C:\\Windows\\SysWOW64\\cscript.exe //nologo %s.vbs', script{k}), say('order'), order, ...
        say('back'), say('app')}, newline);
    if any(strcmp({J.scripts.partId}, 'assembly_motion'))
        s = J.scripts(strcmp({J.scripts.partId}, 'assembly_motion'));
        part{k} = [part{k} newline newline sprintf(gbd.ui.str('cadassembly_motion_howto', lang{k}), ...
            extractAfter(s.result, 'CAD\'), gbd.ui.fmt(gbd.cad.rule('motion_turn_s'), lang{k}))];
    end
end
txt = [char(65279) strrep(strjoin(part, sprintf('\n\n%s\n\n', repmat('-', 1, 60))), newline, sprintf('\r\n')) ...
    sprintf('\r\n')];
end
