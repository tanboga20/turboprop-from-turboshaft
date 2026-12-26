classdef ExeSmokeTest < matlab.unittest.TestCase
%EXESMOKETEST The trial executable out/exe/GearboxDesigner.exe, run as a program.
%   Each test needs the executable built from the current sources (build_exe). It is
%   skipped (Incomplete) when the file is missing, as in a fresh clone (out/ is not part
%   of the repository), or older than one of the sources: every .m file at the root of
%   the repository and under +gbd, legacy and tests, every file under data. It fails
%   when the runtime\win64 folder of this MATLAB is not on the PATH: the executable could
%   not load mclmcrrt23_2.dll, and the error window of Windows could keep system waiting.
%   testExeSelftest runs the self-test of the executable (GearboxDesignerMain) into a
%   folder whose name has a space, checks its JSON file as MainSelfTest does (the eight
%   checks, the shell's and a calculator's among them; the tools of the menu with the
%   3-D view and a calculator; the mass of the study, [1860 2830 416] valid designs, FEA 10/18) and
%   that the executable ran on this MATLAB installation as its runtime (matlabroot);
%   testExeUsageError runs it with --selftest and no file. While the executable runs, a
%   second MATLAB process (up to about 2 GB) runs beside this one for about a minute.

    methods (Test)
        function testExeSelftest(tc)
            exe = requireExe(tc);
            ref = gbd.run(gbd.lib.studyCase());
            folder = fullfile(newFolder(tc), 'a b');
            mkdir(folder);
            f = fullfile(folder, 'selftest.json');
            % MATLAB runs the command as cmd /D /c "<command>" and cmd removes that outer
            % pair of quotes, so each path is quoted on its own and may hold a space
            [status, out] = system(['"' exe '" --selftest "' f '"']);
            tc.assertEqual(status, 0, out);
            F = verifySelftestJson(tc, f, ref);
            tc.verifyTrue(strcmpi(F.matlabroot, matlabroot), F.matlabroot);
            tc.log(1, ['matlabroot of the executable: ' F.matlabroot]);
        end

        function testExeUsageError(tc)
            exe = requireExe(tc);
            [status, out] = system(['"' exe '" --selftest']);
            tc.verifyNotEqual(status, 0, out);
            % a line of the usage text: the message of cmd for a command it cannot start
            % quotes the command, so --selftest alone would not show that the exe ran
            tc.verifySubstring(out, '--selftest <file.json>');
        end
    end
end

function exe = requireExe(tc)
% The executable, when it is newer than every source (else the test is skipped), with
% the runtime folder of this MATLAB on the PATH (else the test fails).
root = fileparts(fileparts(mfilename('fullpath')));
exe = fullfile(root, 'out', 'exe', 'GearboxDesigner.exe');
built = dir(exe);
sources = [dir(fullfile(root, '*.m')); dir(fullfile(root, '+gbd', '**', '*.m'));
    dir(fullfile(root, 'sizing', '*.m')); dir(fullfile(root, 'tests', '**', '*.m'));
    dir(fullfile(root, 'tools', '*.m'));
    dir(fullfile(root, 'data', '**'))];
sources = sources(~[sources.isdir]);
if numel(built) ~= 1 || built.datenum <= max([sources.datenum])
    tc.assumeFail('exe missing or older than the sources: build it with build_exe');
end
runtime = fullfile(matlabroot, 'runtime', 'win64');
entries = regexprep(strsplit(getenv('PATH'), pathsep), '\\+$', '');
tc.assertTrue(any(strcmpi(entries, runtime)), sprintf(['%s is not on the PATH: the ' ...
    'executable cannot load mclmcrrt23_2.dll.'], runtime));
end

function F = verifySelftestJson(tc, file, ref)
% The JSON file of a self-test: its fields in order, every one of the eight checks
% passed, the results of the study (ref = gbd.run(gbd.lib.studyCase())): its mass and
% [1860 2830 416] valid designs, the number of the FEA results and the tools of the menu: those of the catalog in menu order, the 3-D view
% and at least one calculator among them.
F = jsondecode(fileread(file, 'Encoding', 'UTF-8'));
tc.assertEqual(fieldnames(F)', {'ok', 'best_mass_kg', 'n_designs', 'fea_results', ...
    'tools', 'checks', 'matlabroot', 'message'});
tc.verifyTrue(F.ok, F.message);
tc.verifyEmpty(F.message);
tc.assertTrue(ref.ok, ref.message_en);
tc.verifyEqual(F.best_mass_kg, gbd.arch.massOf(ref.R.best), 'AbsTol', 1e-9);
tc.verifyEqual(F.best_mass_kg, studyPins().settled, 'AbsTol', 1e-6);
n = reshape(F.n_designs, 1, []);                    % jsondecode makes a number array a column
tc.verifyEqual(n, [1860 2830 416]);
tc.verifyEqual(n, ref.R.n_designs);
tc.verifyEqual(F.fea_results, height(gbd.fea.library('results')));
tc.assertClass(F.tools, 'cell');                    % jsondecode makes a text array a cellstr
tools = reshape(F.tools, 1, []);
tc.verifyTrue(any(strcmp(tools, 'design.view')), 'the menu lacks the 3-D view');
tc.verifyTrue(any(startsWith(tools, 'calc.')), 'the menu lacks a calculator');
T = gbd.tools.catalog();
tc.verifyEqual(tools, {T.id});
tc.assertEqual(fieldnames(F.checks)', {'window', 'study', 'compute', 'formula', 'fea', ...
    'report', 'shell', 'tool'});
for c = fieldnames(F.checks)'
    tc.verifyTrue(F.checks.(c{1}), c{1});
end
end

function folder = newFolder(tc)
f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
folder = f.Folder;
end
