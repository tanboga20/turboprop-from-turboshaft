function results = build_exe(outDir)
%BUILD_EXE Build the trial executable GearboxDesigner.exe with MATLAB Compiler.
%   build_exe() adds the repository folders to the path (gbd_setup), removes out/exe
%   and builds out/exe/GearboxDesigner.exe from GearboxDesignerMain
%   (compiler.build.standaloneApplication). The compiler does not empty its output
%   folder, so no report of an earlier build (unresolvedSymbols.txt) stays next to the
%   new executable. out/ is not part of the repository; no installer is made, and
%   nothing is downloaded or installed.
%   build_exe(outDir) builds into outDir instead, a relative one taken from the
%   repository folder (the compiler would take it from the working folder), and does
%   not remove it first.
%   results = build_exe(...) also returns the build results (compiler.build.Results);
%   results.Files holds the executable.
%
%   The dependency analysis finds the code (GearboxDesigner.m, +gbd, legacy/rgb_sizing;
%   none of it is called through feval, str2func or eval), the legacy functions on the
%   path: gbd:build:path when rgb_search does not come from legacy/rgb_sizing. Only the
%   data folder is listed, as the data paths are built from mfilename, which the
%   analysis does not follow; the rest of legacy (tests, README, CSV) stays out. The
%   executable is a console one (standaloneApplication): the exit code and the output
%   of its self-test (GearboxDesignerMain --selftest) need it, and a command window
%   opens beside the app on a double click. It runs on a computer with MATLAB R2023b
%   whose runtime\win64 folder is on the PATH, without a separate MATLAB Runtime; a
%   computer without MATLAB R2023b needs the MATLAB Runtime R2023b (not tried).
%   Building needs MATLAB Compiler; the app itself does not.

root = fileparts(mfilename('fullpath'));
gbd_setup();
legacy = fullfile(root, 'legacy', 'rgb_sizing');
found = which('rgb_search');
if ~startsWith(found, [legacy filesep], 'IgnoreCase', true)
    error('gbd:build:path', ['rgb_search must come from %s, not from "%s": another ' ...
        'folder of the path or the working folder holds one.'], legacy, found);
end
if nargin < 1 || isempty(outDir)
    outDir = fullfile(root, 'out', 'exe');
    if isfolder(outDir)
        rmdir(outDir, 's');
    end
else
    outDir = char(outDir);
    if isempty(regexp(outDir, '^([A-Za-z]:)?[\\/]', 'once'))
        outDir = fullfile(root, outDir);
    end
end
r = compiler.build.standaloneApplication(fullfile(root, 'GearboxDesignerMain.m'), ...
    'ExecutableName', 'GearboxDesigner', 'OutputDir', outDir, ...
    'AdditionalFiles', {fullfile(root, 'data')});
fprintf('build_exe: %s written\n', strjoin(strrep(cellstr(r.Files), [root filesep], ''), ', '));
if nargout > 0
    results = r;
end
end
