classdef AcceptanceTest < matlab.unittest.TestCase
%ACCEPTANCETEST The T700-class study from start to finish in the app window.
%   The class setup goes through the study once as a user does, in a hidden window: the
%   library entries and steps 1 to 3 (enterStudy), then Hesapla. The tests check, in
%   turn: that run, and its three outputs written into a temporary folder; that it
%   reproduces the earlier project's Phase 1 search (run_rgb_sizing on the verified
%   step 1.3 inputs, run as LegacyRegressionTest runs it): the same numbers of tooth
%   sets and valid designs, the same selected design and its mass to 1e-9 kg; and the
%   four views of the README (studyScreenshots), written into another temporary folder.
%   The README's copies in docs/screenshots are made by make_screenshots with the same
%   helper; no test writes a tracked file. The visible window (the progress dialog,
%   "Seç…" with uigetdir) is tried by hand.

    properties
        App     % the window with the study entered and computed
    end

    methods (TestClassSetup)
        function goThroughTheStudy(tc)
            tc.App = GearboxDesigner('Visible', 'off');
            tc.addTeardown(@delete, tc.App);
            enterStudy(tc.App);
            compute(tc.App);
        end
    end

    methods (Test)
        function testFlowFromLibraryToOutputs(tc)
            % every step open and nothing in conflict, one run and its result current;
            % then the MATLAB script, the HTML report and the figures into a folder
            app = tc.App;
            tc.verifyEqual(states(app.StepPanels, 'Enable'), {'on', 'on', 'on'});
            tc.verifyEmpty(getConflicts(app));
            tc.verifyEqual(app.RunCount, 1);
            tc.assertNotEmpty(app.Result, app.StatusLabel.Text);
            tc.assertTrue(app.Result.ok, app.StatusLabel.Text);
            tc.verifyFalse(resultsStale(app));
            folder = newFolder(tc);
            script = exportScript(app, folder);
            report = exportReport(app, folder);
            figs = exportFigures(app, folder);
            tc.verifyEqual(script, fullfile(folder, 'gearbox_design.m'));
            tc.verifyEqual(report, fullfile(folder, 'report', 'index.html'));
            tc.verifyEqual(figs, fullfile(folder, 'figures', ...
                {'gearbox_3d.png', 'mass_breakdown.png', 'safety_factors.png'}));
            for f = [{script, report}, figs]
                d = dir(f{1});
                tc.assertNumElements(d, 1, f{1});
                tc.verifyGreaterThan(d.bytes, 1000, f{1});
            end
        end

        function testBestMassEqualsPhase1Search(tc)
            % the run's inputs are the verified step 1.3 inputs, and its search is the
            % earlier project's: as many tooth sets and valid designs, the same selected
            % design and its mass
            res = tc.App.Result;
            tc.assertTrue(~isempty(res) && res.ok, tc.App.StatusLabel.Text);
            tc.verifyEqual(gbd.arch.m1.toLegacyInputs(res.params), rgb_inputs());
            R = phase1Search(tc);
            tc.verifyEqual(res.R.n_sets, R.n_sets);
            tc.verifyEqual(res.R.n_designs, R.n_designs);
            tc.verifyEqual(res.R.best.t, R.best.t);
            tc.verifyEqual(res.R.best.mass.total, R.best.mass.total, 'AbsTol', 1e-9);
        end

        function testFourScreenshots(tc)
            % the views of the README in a temporary folder: each a PNG of the whole
            % window (its shape, at least its size) without a time or text chunk (no
            % date in the file), no two the same; the trace shows the first stage with
            % its formula, the FEA tool FE-06 with its drawn figure
            app = tc.App;
            folder = newFolder(tc);
            files = studyScreenshots(app, folder);
            tc.verifyEqual(files, fullfile(folder, ...
                {'1_inputs_summary.png', '2_view_3d.png', '3_trace.png', '4_fea_t700.png'}));
            window = app.UIFigure.Position(3:4);
            img = cell(1, numel(files));
            for k = 1:numel(files)
                info = imfinfo(files{k});
                tc.verifyEqual(info.Format, 'png', files{k});
                tc.verifyEqual(info.Width / info.Height, window(1) / window(2), 'RelTol', 0.01, files{k});
                tc.verifyGreaterThanOrEqual([info.Width, info.Height], window - 1, files{k});
                types = chunkTypes(files{k});
                tc.verifyEqual(types([1 end]), {'IHDR', 'IEND'}, files{k});
                tc.verifyEmpty(intersect(types, {'tIME', 'tEXt', 'zTXt', 'iTXt'}), files{k});
                img{k} = imread(files{k});
            end
            for j = 1:numel(img) - 1
                for k = j + 1:numel(img)
                    tc.verifyFalse(isequal(img{j}, img{k}), sprintf('views %d and %d are the same', j, k));
                end
            end
            stage1 = find(strcmp({app.Result.trace.id}, 'stage1'));
            tc.verifyEqual(app.TraceTree.SelectedNodes.NodeData, stage1);
            tc.verifySubstring(app.TraceDetail.HTMLSource, 'src="data:image/png;base64,');
            tc.verifyTrue(strcmp(currentTool(app), 'design.fea'));
            tc.verifySubstring(feaDetailHtml(app), 'FE-06');
            tc.verifySubstring(feaDetailHtml(app), 'src="data:image/png;base64,');
        end
    end
end

function R = phase1Search(tc)
% The earlier project's Phase 1 search: run_rgb_sizing on rgb_inputs. Its own tests
% (test_rgb_sizing) read calc/tests/step13_test_cases.csv relative to the working folder,
% so it runs in a temporary folder that has it (removed after the test with the files
% it writes); its printed summary is kept out of the log.
root = fileparts(fileparts(mfilename('fullpath')));
f = tc.applyFixture(matlab.unittest.fixtures.WorkingFolderFixture);
mkdir(fullfile(f.Folder, 'calc', 'tests'));
copyfile(fullfile(root, 'legacy', 'tests', 'step13_test_cases.csv'), fullfile(f.Folder, 'calc', 'tests'));
in = rgb_inputs();                                %#ok<NASGU> used by the evalc expression
out = fullfile(f.Folder, 'out');                  %#ok<NASGU> used by the evalc expression
[~, R] = evalc('run_rgb_sizing(out, in)');
end

function types = chunkTypes(file)
% The types of the chunks of a PNG, in their order.
fid = fopen(file, 'r');
closer = onCleanup(@() fclose(fid));
bytes = fread(fid, Inf, '*uint8').';
types = {};
k = 9;                                              % after the signature
while k + 7 <= numel(bytes)
    types{end + 1} = char(bytes(k + 4:k + 7));      %#ok<AGROW>
    k = k + 12 + double(bytes(k:k + 3)) * [2^24; 2^16; 2^8; 1];
end
end

function s = states(h, prop)
% The on/off states of property prop of the components h, as text.
s = arrayfun(@(x) char(x.(prop)), h, 'UniformOutput', false);
end

function folder = newFolder(tc)
f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
folder = f.Folder;
end
