classdef AboutTest < matlab.unittest.TestCase
%ABOUTTEST The About window and the error report: the version and the release notes of
%   data/changelog.csv in both languages and without dates, the error report (a ZIP of
%   report.json and the settings) with the user name and the user profile folder masked
%   wherever they stood, a report without an error, and the About window (on a
%   stand-in context) showing the version, the notes, the licence and the copyright line of
%   MATLAB, and writing the report.

    properties
        Folder
    end

    methods (TestMethodSetup)
        function makeFolder(tc)
            tc.Folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
        end
    end

    methods (Test)
        function testVersionMatchesTheChangelog(tc)
            v = gbd.version();
            tc.verifyClass(v, 'char');
            tc.verifyMatches(v, '^\d+\.\d+\.\d+$');
            T = changelogRows();
            tc.verifyEqual(char(T.version(end)), v);
            tc.verifyEqual(v, '1.0.0');
        end

        function testChangelogInBothLanguages(tc)
            T = changelogRows();
            tc.verifyEqual(cellstr(T.version).', {'0.1.0', '0.2.0', '0.3.0', '0.4.0', '1.0.0'});
            parts = cellfun(@(s) str2double(strsplit(s, '.')), cellstr(T.version), 'UniformOutput', false);
            for k = 2:numel(parts)                                  % rising versions
                d = parts{k} - parts{k - 1};
                tc.verifyGreaterThan(d(find(d ~= 0, 1)), 0, char(T.version(k)));
            end
            for k = 1:height(T)
                for lang = {'tr', 'en'}
                    s = char(T.(lang{1})(k));
                    tc.verifyNotEmpty(strtrim(s), char(T.version(k)));
                    tc.verifyEmpty(regexp(s, '\d{4}', 'once'), [char(T.version(k)) ': no year']);
                end
                tc.verifyEmpty(regexp(char(T.en(k)), '[ığşçöüİĞŞÇÖÜ]', 'once'), char(T.version(k)));
            end
            for lang = {'tr', 'en'}                                 % the page, newest first
                html = gbd.about.changelog(lang{1});
                at = cellfun(@(v) strfind(html, sprintf(gbd.ui.str('project_about_version', lang{1}), v)), ...
                    cellstr(T.version));
                tc.verifyEqual(at, sort(at, 'descend'), lang{1});
                tc.verifySubstring(html, gbd.ui.esc(char(T.(lang{1})(end))));
            end
        end

        function testReadmeAndReleaseNotesCarryTheVersion(tc)
            % the newest section of CHANGELOG.md in both languages, every place of the front pages
            % that names the version (update_readme.m writes it), the manual's PDF they lead to, the
            % picture of the release and the citation file
            root = fileparts(fileparts(mfilename('fullpath')));
            v = gbd.version();
            text = strrep(fileread(fullfile(root, 'CHANGELOG.md'), 'Encoding', 'UTF-8'), sprintf('\r'), '');
            notes = strsplit(text, [newline '## ']);
            tc.verifyNumElements(notes, 3);                         % the title, Türkçe, English
            for part = notes(2:end)
                tc.verifyEqual(regexp(part{1}, '(?m)^### (\S+)', 'tokens', 'once'), {v});
            end
            for page = {'README.md', 'README.tr.md'}
                text = fileread(fullfile(root, page{1}), 'Encoding', 'UTF-8');
                shown = [regexp(text, '<!-- sayi:version -->(.*?)<!-- /sayi -->', 'tokens'), ...
                    regexp(text, '(?:User_Manual|Kullanim_Kilavuzu)-([\d.]+)\.pdf', 'tokens')];
                tc.verifyNumElements(shown, 2, page{1});
                tc.verifyEqual(unique([shown{:}]), {v}, 'run update_readme');
            end
            for lang = {'en', 'tr'}                                 % its two texts and the label
                shown = regexp(fileread(fullfile(root, 'docs', 'images', ['badge_release_' lang{1} '.svg'])), ...
                    '\d+\.\d+\.\d+', 'match');
                tc.verifyEqual(shown, {v, v, v}, 'run update_readme');
            end
            cited = regexp(fileread(fullfile(root, 'CITATION.cff')), '(?m)^version: "?([\d.]+)', 'tokens', 'once');
            tc.verifyEqual(cited, {v}, 'the version of CITATION.cff');
        end

        function testErrorReportZipMasksUserAndProfile(tc)
            profile = getenv('USERPROFILE');
            user = getenv('USERNAME');
            tc.assumeNotEmpty(profile, 'USERPROFILE is not set.');
            tc.assumeNotEmpty(user, 'USERNAME is not set.');
            % an error thrown from a file under the profile (the temporary folder is
            % there), its message naming the profile in lower case with '/' and the user
            folder = fullfile(tempname, 'raiser');
            mkdir(folder);
            tc.addTeardown(@() rmdir(fileparts(folder), 's'));
            tc.assumeTrue(startsWith(lower(folder), lower(profile)), 'The temporary folder is not under the profile.');
            writeLines(fullfile(folder, 'raiseInProfile.m'), {'function raiseInProfile(text)', ...
                'error(''gbd:test:masked'', ''%s'', text);', 'end'});
            addpath(folder);
            tc.addTeardown(@() rmpath(folder));
            message = sprintf('Cannot read %s/data/x.csv for %s.', strrep(lower(profile), '\', '/'), user);
            try
                raiseInProfile(message);
            catch err
            end
            tc.assertEqual(err.identifier, 'gbd:test:masked');
            settings = fullfile(tc.Folder, 'settings.json');
            writeLines(settings, {['{"lastTool": "' strrep(profile, '\', '\\') '\\x"}']});
            zipFile = fullfile(tc.Folder, 'report.zip');
            file = gbd.about.errorReport(zipFile, err, settings);
            tc.verifyEqual(file, zipFile);
            texts = zipTexts(tc, zipFile);
            tc.verifyEqual(sort(fieldnames(texts)), {'report_json'; 'settings_json'});
            for f = reshape(fieldnames(texts), 1, [])
                s = texts.(f{1});
                for p = {profile, strrep(profile, '\', '/'), strrep(profile, '\', '\\'), lower(profile)}
                    tc.verifyFalse(contains(s, p{1}, 'IgnoreCase', true), [f{1} ': ' p{1}]);
                end
                tc.verifyEmpty(regexp(s, ['(?i)(?<![A-Za-z0-9])' regexptranslate('escape', user) ...
                    '(?![A-Za-z0-9])'], 'once'), f{1});
                tc.verifySubstring(s, '<USERPROFILE>', f{1});
            end
            R = jsondecode(texts.report_json);
            tc.verifyEqual(fieldnames(R), {'version'; 'matlab'; 'os'; 'computer'; 'error'});
            tc.verifyEqual(R.version, gbd.version());
            tc.verifyEqual(R.matlab.version, version());
            tc.verifyEqual(R.computer, computer());
            tc.verifyEqual(R.error.identifier, 'gbd:test:masked');
            tc.verifySubstring(R.error.message, '<USERPROFILE>/data/x.csv');
            tc.verifySubstring(R.error.message, '<USER>');
            top = R.error.stack(1);
            tc.verifyEqual(top.name, 'raiseInProfile');
            tc.verifyEqual(top.line, 2);
            tc.verifyTrue(startsWith(top.file, '<USERPROFILE>'), top.file);
        end

        function testErrorReportWithoutAnError(tc)
            zipFile = fullfile(tc.Folder, 'report');               % .zip added
            file = gbd.about.errorReport(zipFile, [], '');
            tc.verifyEqual(file, [zipFile '.zip']);
            texts = zipTexts(tc, file);
            tc.verifyEqual(fieldnames(texts), {'report_json'});
            tc.verifyTrue(contains(texts.report_json, '"error": null'));
            R = jsondecode(texts.report_json);
            tc.verifyEmpty(R.error);
            tc.verifyEqual(R.version, gbd.version());
        end

        function testAboutShowsTheMathWorksNotice(tc)
            % the licence of the source code, the address of the app and the copyright line of
            % MATLAB, in both languages; all shown whole (the label is as high as its lines need)
            for lang = {'tr', 'en'}
                ctx = StubContext();
                ctx.Lang = lang{1};
                D = gbd.tools.AboutDialog(ctx, [], '', 'Visible', 'off');
                tc.addTeardown(@delete, D);
                shown = cellstr(D.Notice.Text);
                tc.assertNumElements(shown, 3);
                tc.verifySubstring(shown{1}, 'Hamit Tanboğa');
                tc.verifySubstring(shown{1}, 'BSD 3-Clause');
                tc.verifySubstring(shown{2}, gbd.homepage());
                tc.verifyEqual(shown{3}, 'MATLAB®. © 1984–2023 The MathWorks, Inc.');
                tc.verifyEqual(char(D.Notice.Visible), 'on');
                begun = tic;                        % the window is drawn beside the program
                while D.Notice.Position(4) < 3 * D.Notice.FontSize && toc(begun) < 100
                    drawnow;
                    pause(0.1);
                end
                tc.verifyGreaterThanOrEqual(D.Notice.Position(4), 3 * D.Notice.FontSize);
            end
        end

        function testOneAddress(tc)
            % the front pages, the files for visitors and the release texts write the address of
            % gbd.homepage
            root = fileparts(fileparts(mfilename('fullpath')));
            for file = {'README.md', 'README.tr.md', 'CONTRIBUTING.md', 'CITATION.cff', 'release/OKU.txt', 'release/README.txt', 'release/SURUM-NOTU.md'}
                text = fileread(fullfile(root, file{1}));
                found = regexp(text, 'https://github\.com/tanboga20/[\w-]+', 'match');
                tc.verifyNotEmpty(found, file{1});
                tc.verifyEqual(unique(found), {gbd.homepage()}, file{1});
            end
        end

        function testAboutDialogShowsVersionAndWritesTheReport(tc)
            settings = fullfile(tc.Folder, 'settings.json');
            writeLines(settings, {['{"lastTool": "' strrep(getenv('USERPROFILE'), '\', '\\') '"}']});
            err = MException('gbd:test:about', 'An error for the report.');
            T = changelogRows();
            for lang = {'tr', 'en'}
                ctx = StubContext();
                ctx.Lang = lang{1};
                D = gbd.tools.AboutDialog(ctx, err, settings, 'Visible', 'off');
                tc.addTeardown(@delete, D);
                fig = D.Figure;
                tc.verifyEqual(char(fig.WindowStyle), 'modal');
                tc.verifyEqual(fig.Name, gbd.ui.str('project_about_title', lang{1}));
                tc.verifySubstring(D.VersionText.Text, sprintf(gbd.ui.str('project_about_version', lang{1}), ...
                    gbd.version()));
                tc.verifySubstring(D.Notes.HTMLSource, gbd.ui.esc(char(T.(lang{1})(end))));
                tc.verifyEqual(D.ReportButton.Text, gbd.ui.str('project_about_report', lang{1}));
                % given up: nothing written
                tc.verifyEqual(writeReport(D), '');
                tc.verifyEqual(ctx.SaveAsked.ext, '.zip');
                tc.verifyEqual(ctx.SaveAsked.name, gbd.ui.str('project_about_report_name', lang{1}));
                % the file chosen: the ZIP with the error and the masked settings
                ctx.SaveFile = fullfile(tc.Folder, ['r-' lang{1} '.zip']);
                tc.verifyEqual(writeReport(D), ctx.SaveFile);
                tc.verifyEqual(D.Message.Text, sprintf(gbd.ui.str('project_about_report_written', lang{1}), ...
                    ctx.SaveFile));
                texts = zipTexts(tc, ctx.SaveFile);
                R = jsondecode(texts.report_json);
                tc.verifyEqual(R.error.identifier, 'gbd:test:about');
                tc.verifyEqual(jsondecode(texts.settings_json).lastTool, '<USERPROFILE>');
                % a report that cannot be written is said in red
                ctx.SaveFile = fullfile(tc.Folder, 'none', 'r.zip');
                tc.verifyEqual(writeReport(D), '');
                tc.verifyEqual(D.Message.Text, sprintf(gbd.ui.str('project_about_report_failed', lang{1}), ...
                    ctx.SaveFile));                                 % the dictionary's words
                tc.verifyTrue(D.Message.FontColor(1) > 0.5 && D.Message.FontColor(2) < 0.35);
                close(D);
                tc.verifyFalse(isvalid(fig));
            end
        end
    end
end

% ---------------------------------------------------------------- helpers

function T = changelogRows()
root = fileparts(fileparts(mfilename('fullpath')));
T = gbd.lib.readLibrary(fullfile(root, 'data', 'changelog.csv'), {});
end

function texts = zipTexts(tc, zipFile)
% The files of the ZIP zipFile as texts (UTF-8), by name (the dot an underscore).
folder = fullfile(tc.Folder, ['unzipped-' char(java.util.UUID.randomUUID())]);
names = unzip(zipFile, folder);
texts = struct();
for k = 1:numel(names)
    fid = fopen(names{k}, 'r', 'n', 'UTF-8');
    text = fread(fid, [1 Inf], '*char');
    fclose(fid);
    [~, name, ext] = fileparts(names{k});
    texts.([name '_' ext(2:end)]) = text;
end
end

function writeLines(file, lines)
% The lines (a cell of char) into file, UTF-8.
fid = fopen(file, 'w', 'n', 'UTF-8');
fprintf(fid, '%s\n', lines{:});
fclose(fid);
end
