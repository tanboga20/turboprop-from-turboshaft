function results = build_exe(outDir)
%BUILD_EXE Build the executable GearboxDesigner.exe with MATLAB Compiler.
%   build_exe() adds the repository folders to the path (gbd_setup), empties out/exe
%   and builds out/exe/GearboxDesigner.exe from GearboxDesignerMain
%   (compiler.build.standaloneApplication). The compiler does not empty its output
%   folder, so no report of an earlier build (unresolvedSymbols.txt) stays next to the
%   new executable. What the build does not make stays: the user manual
%   Kullanim_Kilavuzu.pdf (KEEP). The executable carries the version of the app (gbd.version).
%   out/ is not part of the repository. Nothing is downloaded or installed here: make_release
%   makes the installer and the other packages, and builds the executable for them.
%   build_exe(outDir) builds into outDir instead, a relative one taken from the
%   repository folder (the compiler would take it from the working folder), and does
%   not remove it first.
%   results = build_exe(...) also returns the build results (compiler.build.Results);
%   results.Files holds the executable.
%
%   The dependency analysis finds the code (GearboxDesigner.m, +gbd, sizing; none of it is
%   called through feval, str2func or eval), the functions of sizing on the path:
%   gbd:build:path when rgb_layout does not come from sizing. Four
%   folders are added whole (AdditionalFiles):
%     data         everything the app reads at run time, by paths built from mfilename,
%                  which the analysis does not follow: the dictionary (strings.csv and
%                  the files of data/strings, one per tool group), the libraries, the
%                  catalogs and tables of the calculators, the flat rating tables
%                  (flat_rating_*.csv), the validation data, the finite element results of
%                  the library engines (data/fea) and their finished designs (data/results,
%                  with the version of the calculation, gbd.results.writeVersion), and the
%                  programs of the Simscape models (below);
%     +gbd/+tools  the pages of the tools: the tool catalog lists a tool only when which
%                  finds the function of its handle, so the folder goes in whole
%                  rather than resting on the analysis alone;
%     +gbd/+calc   the calculators, listed by the catalog in the same way, with their
%                  shared helpers;
%     cad_templates  the scripts CATIA and ANSYS run, copied from there into each job.
%   The executable is a console one
%   (standaloneApplication): the exit code and the output of its self-test
%   (GearboxDesignerMain --selftest) need it, and a command window opens beside the
%   app on a double click. It runs on a computer with MATLAB R2023b
%   whose runtime\win64 folder is on the PATH, without a separate MATLAB Runtime. A
%   computer without MATLAB R2023b needs the MATLAB Runtime R2023b, which the installer of
%   make_release brings along; this has not been tried on such a computer.
%   Building needs MATLAB Compiler; the app itself does not.
%
%   The Simscape Driveline comparison of the torsional dynamics page runs in the
%   executable as a program built from the model of each form of drive train
%   (make_simscape_models('programs'), into data/simscape/programs; a program newer than
%   its model is kept). This needs Simulink, Simscape, Simscape Driveline, Simulink Coder
%   and MATLAB Coder. When one of them is missing, or a program cannot be built, build_exe
%   says so and builds without the programs it could not make; the page then says that this
%   copy has none.

root = fileparts(mfilename('fullpath'));
gbd_setup();
sizing = fullfile(root, 'sizing');
found = which('rgb_layout');
if ~startsWith(found, [sizing filesep], 'IgnoreCase', true)
    error('gbd:build:path', ['rgb_layout must come from %s, not from "%s": another ' ...
        'folder of the path or the working folder holds one.'], sizing, found);
end
if nargin < 1 || isempty(outDir)
    outDir = fullfile(root, 'out', 'exe');
    emptyBut(outDir, {'Kullanim_Kilavuzu.pdf'});   % KEEP: not a build product
else
    outDir = char(outDir);
    if isempty(regexp(outDir, '^([A-Za-z]:)?[\\/]', 'once'))
        outDir = fullfile(root, outDir);
    end
end
buildPrograms();
gbd.results.writeVersion();                         % the executable cannot read its own program files
r = compiler.build.standaloneApplication(fullfile(root, 'GearboxDesignerMain.m'), ...
    'ExecutableName', 'GearboxDesigner', 'ExecutableVersion', [gbd.version() '.0'], ...
    'OutputDir', outDir, ...
    'AdditionalFiles', {fullfile(root, 'data'), fullfile(root, '+gbd', '+tools'), ...
    fullfile(root, '+gbd', '+calc'), fullfile(root, 'cad_templates')});
fprintf('build_exe: %s written\n', strjoin(strrep(cellstr(r.Files), [root filesep], ''), ', '));
if nargout > 0
    results = r;
end
end

function buildPrograms()
% The programs of the Simscape models, or a line that says why there are none.
t = gbd.calc.shared.toolbox('simscape');
why = t.reason_en;
if t.ok && ~(license('test', 'Real-Time_Workshop') && license('test', 'MATLAB_Coder'))
    why = 'Simulink Coder and MATLAB Coder are required.';
end
if isempty(why)
    try
        make_simscape_models('programs');
        return
    catch err
        why = err.message;
    end
end
fprintf('build_exe: without new programs of the Simscape models. %s\n', why);
end

function emptyBut(folder, keep)
% Every file and folder in folder deleted but those named in keep; nothing without
% the folder.
if ~isfolder(folder)
    return
end
for d = reshape(dir(folder), 1, [])
    if any(strcmp(d.name, [{'.', '..'}, keep]))
        continue
    end
    p = fullfile(folder, d.name);
    if d.isdir
        rmdir(p, 's');
    else
        delete(p);
    end
end
end
