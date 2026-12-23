function R = make_release(what, opts)
%MAKE_RELEASE The release packages: the MATLAB toolbox, the installer, their checksums.
%   R = make_release() writes the packages of the version gbd.version into
%   out/release/<version>; make_release('mltbx') only the toolbox, make_release('exe') only
%   the packages of the executable. <v> is the version:
%     GearboxDesigner-<v>.mltbx        for MATLAB R2023b, Windows: installs the app into the
%                                      Apps tab; no toolbox of MathWorks is needed
%     GearboxDesigner-<v>-Kurulum.exe  for a computer without MATLAB: installs the
%                                      executable and downloads the MATLAB Runtime R2023b
%                                      from MathWorks
%     GearboxDesigner-<v>-exe.zip      the executable alone, for a computer that has MATLAB
%                                      R2023b or its Runtime
%     Kullanim_Kilavuzu-<v>.pdf, User_Manual-<v>.pdf   the user manual
%     SHA256SUMS.txt                   the SHA-256 of each file above, written last: a folder
%                                      without it holds the rest of a run that stopped
%   Packages of an earlier run are deleted from the folder first.
%
%   A trial has "-deneme" after the version in its file names. A run is a trial unless the
%   tracked files are those of the last commit and nothing untracked lies beside them, the
%   whole test suite passed on that commit, which make_release(..., 'Tested', commit) says
%   (its hash, at least 7 digits), the manuals are there, and the executable is built in the
%   same run and holds the program of every Simscape model. R.reasons says what is missing.
%
%   Options:
%     'OutDir'   another folder for the packages
%     'Tested'   the commit on which every test passed
%     'Manual'   the folder of Kullanim_Kilavuzu.pdf, User_Manual.pdf and, for the page of
%                each tool, pages_tr.csv and pages_en.csv; out/manual without it
%     'Exe'      the folder of an executable an earlier run has built (out/release/build);
%                without it the executable is built, into that folder
%
%   R: version, trial, reasons (cell), identifier of the toolbox, folder, files (names, the
%   checksums last).
%
%   The toolbox holds the files the app runs from, as git lists them (inToolbox): no tests,
%   no builders, nothing git ignores. The executable holds what build_exe puts into it; a
%   second MATLAB builds it (buildApp), so that nothing of this user goes into it: build_exe
%   alone gives an executable for this computer, not one to pass on. Before it is packed it
%   must pass its self-test, and its archive must hold every file of data and cad_templates,
%   none of another folder and no name of a folder of this user. The installer downloads the
%   parts of the Runtime that MATLAB Compiler lists (requiredMCRProducts.txt), with that of a
%   toolbox the app calls. 'exe' needs MATLAB Compiler; 'mltbx' needs nothing but git.

arguments
    what {mustBeMember(what, {'all', 'mltbx', 'exe'})} = 'all'
    opts.OutDir {mustBeTextScalar} = ''
    opts.Tested {mustBeTextScalar} = ''
    opts.Manual {mustBeTextScalar} = ''
    opts.Exe {mustBeTextScalar} = ''
end
root = fileparts(mfilename('fullpath'));
was = path;
start = cd(root);
back = onCleanup(@() leave(was, start));
gbd_setup();
R = struct('version', gbd.version(), 'trial', false, 'reasons', {{}}, ...
    'identifier', '71a69743-4f92-45f1-8e15-3bdd4fa3cdad', 'folder', '', 'files', {{}});
manuals = manualFiles(inside(root, opts.Manual, fullfile('out', 'manual')));
R.reasons = [commitReasons(root, char(opts.Tested)), manuals.reasons, ...
    cellfun(@(s) ['The FEA results of the library are out of date (make_fea_results): ' s], gbd.fea.outdated(), ...
    'UniformOutput', false)];
work = tempname();
mkdir(work);
clean = onCleanup(@() rmdir(work, 's'));
if ~strcmp(what, 'mltbx')
    build = fullfile(root, 'out', 'release', 'build');
    if isempty(char(opts.Exe))
        buildApp(root, build);
    else
        build = inside(root, opts.Exe, '');
        R.reasons{end + 1} = 'The executable was not built in this run.';
    end
    R.reasons = [R.reasons, archiveReasons(root, selfTest(build, work))];
end
R.trial = ~isempty(R.reasons);
v = R.version;
if R.trial
    v = [v '-deneme'];
end
R.folder = inside(root, opts.OutDir, fullfile('out', 'release', R.version));
emptyPackages(R.folder);

if ~strcmp(what, 'exe')
    R.files{end + 1} = ['GearboxDesigner-' v '.mltbx'];
    writeToolbox(root, work, R, manuals, fullfile(R.folder, R.files{end}));
end
if ~strcmp(what, 'mltbx')
    names = {['GearboxDesigner-' v '-exe.zip'], ['GearboxDesigner-' v '-Kurulum.exe']};
    writeExePackages(root, work, build, R, manuals, fullfile(R.folder, names));
    R.files = [R.files, names];
end
for m = manuals.pdf
    [~, name] = fileparts(m{1});
    R.files{end + 1} = [name '-' v '.pdf'];
    copyfile(m{1}, fullfile(R.folder, R.files{end}));
end
writeSums(R.folder, R.files);
R.files{end + 1} = 'SHA256SUMS.txt';
fprintf('make_release: %s written to %s\n', strjoin(R.files, ', '), R.folder);
if R.trial
    fprintf('make_release: a trial, not a release: %s\n', strjoin(R.reasons, ' '));
end
end

% ---------------------------------------------------------------- the state of the release

function why = commitReasons(root, tested)
% Why the files are not those of a commit on which every test passed, {} when they are.
why = {};
[s, changes] = git(root, 'status --porcelain -- .');
[t, head] = git(root, 'rev-parse HEAD');
head = strtrim(head);
if s ~= 0 || t ~= 0
    why = {'git does not know the folder.'};
    return
end
if ~isempty(strtrim(changes))
    why{end + 1} = 'The files are not those of the last commit.';
end
if isempty(tested)
    why{end + 1} = 'No commit was given on which every test passed.';
elseif isempty(regexp(tested, '^[0-9a-f]{7,40}$', 'once')) || ~startsWith(head, tested)
    why{end + 1} = sprintf('The tests passed on %s, the last commit is %s.', tested, head(1:7));
end
end

function m = manualFiles(folder)
% The manuals of the folder (pdf, rows), the page tables beside them (pages) and what is missing.
want = {'Kullanim_Kilavuzu.pdf', 'User_Manual.pdf'};
there = @(names) names(cellfun(@(f) isfile(fullfile(folder, f)), names));
m = struct('pdf', {fullfile(folder, there(want))}, ...
    'pages', {fullfile(folder, there({'pages_tr.csv', 'pages_en.csv'}))}, 'reasons', {{}});
if numel(m.pdf) < numel(want)
    m.reasons = {sprintf('%s missing from %s.', strjoin(setdiff(want, there(want)), ' and '), folder)};
end
end

function files = filesOf(root)
% The files of the repository, '/' between folders: the tracked ones and those git would track.
[status, list] = git(root, 'ls-files --cached --others --exclude-standard');
if status ~= 0
    error('gbd:release:git', 'git cannot list the files of %s: %s', root, strtrim(list));
end
files = unique(strtrim(strsplit(strtrim(list), newline)));
files = files(cellfun(@(f) isfile(fullfile(root, f)), files));
end

function [status, out] = git(root, args)
[status, out] = system(['git -c core.quotepath=off -C "' root '" ' args]);
end

% ---------------------------------------------------------------- the MATLAB toolbox

function writeToolbox(root, work, R, manuals, target)
stage = fullfile(work, 'GearboxDesigner');
files = filesOf(root);
for f = files(cellfun(@inToolbox, files))
    copyInto(fullfile(root, f{1}), fullfile(stage, f{1}));
end
for m = [manuals.pdf, manuals.pages]
    [~, name, ext] = fileparts(m{1});
    copyInto(m{1}, fullfile(stage, 'manual', [name ext]));
end
o = matlab.addons.toolbox.ToolboxOptions(stage, R.identifier);
o.ToolboxName = 'GearboxDesigner';
o.ToolboxVersion = R.version;
o.AuthorName = 'Hamit Tanboğa';
o.Summary = 'Preliminary design of turboprop propeller gearboxes';
o.Description = ['Turboprop dişli kutusu ön tasarımı: mimari seçimi, dişli, mil ve rulman ' ...
    'boyutlandırması, hesap araçları ve raporlar; Türkçe ve İngilizce.' newline ...
    'Preliminary design of turboprop propeller gearboxes: choice of the architecture, sizing of ' ...
    'gears, shafts and bearings, calculators and reports; in Turkish and English.'];
o.ToolboxImageFile = fullfile(root, 'release', 'icon.png');
o.ToolboxMatlabPath = {stage, fullfile(stage, 'legacy', 'rgb_sizing')};
o.AppGalleryFiles = fullfile(stage, 'GearboxDesigner.m');
o.MinimumMatlabRelease = 'R2023b';
o.MaximumMatlabRelease = 'R2023b';          % the only release the tests have passed on
o.SupportedPlatforms = struct('Win64', true, 'Glnxa64', false, 'Maci64', false, 'MatlabOnline', false);
o.OutputFile = target;
matlab.addons.toolbox.packageToolbox(o);
end

function tf = inToolbox(f)
% Whether the file f of the repository ('/' between folders) belongs to the toolbox: the app,
% its data (the Simscape models too), the legacy sizing without its test, the templates of
% the CATIA scripts, the licence. gbd_setup stays: the scripts the app writes call it.
tf = any(strcmp(f, {'GearboxDesigner.m', 'gbd_setup.m', 'LICENSE'})) ...
    || startsWith(f, {'+gbd/', 'data/', 'legacy/rgb_sizing/', 'cad_templates/'});
tf = tf && ~strcmp(f, 'legacy/rgb_sizing/test_rgb_sizing.m');
end

% ---------------------------------------------------------------- the executable

function buildApp(root, build)
% The executable, built by a second MATLAB in a folder without the name of the user, with new
% preferences and the path of a new user. MATLAB Compiler puts into the archive the
% preferences of the MATLAB that runs it (the files opened last among them), the full
% name of every source file and what it finds in the add-ons of the user.
if ~license('test', 'Compiler')
    error('gbd:release:compiler', 'The executable needs MATLAB Compiler.');
end
if isfolder(build)
    rmdir(build, 's');
end
place = fullfile(getenv('PUBLIC'), 'GearboxDesigner-build');
if isfolder(place)
    rmdir(place, 's');                      % left by a run that stopped
end
clean = onCleanup(@() rmdir(place, 's'));
for d = {'source', 'prefs', 'temp', 'exe'}
    mkdir(fullfile(place, d{1}));
end
files = filesOf(root);
for f = files(~startsWith(files, {'tests/', 'docs/'}))
    copyInto(fullfile(root, f{1}), fullfile(place, 'source', f{1}));
end
work = fullfile(place, 'temp');
[status, out] = system(sprintf('"%s" -wait -sd "%s" -batch "restoredefaultpath(); build_exe(''%s'')"', ...
    fullfile(matlabroot, 'bin', 'matlab.exe'), fullfile(place, 'source'), fullfile(place, 'exe')), ...
    'MATLAB_PREFDIR', fullfile(place, 'prefs'), 'TEMP', work, 'TMP', work);
fprintf('%s', out);
if status ~= 0 || ~isfile(fullfile(place, 'exe', 'GearboxDesigner.exe'))
    error('gbd:release:build', 'The executable could not be built: %s', strtrim(out));
end
copyfile(fullfile(place, 'exe'), build);
end

function files = selfTest(build, work)
% The self-test of the executable on this computer, with this MATLAB as its Runtime, and the
% files its archive holds, '/' between folders: it unpacks itself into a folder of ours.
file = fullfile(work, 'selftest.json');
cache = fullfile(work, 'cache');
mkdir(cache);
libraries = [fullfile(matlabroot, 'runtime', 'win64') pathsep getenv('PATH')];
[status, out] = system(['"' fullfile(build, 'GearboxDesigner.exe') '" --selftest "' file '"'], ...
    'PATH', libraries, 'MCR_CACHE_ROOT', cache);
if status ~= 0
    error('gbd:release:selftest', 'The self-test of the executable failed: %s', strtrim(out));
end
top = dir(fullfile(cache, 'mcrCache*', '*', 'GearboxDesig'));
if isempty(top)
    error('gbd:release:archive', 'The executable did not unpack itself into %s.', cache);
end
top = fileparts(top(1).folder);
files = dir(fullfile(top, '**'));
files = files(~[files.isdir]);
files = strrep(strrep(fullfile({files.folder}, {files.name}), [top filesep], ''), filesep, '/');
named = files(cellfun(@(f) namesTheUser(fullfile(top, f), work), files));
if ~isempty(named)
    error('gbd:release:archive', 'Files of the executable name a folder of this user: %s', strjoin(named, ', '));
end
end

function tf = namesTheUser(file, work)
% Whether the file holds the name of the user's folder, as text or as UTF-16; a settings file
% (a ZIP) unpacked and a MAT-file written again without compression first.
[~, ~, ext] = fileparts(file);
place = tempname(work);
if strcmp(ext, '.mlsettings')
    parts = unzip(file, place);
elseif strcmp(ext, '.mat')
    S = load(file); %#ok<NASGU> saved
    parts = {[place '.mat']};
    save(parts{1}, '-struct', 'S', '-v6');
else
    parts = {file};
end
[~, name] = fileparts(getenv('USERPROFILE'));
tf = false;
for p = reshape(parts, 1, [])
    fid = fopen(p{1}, 'r');
    text = fread(fid, [1 Inf], '*uint8');
    fclose(fid);
    text = char(text(text ~= 0));
    tf = tf || ~isempty(regexpi(text, ['Users[\\/]+' regexptranslate('escape', name) '\>'], 'once'));
end
end

function why = archiveReasons(root, held)
% The files inside the archive of the executable against those the app needs. An error when a
% data file or a CATIA template is missing, or when a file comes from another folder of
% this computer (it would carry the name of the user); a reason when a Simscape model has
% no program, which the executable runs in its place.
own = 'GearboxDesig/';                      % the name of the main function, cut by the compiler
foreign = held(contains(held, '/') & ~startsWith(held, {own, 'GearboxDesig_', 'toolbox/', '.META/', '.matlab/'}));
if ~isempty(foreign)
    error('gbd:release:archive', 'The executable holds files of another folder: %s', strjoin(foreign, ', '));
end
files = filesOf(root);
want = files(startsWith(files, {'data/', 'cad_templates/'}));
missing = want(~ismember(strcat(own, want), held));
if ~isempty(missing)
    error('gbd:release:archive', 'The executable lacks %s.', strjoin(missing, ', '));
end
models = regexp(files, '^data/simscape/(\w+)\.slx$', 'tokens', 'once');
models = [models{:}];                       % [] without a model
why = {};
if ~isempty(models)
    models = models(~ismember(strcat(own, 'data/simscape/programs/', models, '.exe'), held));
end
if ~isempty(models)
    why = {sprintf('The executable has no program of the Simscape models %s.', strjoin(models, ', '))};
end
end

function writeExePackages(root, work, build, R, manuals, targets)
% The ZIP and the installer: the executable, the texts of release/ and the starter for a PATH
% without the Runtime, the licence of the source code and the manuals. AuthorCompany is what
% Windows shows as the publisher.
app = fullfile(work, ['GearboxDesigner-' R.version]);
from = [{fullfile(build, 'GearboxDesigner.exe')}, ...
    fullfile(root, 'release', {'GearboxDesigner-Baslat.cmd', 'OKU.txt', 'README.txt', 'LICENSE-exe.txt'}), manuals.pdf, manuals.pages];
for f = from
    [~, name, ext] = fileparts(f{1});
    copyInto(f{1}, fullfile(app, [name ext]));
end
copyInto(fullfile(root, 'LICENSE'), fullfile(app, 'LICENSE-source.txt'));
for f = [dir(fullfile(app, '*.txt')); dir(fullfile(app, '*.cmd'))]'
    windowsLines(fullfile(app, f.name));
end
files = dir(app);
files = fullfile(app, {files(~[files.isdir]).name});
zip(targets{1}, app);
icon = fullfile(root, 'release', 'icon.png');
[~, name] = fileparts(targets{2});
inst = fullfile(work, 'installer');
compiler.package.installer(files, fullfile(build, 'requiredMCRProducts.txt'), ...
    'ApplicationName', 'GearboxDesigner', 'Version', R.version, 'InstallerName', name, 'OutputDir', inst, ...
    'RuntimeDelivery', 'web', 'DefaultInstallationDir', 'C:\Program Files\GearboxDesigner', ...
    'Shortcut', fullfile(app, 'GearboxDesigner.exe'), 'AuthorName', 'Hamit Tanboğa', 'AuthorCompany', 'Hamit Tanboğa', ...
    'Summary', 'Turboprop dişli kutusu ön tasarımı / Preliminary design of turboprop propeller gearboxes', ...
    'InstallerIcon', icon, 'AddRemoveProgramsIcon', icon, ...
    'InstallerSplash', onCanvas(icon, [400 400], fullfile(work, 'splash.png')), ...
    'InstallerLogo', onCanvas(icon, [290 112], fullfile(work, 'logo.png')));
movefile(fullfile(inst, [name '.exe']), targets{2});
end

function file = onCanvas(icon, sizes, file)
% The icon in the middle of a white picture of sizes [height width].
[c, ~, alpha] = imread(icon);
q = ceil(size(c, 1) / (min(sizes) - 12));   % whole steps: the mean of q x q pixels
n = floor(size(c, 1) / q);
c = double(c(1:n * q, 1:n * q, :));
alpha = double(alpha(1:n * q, 1:n * q)) / 255;
canvas = 255 * ones([sizes, 3]);
at = floor((sizes - n) / 2);
for k = 1:3
    over = c(:, :, k) .* alpha + 255 * (1 - alpha);
    canvas(at(1) + (1:n), at(2) + (1:n), k) = reshape(mean(mean(reshape(over, q, n, q, n), 1), 3), n, n);
end
imwrite(uint8(round(canvas)), file);
end

% ---------------------------------------------------------------- files

function writeSums(folder, files)
% SHA256SUMS.txt in the form of sha256sum: the hash, two spaces, the name.
lines = cell(size(files));
for k = 1:numel(files)
    lines{k} = sprintf('%s  %s\n', sha256(fullfile(folder, files{k})), files{k});
end
gbd.io.writeAtomic(fullfile(folder, 'SHA256SUMS.txt'), [lines{:}]);
end

function h = sha256(file)
fid = fopen(file, 'r');
if fid < 0
    error('gbd:release:read', 'Cannot read %s.', file);
end
closer = onCleanup(@() fclose(fid));
d = java.security.MessageDigest.getInstance('SHA-256');
while true
    part = fread(fid, 2^24, '*uint8');
    if isempty(part)
        break
    end
    d.update(typecast(part, 'int8'));
end
h = sprintf('%02x', typecast(d.digest(), 'uint8'));
end

function emptyPackages(folder)
% The folder there, without the packages of an earlier run.
if ~isfolder(folder)
    mkdir(folder);
end
for pattern = {'GearboxDesigner-*.mltbx', 'GearboxDesigner-*.exe', 'GearboxDesigner-*.zip', ...
        'Kullanim_Kilavuzu-*.pdf', 'User_Manual-*.pdf', 'SHA256SUMS.txt'}
    for f = reshape(dir(fullfile(folder, pattern{1})), 1, [])
        delete(fullfile(folder, f.name));
    end
end
end

function copyInto(from, to)
if ~isfolder(fileparts(to))
    mkdir(fileparts(to));
end
copyfile(from, to);
end

function windowsLines(file)
% Every line of the text file ended by CR LF, however git wrote it.
fid = fopen(file, 'r');
text = fread(fid, [1 Inf], '*uint8');
fclose(fid);
text = strrep(strrep(char(text), sprintf('\r\n'), newline), newline, sprintf('\r\n'));   % bytes as chars
fid = fopen(file, 'w');
fwrite(fid, uint8(text));
fclose(fid);
end

function p = inside(root, p, default)
% The path p, a relative one taken from root; default without one.
p = char(p);
if isempty(p)
    p = default;
end
if isempty(regexp(p, '^([A-Za-z]:)?[\\/]', 'once'))
    p = fullfile(root, p);
end
end

function leave(was, start)
cd(start);
path(was);
end
