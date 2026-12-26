classdef SettingsTest < matlab.unittest.TestCase
%SETTINGSTEST The settings file of the window (gbd.io.readSettings, writeSettings): the
%   defaults without a file, a damaged file renamed .bad with the defaults used, a
%   file another program holds left as it is, the
%   settings kept through a write and a read, and a window position on no screen
%   replaced by the default.

    properties
        Folder
    end

    methods (TestMethodSetup)
        function makeFolder(tc)
            tc.Folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
        end
    end

    methods (Test)
        function testMissingFileGivesDefaults(tc)
            for file = {fullfile(tc.Folder, 'none.json'), ''}
                S = gbd.io.readSettings(file{1});
                verifyDefaults(tc, S);
                tc.verifyFalse(S.recovered);
            end
            listed = dir(tc.Folder);
            tc.verifyEmpty(setdiff({listed.name}, {'.', '..'}));     % nothing written
        end

        function testCorruptFileRenamedBadAndDefaultsUsed(tc)
            file = fullfile(tc.Folder, 'settings.json');
            writeText(fullfile(tc.Folder, 'settings.json.bad'), 'an earlier bad file');
            writeText(file, '{');
            S = gbd.io.readSettings(file);
            verifyDefaults(tc, S);
            tc.verifyTrue(S.recovered);
            tc.verifyFalse(isfile(file));
            tc.verifyEqual(fileread([file '.bad']), '{');                      % replaced
            % a JSON text that is no object is no settings either
            writeText(file, '[1, 2]');
            S = gbd.io.readSettings(file);
            tc.verifyTrue(S.recovered);
            tc.verifyEqual(fileread([file '.bad']), '[1, 2]');
            % a field of the wrong kind takes its default; the others stay
            writeText(file, '{"lastTool": 5, "menuCollapsed": true, "theme": "dark"}');
            S = gbd.io.readSettings(file);
            tc.verifyFalse(S.recovered);
            tc.verifyEqual(S.lastTool, '');
            tc.verifyTrue(S.menuCollapsed);
            tc.verifyFalse(isfield(S, 'theme'));
        end

        function testLockedFileLeftAsItIs(tc)
            % a file another program holds (no reading, no renaming): the defaults, the
            % file left as it is, nothing said
            tc.assumeTrue(ispc && NET.isNETSupported, 'No .NET to hold the file.');
            file = fullfile(tc.Folder, 'settings.json');
            gbd.io.writeSettings(file, struct('lastTool', 'design.trace'));
            held = System.IO.File.Open(file, System.IO.FileMode.Open, System.IO.FileAccess.ReadWrite, ...
                System.IO.FileShare.None);
            tc.addTeardown(@() held.Close());
            S = gbd.io.readSettings(file);
            verifyDefaults(tc, S);
            tc.verifyFalse(S.recovered);
            tc.verifyFalse(isfile([file '.bad']));
            held.Close();
            tc.verifyEqual(gbd.io.readSettings(file).lastTool, 'design.trace');
        end

        function testRoundTrip(tc)
            file = fullfile(tc.Folder, 'sub', 'settings.json');    % its folder made
            M = get(groot, 'MonitorPositions');
            position = [M(1, 1) + 40, M(1, 2) + 60, 900, 600];
            S = struct('lastTool', 'design.trace', 'menuCollapsed', true, ...
                'collapsedGroups', {{'calc', 'reports'}}, 'windowPosition', position, 'windowMaximized', true);
            gbd.io.writeSettings(file, S);
            R = gbd.io.readSettings(file);
            tc.verifyEqual(R, struct('lastTool', 'design.trace', 'menuCollapsed', true, ...
                'collapsedGroups', {{'calc', 'reports'}}, 'windowPosition', position, ...
                'windowMaximized', true, 'recovered', false));
            S.collapsedGroups = {'calc'};                           % one group, still a list
            S.windowPosition = [];
            gbd.io.writeSettings(file, S);
            R = gbd.io.readSettings(file);
            tc.verifyEqual(R.collapsedGroups, {'calc'});
            tc.verifyEmpty(R.windowPosition);
            listed = dir(fileparts(file));
            tc.verifyEqual(setdiff({listed.name}, {'.', '..'}), {'settings.json'});  % no temporary file
        end

        function testWindowPositionOffScreenFallsBack(tc)
            file = fullfile(tc.Folder, 'settings.json');
            gbd.io.writeSettings(file, struct('windowPosition', [-5000 -5000 800 600]));
            S = gbd.io.readSettings(file);
            tc.verifyEqual(S.windowPosition, gbd.io.readSettings('').windowPosition);
            tc.verifyEmpty(S.windowPosition);
            tc.verifyFalse(S.recovered);
            % a window across the edge of a screen stays where it was
            M = get(groot, 'MonitorPositions');
            position = [M(1, 1) - 400, M(1, 2) + 50, 800, 600];
            gbd.io.writeSettings(file, struct('windowPosition', position));
            tc.verifyEqual(gbd.io.readSettings(file).windowPosition, position);
        end
    end
end

% ---------------------------------------------------------------- helpers

function verifyDefaults(tc, S)
tc.verifyEqual(S.lastTool, '');
tc.verifyFalse(S.menuCollapsed);
tc.verifyEqual(S.collapsedGroups, cell(1, 0));
tc.verifyEmpty(S.windowPosition);
tc.verifyFalse(S.windowMaximized);
end

function writeText(file, text)
fid = fopen(file, 'w', 'n', 'UTF-8');
fprintf(fid, '%s', text);
fclose(fid);
end
