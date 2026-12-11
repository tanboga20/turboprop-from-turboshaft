classdef AcceptanceTest < matlab.unittest.TestCase
%ACCEPTANCETEST The app from start to finish in its window: the T700-class study and the
%examples of the library.
%   The class setup goes through the study once as a user does, in a hidden window: the
%   library entries and steps 1 to 3 (enterStudy), then Hesapla. The tests check, in
%   turn: that run, and its three outputs written into a temporary folder; that it
%   reproduces the earlier project's Phase 1 search (run_rgb_sizing on the verified
%   step 1.3 inputs, run as LegacyRegressionTest runs it): the same numbers of tooth
%   sets and valid designs, the same selected design and its mass to 1e-9 kg; and the
%   five views of the README (studyScreenshots), written into another temporary folder.
%   The examples compare their architectures: the CT7-9 (offset axis, architecture
%   automatic) entered and computed in a window of its own, its comparison, figures and
%   report; the PT6A (coaxial axis) and the T56-A-1 (offset axis) through gbd.run, each
%   with its own axis and the architecture automatic. What the searched architectures
%   give is not fixed by the tests: the run decides it, the tests check that each
%   candidate is accounted for with its state and reason.
%   The README's copies in docs/screenshots are made by make_screenshots with the same
%   helper; no test writes a tracked file. The visible window (the progress dialog,
%   "Seç…" with uigetdir) is tried by hand.

    properties
        App     % the window with the study entered and computed
    end

    properties (TestParameter)
        % the examples run through gbd.run with their own axis, and the architectures of
        % the catalog that axis leaves to be searched (the screening removes the others)
        Example = struct( ...
            'pt6a_1971', struct('id', 'pt6a_1971', 'axis', 'coaxial', 'searched', {{'M2'}}), ...
            't56_a1', struct('id', 't56_a1', 'axis', 'offset', 'searched', {{'M1', 'M3'}}))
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

        function testFiveScreenshots(tc)
            % the views of the README in a temporary folder: each a PNG of the whole
            % window (its shape, at least its size) without a time or text chunk (no
            % date in the file), no two the same; the trace shows the first stage with
            % its formula, the FEA tool FE-06 with its drawn figure; the fifth is the
            % comparison of the free run of the first example of the library whose free
            % run ranks an architecture in data/validation.csv: the PT6A (M1 and M3)
            app = tc.App;
            folder = newFolder(tc);
            [files, example] = studyScreenshots(app, folder);
            tc.verifyEqual(files, fullfile(folder, {'1_inputs_summary.png', '2_view_3d.png', ...
                '3_trace.png', '4_fea_t700.png', '5_architectures.png'}));
            tc.verifyEqual(example, 'pt6a_1971');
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

        function testExampleAutoRunThroughTheWindow(tc)
            % the example CT7-9 (offset axis, architecture automatic) in a hidden window
            % of its own, then Hesapla: the comparison holds the five architectures of the
            % catalog in its order; M0 screened out by its ratio window (2 – 4), M2 and M4
            % by their coaxial axis; M1 and M3 searched, each ranked, or failed with its
            % reason. A run that gives a design ranks at least one, writes four figures,
            % the comparison of the architectures among them, and a report with the
            % comparison and the validation section; one that gives none shows its
            % message, a line "- <code>:" for each candidate, in the status line and in
            % the card, the figures not checked
            app = GearboxDesigner('Visible', 'off');
            tc.addTeardown(@delete, app);
            applyExample(app, 'ct7_9');
            S = inputState(app).values;
            tc.assertEqual(char(S.axis_layout), 'offset');
            tc.assertEqual(char(S.architecture), 'auto');
            tc.assertTrue(isComputeEnabled(app));
            compute(app);
            res = app.Result;
            tc.assertNotEmpty(res, app.StatusLabel.Text);
            C = gbd.arch.catalog();
            T = gbd.ui.str('tr');
            t = architectureTable(app);
            tc.assertEqual(t.code', string({C.code}));
            row = @(code) t(t.code == code, :);
            m0 = row("M0");
            tc.verifyEqual(m0.status, string(T.arch_status_screened));
            tc.verifySubstring(char(m0.reason), gbd.arch.windowText(C(strcmp({C.code}, 'M0')).window, 'tr'));
            defs = gbd.params.definitions();
            axisLabel = defs(strcmp({defs.id}, 'axis_layout')).label_tr;
            for code = ["M2" "M4"]
                r = row(code);
                tc.verifyEqual(r.status, string(T.arch_status_screened), code);
                tc.verifySubstring(char(r.reason), axisLabel, code);
            end
            tc.verifyFalse(any(startsWith(t.reason, t.code + ": ")), ...
                'a reason repeats the code of its row');
            for code = ["M1" "M3"]
                r = row(code);
                if r.status == T.arch_status_ranked
                    tc.verifyNotEqual(r.rank, "", code);
                else
                    tc.verifyEqual(r.status, string(T.arch_status_failed), code);
                    tc.verifyNotEqual(strtrim(r.reason), "", code);
                end
            end
            if res.ok
                tc.verifyTrue(any(t.status == T.arch_status_ranked));
                folder = newFolder(tc);
                figs = exportFigures(app, folder);
                tc.verifyEqual(figs, fullfile(folder, 'figures', {'gearbox_3d.png', ...
                    'mass_breakdown.png', 'safety_factors.png', 'architectures.png'}));
                for f = figs
                    d = dir(f{1});
                    tc.assertNumElements(d, 1, f{1});
                    tc.verifyGreaterThan(d.bytes, 1000, f{1});
                end
                html = readUtf8(exportReport(app, folder));
                tc.verifySubstring(html, '<section class="card" id="arch-compare">');
                tc.verifySubstring(html, sprintf('<section class="card" id="validation">\n<h2>%s</h2>', ...
                    T.html_validation));
            else
                tc.verifyEqual(app.StatusLabel.Text, res.message);
                tc.verifySubstring(app.ResultCard.HTMLSource, esc(res.message));
                for code = {C.code}
                    tc.verifySubstring(res.message, ['- ' code{1} ':']);
                end
                tc.verifyEqual(height(t), numel(C));
            end
        end

        function testEveryExampleComparesItsArchitectures(tc, Example)
            % an example of the library with its own axis and the architecture automatic,
            % through gbd.run: every architecture of the catalog is a candidate, in its
            % order; those the axis leaves are searched, the others screened out; every
            % candidate screened out or failed has its reason in both languages. A run
            % that gives a design shows a ranked candidate, the first; one that gives
            % none ranks none, and its message has a line "- <code>:" for each candidate;
            % no reason of the comparison table starts with its own code
            reg = gbd.params.Registry();
            gbd.lib.applyExample(reg, Example.id);
            tc.assertEqual(char(reg.value('axis_layout')), Example.axis);
            tc.assertEqual(char(reg.value('architecture')), 'auto');
            res = gbd.run(reg);
            C = gbd.arch.catalog();
            c = res.candidates;
            tc.assertEqual({c.code}, {C.code}, res.message);
            searched = ismember({c.status}, {'ranked', 'failed'});
            tc.verifyEqual({c(searched).code}, Example.searched);
            tc.verifyTrue(all(strcmp({c(~searched).status}, 'screened')));
            for k = find(~strcmp({c.status}, 'ranked'))
                tc.verifyNotEmpty(strtrim(c(k).reason_tr), c(k).code);
                tc.verifyNotEmpty(strtrim(c(k).reason_en), c(k).code);
            end
            for lang = {'tr', 'en'}                 % the comparison writes each code once
                t = gbd.ui.architectureRows(res, lang{1});
                tc.verifyFalse(any(startsWith(t.reason, t.code + ": ")), lang{1});
            end
            if res.ok
                k = strcmp({c.code}, res.arch);
                tc.verifyEqual(c(k).status, 'ranked');
                tc.verifyEqual(c(k).rank, 1);
            else
                tc.verifyFalse(any(strcmp({c.status}, 'ranked')), res.message);
                for code = {C.code}
                    tc.verifySubstring(res.message, ['- ' code{1} ':']);
                    tc.verifySubstring(res.message_en, ['- ' code{1} ':']);
                end
            end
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

function txt = readUtf8(file)
fid = fopen(file, 'r');
c = onCleanup(@() fclose(fid));
txt = native2unicode(fread(fid, Inf, '*uint8').', 'UTF-8');
end

function s = esc(s)
% HTML escaping as the report does it.
s = strrep(s, '&', '&amp;');
s = strrep(s, '<', '&lt;');
s = strrep(s, '>', '&gt;');
s = strrep(s, '"', '&quot;');
s = strrep(s, '''', '&#39;');
end
