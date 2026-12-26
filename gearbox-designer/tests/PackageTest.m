classdef PackageTest < matlab.unittest.TestCase
%PACKAGETEST The release packages of make_release.
%   The class setup makes the toolbox once (make_release('mltbx')) in a temporary folder with
%   two stand-in manuals. The tests read the file names, the checksums (against certutil of
%   Windows) and the content of the package, and install the toolbox: in another folder,
%   without the repository on the path, the self-test of the app (GearboxDesignerMain, which is
%   not in the package, copied there) runs on the installed files and finds the study's
%   mass and 5.106 designs (studyPins). The toolbox is uninstalled at the end; a computer
%   that has it installed already skips that test and keeps its own.
%   testExePackages reads the packages of the executable where make_release('exe') has written
%   them (out/release); without them, or when they are older than a source, it is skipped
%   (Incomplete), as ExeSmokeTest skips without an executable.

    properties
        Root
        Folder
        R           % what make_release returned
        Package     % the .mltbx file
    end

    methods (TestClassSetup)
        function makeToolbox(tc)
            tc.assumeEqual(system('git --version'), 0, 'git is not there');
            tc.Root = fileparts(fileparts(mfilename('fullpath')));
            tc.Folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            manual = fullfile(tc.Folder, 'manual');
            mkdir(manual);
            for f = {'Kullanim_Kilavuzu.pdf', 'User_Manual.pdf', 'pages_tr.csv', 'pages_en.csv'}
                writeText(fullfile(manual, f{1}), ['stand-in ' f{1}]);
            end
            before = path;
            tc.R = make_release('mltbx', 'OutDir', fullfile(tc.Folder, 'out'), 'Manual', manual);
            tc.verifyEqual(path, before, 'the path is left as it was');
            tc.Package = fullfile(tc.R.folder, tc.R.files{1});
        end
    end

    methods (Test)
        function testFileNames(tc)
            % no commit was named on which the tests passed: a trial, and its names say so
            v = gbd.version();
            tc.verifyEqual(tc.R.version, v);
            tc.verifyTrue(tc.R.trial);
            tc.verifyNotEmpty(tc.R.reasons);
            tc.verifyEqual(tc.R.files, {['GearboxDesigner-' v '-deneme.mltbx'], ...
                ['Kullanim_Kilavuzu-' v '-deneme.pdf'], ['User_Manual-' v '-deneme.pdf'], 'SHA256SUMS.txt'});
            there = dir(tc.R.folder);
            tc.verifyEqual(sort({there(~[there.isdir]).name}), sort(tc.R.files));
        end

        function testAnotherCommitIsATrial(tc)
            % the tests of another commit do not count, and the folder holds one run only
            folder = fullfile(tc.Folder, 'second');
            mkdir(folder);
            writeText(fullfile(folder, 'GearboxDesigner-0.0.1.mltbx'), 'old');
            writeText(fullfile(folder, 'mine.txt'), 'kept');
            S = make_release('mltbx', 'OutDir', folder, 'Manual', fullfile(tc.Folder, 'none'), ...
                'Tested', '0000000');
            tc.verifyTrue(S.trial);
            tc.verifyTrue(any(contains(S.reasons, '0000000')), strjoin(S.reasons));
            tc.verifyTrue(any(contains(S.reasons, 'User_Manual.pdf')), strjoin(S.reasons));
            tc.verifyFalse(isfile(fullfile(folder, 'GearboxDesigner-0.0.1.mltbx')));
            tc.verifyTrue(isfile(fullfile(folder, 'mine.txt')));
            tc.verifyEqual(S.files, {['GearboxDesigner-' S.version '-deneme.mltbx'], 'SHA256SUMS.txt'});
        end

        function testChecksumsMatch(tc)
            verifySums(tc, tc.R.folder, tc.R.files(1:end - 1));
        end

        function testNothingExtraInThePackage(tc)
            % the files of the app and the manuals, nothing else (packageToolbox adds
            % DesktopToolset.xml, the entry of the Apps tab), and no text naming a folder of this
            % computer or a mail address
            folder = fullfile(tc.Folder, 'unpacked');
            unzip(tc.Package, folder);
            top = fullfile(folder, 'fsroot');
            tc.assertTrue(isfolder(top), 'the package has no fsroot');
            found = dir(fullfile(top, '**'));
            found = found(~[found.isdir]);
            names = strrep(fullfile({found.folder}, {found.name}), [top filesep], '');
            names = strrep(names, filesep, '/');
            tc.verifyTrue(all(ismember({'GearboxDesigner.m', 'gbd_setup.m', 'LICENSE', '+gbd/run.m', ...
                'data/strings.csv', 'data/strings/project.csv', 'data/fea/code.csv', ...
                'sizing/rgb_layout.m', 'manual/Kullanim_Kilavuzu.pdf', 'manual/User_Manual.pdf', ...
                'manual/pages_tr.csv', 'manual/pages_en.csv'}, names)), strjoin(names(1:20)));
            allowed = startsWith(names, {'+gbd/', 'data/', 'sizing/', 'cad_templates/', 'manual/'}) ...
                | ismember(names, {'GearboxDesigner.m', 'gbd_setup.m', 'LICENSE', 'DesktopToolset.xml'});
            tc.verifyEmpty(names(~allowed));
            tc.verifyTrue(ismember('DesktopToolset.xml', names), 'no entry in the Apps tab');
            tc.verifyEmpty(names(~cellfun(@isempty, regexp(names, '(^|/)(tests?/|tools/|test_|\w+Test\.m$|make_|build_)')) ...
                & ~startsWith(names, 'data/')));
            tc.verifyEmpty(names(endsWith(names, {'.asv', '.autosave', '.slxc', '.exe', '.mat'}) ...
                & ~startsWith(names, 'data/')));
            % every .m file the app has in the repository is there
            app = dir(fullfile(tc.Root, '+gbd', '**', '*.m'));
            tc.verifyEqual(nnz(startsWith(names, '+gbd/') & endsWith(names, '.m')), numel(app));
            every = dir(fullfile(folder, '**'));
            here = {tc.Root, getenv('USERPROFILE'), regexprep(tempdir, '[\\/]$', '')};
            here = [here, strrep(here, '\', '/')];
            for f = reshape(every(~[every.isdir]), 1, [])
                [~, ~, ext] = fileparts(f.name);
                if any(strcmpi(ext, {'.m', '.csv', '.xml', '.txt', '.json', '.md', '.rels', '.vbs', '.wsf', '.mlsettings'}))
                    text = fileread(fullfile(f.folder, f.name), 'Encoding', 'UTF-8');
                    tc.verifyFalse(contains(text, here, 'IgnoreCase', true), f.name);
                    tc.verifyEmpty(regexp(text, '[\w.]+@[\w-]+(\.[\w-]+)*\.(com|edu|tr)\>', 'match', 'once'), f.name);
                end
            end
        end

        function testInstalledToolboxRuns(tc)
            had = matlab.addons.toolbox.installedToolboxes();
            tc.assumeFalse(~isempty(had) && any(strcmp({had.Guid}, tc.R.identifier)), ...
                'GearboxDesigner is installed on this computer already');
            was = path;
            start = pwd;
            tc.addTeardown(@() path(was));
            t = matlab.addons.toolbox.installToolbox(tc.Package);
            tc.addTeardown(@() matlab.addons.toolbox.uninstallToolbox(t));
            tc.verifyEqual(t.Name, 'GearboxDesigner');
            tc.verifyEqual(t.Version, tc.R.version);
            % another folder, and nothing of the repository on the path
            work = fullfile(tc.Folder, 'başka klasör');
            mkdir(work);
            copyfile(fullfile(tc.Root, 'GearboxDesignerMain.m'), work);
            pins = studyPins();
            own = strsplit(path, pathsep);
            rmpath(strjoin(own(startsWith(own, tc.Root)), pathsep));
            tc.addTeardown(@() cd(start));
            cd(work);
            clear functions %#ok<CLFUNC> none of the repository's functions kept in memory
            J = GearboxDesignerMain('--selftest', fullfile(work, 'selftest.json'));
            tc.verifyTrue(J.ok, J.message);
            tc.verifyEqual(J.best_mass_kg, pins.settled, 'AbsTol', 1e-6);
            tc.verifyEqual(sum(J.n_designs), pins.designs);
            for f = {'GearboxDesigner', 'gbd.run', 'gbd.ui.str', 'rgb_layout'}
                tc.verifyTrue(contains(which(f{1}), 'Add-Ons'), which(f{1}));
            end
            ran = inmem('-completenames');
            tc.verifyTrue(any(contains(ran, 'Add-Ons') & endsWith(ran, fullfile('+gbd', 'run.m'))));
            tc.verifyEmpty(ran(startsWith(ran, {fullfile(tc.Root, '+gbd'), fullfile(tc.Root, 'sizing')})));
        end

        function testIcon(tc)
            % the icon has a transparent background and the picture makeIcon draws
            file = fullfile(tc.Root, 'release', 'icon.png');
            [c, ~, alpha] = imread(file);
            tc.verifySize(c, [512 512 3]);
            tc.verifyEqual(alpha(1, 1), uint8(0));
            tc.verifyEqual(alpha(256, 256), uint8(255));
            tc.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(tc.Root, 'release')));
            [again, ~, clear] = imread(makeIcon(fullfile(tc.Folder, 'icon.png')));
            tc.verifyLessThanOrEqual(max(abs(double(again(:)) - double(c(:)))), 1);
            tc.verifyLessThanOrEqual(max(abs(double(clear(:)) - double(alpha(:)))), 1);
        end

        function testTexts(tc)
            % what the licence of MathWorks asks of the licence of an application, and the
            % two read-me files with the same steps
            L = readText(fullfile(tc.Root, 'release', 'LICENSE-exe.txt'));
            for part = {'matlabruntime_license_agreement.pdf', 'at least as restrictive', ...
                    'excluded from all liability', 'No warranty', 'may not remove, change or hide', ...
                    '1984-2023 The MathWorks, Inc.'}
                tc.verifySubstring(regexprep(L, '\s+', ' '), part{1});
            end
            tr = readText(fullfile(tc.Root, 'release', 'OKU.txt'));
            en = readText(fullfile(tc.Root, 'release', 'README.txt'));
            for part = {'mclmcrrt23_2.dll', '--selftest', 'https://www.mathworks.com/products/compiler/matlab-runtime.html', ...
                    'LICENSE-exe.txt', 'LICENSE-source.txt', 'SHA256SUMS.txt', 'GearboxDesigner-Baslat.cmd', ...
                    '1984-2023 The MathWorks, Inc.'}
                tc.verifySubstring(tr, part{1});
                tc.verifySubstring(en, part{1});
            end
            tc.verifyEqual(regexp(tr, '(?m)^\d\.', 'match'), regexp(en, '(?m)^\d\.', 'match'));
        end

        function testExePackages(tc)
            folder = fullfile(tc.Root, 'out', 'release', gbd.version());
            z = dir(fullfile(folder, 'GearboxDesigner-*-exe.zip'));
            inst = dir(fullfile(folder, 'GearboxDesigner-*-Kurulum.exe'));
            sources = [dir(fullfile(tc.Root, 'GearboxDesigner*.m')); dir(fullfile(tc.Root, '+gbd', '**', '*.m'));
                dir(fullfile(tc.Root, 'data', '**')); dir(fullfile(tc.Root, 'release', '*'))];
            sources = sources(~[sources.isdir]);
            tc.assumeTrue(isscalar(z) && isscalar(inst) && z.datenum > max([sources.datenum]), ...
                'no packages of the executable newer than the sources: make_release(''exe'')');
            verifySums(tc, folder, {z.name, inst.name});
            files = unzip(fullfile(folder, z.name), fullfile(tc.Folder, 'zip'));
            [~, names, ext] = cellfun(@fileparts, files, 'UniformOutput', false);
            names = strcat(names, ext);
            want = {'GearboxDesigner.exe', 'GearboxDesigner-Baslat.cmd', 'LICENSE-exe.txt', 'LICENSE-source.txt', 'OKU.txt', 'README.txt'};
            tc.verifyEmpty(setdiff(want, names));
            tc.verifyEmpty(setdiff(names, [want, {'Kullanim_Kilavuzu.pdf', 'User_Manual.pdf', ...
                'pages_tr.csv', 'pages_en.csv'}]));
            tc.verifyLessThan(inst.bytes, 200e6);       % the Runtime is not in it
        end
    end
end

% ---------------------------------------------------------------- helpers

function verifySums(tc, folder, files)
% SHA256SUMS.txt of the folder names each of the files with the hash certutil gives.
lines = strsplit(strtrim(readText(fullfile(folder, 'SHA256SUMS.txt'))), newline);
rows = regexp(lines, '^([0-9a-f]{64})  (\S+)$', 'tokens', 'once');
tc.assertFalse(any(cellfun(@isempty, rows)), 'a line is not in the form of sha256sum');
rows = vertcat(rows{:});
for f = files
    k = strcmp(rows(:, 2), f{1});
    tc.assertEqual(nnz(k), 1, f{1});
    [~, out] = system(['certutil -hashfile "' fullfile(folder, f{1}) '" SHA256']);
    tc.verifyEqual(rows{k, 1}, regexp(out, '(?m)^[0-9a-f]{64}(?=\s*$)', 'match', 'once'), f{1});
end
end

function text = readText(file)
text = fileread(file, 'Encoding', 'UTF-8');
end

function writeText(file, text)
fid = fopen(file, 'w', 'n', 'UTF-8');
fprintf(fid, '%s', text);
fclose(fid);
end
