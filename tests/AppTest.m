classdef AppTest < matlab.unittest.TestCase
%APPTEST The app window GearboxDesigner, run invisibly through its test hooks.
%   The first six tests are those of the plan. The others cover the order in which the
%   steps open, the fields (unit and live range next to each, derived values read-only
%   with their formula as the tooltip), the calculation trace in both languages, the
%   outputs, an unexpected error during a run and the screenshot. Each test opens its
%   own window (Visible 'off') and closes it.

    methods (Test)
        % ---- the plan's tests
        function testStudyFlow(tc)
            app = openApp(tc);
            enterStudy(app);
            tc.verifyEmpty(getConflicts(app));
            tc.verifyTrue(isComputeEnabled(app));
            compute(app);
            t = summaryTable(app);
            tc.verifyEqual(height(t), 3);                           % N = 3, 4 and 5
            tc.verifyGreaterThanOrEqual(traceNodeCount(app), 12);
            tc.verifyFalse(resultsStale(app));
            tc.verifyEqual(app.RunCount, 1);
            tc.verifyTrue(app.Result.ok);
            % one row per planet count, numbers in the Turkish format; the selected one
            tc.verifyEqual(t.N', ["3" "4" "5"]);
            tc.verifyTrue(all(matches(t.mass, regexpPattern('\d+,\d\d'))), strjoin(t.mass, ' | '));
            best = app.Result.R.best;
            k = find(t.N == string(best.t.N));
            tc.verifyEqual(t.mass(k), string(strrep(sprintf('%.2f', best.mass.total), '.', ',')));
            tc.verifyEqual(t.state(k), string(gbd.ui.str('ui_row_selected', 'tr')));
            tc.verifyEqual(nnz(t.state ~= ""), 1);
            tc.verifyFalse(isRed(app.StatusLabel.FontColor));
            % the 3-D view of the selected design (gbd.viz.drawM1) with its numbers
            tc.verifyNumElements(findobj(app.ViewAxes, 'Tag', 'planet', 'Type', 'surface'), best.t.N);
            tc.verifySubstring(app.ViewCaption.Text, strrep(sprintf('%.2f kg', best.mass.total), '.', ','));
        end

        function testConflictDisablesCompute(tc)
            app = openApp(tc);
            enterStudy(app);
            setValue(app, 'n_prop_rpm', 1750);
            tc.verifyFalse(isComputeEnabled(app));
            C = getConflicts(app);
            c = C(strcmp({C.id}, 'n_prop_rpm'));
            tc.assertNumElements(c, 1);
            tc.verifySubstring(c.msg_tr, '1.703,5');
            tc.verifySubstring(c.msg_en, '1,703.5');
            tc.verifyEqual(c.hi, 1703.51, 'AbsTol', 0.01);
            % shown in red in the panel of its step, in the language of the interface
            tc.verifySubstring(app.MessageLabels(2).Text, c.msg_tr);
            tc.verifyTrue(isRed(app.MessageLabels(2).FontColor));
            setLanguage(app, 'en');
            tc.verifySubstring(app.MessageLabels(2).Text, c.msg_en);
            % fixed: the message goes and Compute opens
            setValue(app, 'n_prop_rpm', 1700);
            tc.verifyEmpty(getConflicts(app));
            tc.verifyEmpty(app.MessageLabels(2).Text);
            tc.verifyTrue(isComputeEnabled(app));
        end

        function testResultsMarkedStaleAfterDriverChange(tc)      % Review Focus 3
            app = openApp(tc);
            enterStudy(app);
            compute(app);
            tc.verifyFalse(resultsStale(app));
            mark = gbd.ui.str('ui_stale_mark', 'tr');
            tabs = [app.SummaryTab, app.ViewTab, app.TraceTab, app.OutputTab];
            tc.verifyFalse(any(contains({tabs.Title}, mark)));
            setValue(app, 'D_prop_m', 3.0);
            tc.verifyTrue(resultsStale(app));
            tc.verifyFalse(isComputeEnabled(app));                  % n_prop_rpm breaks the tip limit now
            for tab = tabs
                tc.verifySubstring(tab.Title, mark);
            end
            tc.verifySubstring(app.ResultCard.HTMLSource, gbd.ui.str('ui_badge_stale', 'tr'));
            tc.verifyEqual(states([app.ScriptButton, app.ReportButton, app.FiguresButton], 'Enable'), ...
                {'off', 'off', 'off'});                             % no outputs from stale results
            % back to the study value: still stale until the next run, which clears it
            setValue(app, 'D_prop_m', 2.67);
            tc.verifyTrue(resultsStale(app));
            tc.verifyTrue(isComputeEnabled(app));
            compute(app);
            tc.verifyFalse(resultsStale(app));
            tc.verifyFalse(any(contains({tabs.Title}, mark)));
        end

        function testComputeReentryIgnored(tc)                    % Review Focus 5
            % a second compute call while the first one runs (as a queued click would)
            % returns at once: one gbd.run, so one legacy search
            app = openApp(tc);
            enterStudy(app);
            seen = containers.Map();
            app.RunFcn = @(reg) computeAgainThenRun(app, reg, seen);
            compute(app);
            tc.verifyEqual(app.RunCount, 1);
            tc.verifyEqual(seen('count'), 1);
            tc.verifyLessThan(seen('elapsed'), 0.5);
            tc.verifyFalse(seen('enabled'));                        % the button is off during a run
            tc.verifyTrue(isComputeEnabled(app));                   % and on again after it
            tc.verifyEqual(height(summaryTable(app)), 3);
        end

        function testComputeErrorShownAndAppUsable(tc)            % Review Focus 5
            % a ratio M1 cannot make with five planets (i = 33,3): no tooth set
            app = openApp(tc);
            enterStudy(app);
            setValue(app, 'planet_counts', 5);
            setValue(app, 'n_prop_rpm', 660);
            tc.assertTrue(isComputeEnabled(app));
            compute(app);
            reg = studyRegistry();
            reg.set('planet_counts', 5);
            reg.set('n_prop_rpm', 660);
            expected = gbd.run(reg);
            tc.assertFalse(expected.ok);
            tc.verifyEqual(app.StatusLabel.Text, expected.message);  % in the panel, no dialog
            tc.verifyTrue(isRed(app.StatusLabel.FontColor));
            tc.verifySubstring(app.ResultCard.HTMLSource, gbd.ui.str('ui_badge_failed', 'tr'));
            tc.verifyEqual(traceNodeCount(app), numel(expected.trace));   % the steps it reached
            tc.verifyEqual(height(summaryTable(app)), 0);
            tc.verifyEmpty(findobj(app.ViewAxes, 'Type', 'surface'));      % no design to draw
            tc.verifyNotEmpty(findobj(app.ViewAxes, 'Type', 'text', 'String', gbd.ui.str('ui_view_failed', 'tr')));
            tc.verifyTrue(isComputeEnabled(app));
            % usable: the valid values run
            setValue(app, 'planet_counts', [3 4 5]);
            setValue(app, 'n_prop_rpm', 1700);
            compute(app);
            tc.verifyTrue(app.Result.ok);
            tc.verifyEqual(height(summaryTable(app)), 3);
            tc.verifyFalse(isRed(app.StatusLabel.FontColor));
            tc.verifyEqual(app.RunCount, 2);
        end

        function testLanguageSwitch(tc)
            app = openApp(tc);
            tc.verifySubstring(app.StepPanels(1).Title, 'Adım 1');     % opens in Turkish
            tc.verifyEqual(app.Fields.K_transient.Value, '1,375');      % default 1.375
            setLanguage(app, 'en');
            tc.verifySubstring(app.StepPanels(1).Title, 'Step 1');
            tc.verifyFalse(contains(app.StepPanels(1).Title, 'Adım'));
            tc.verifyEqual(app.ComputeButton.Text, gbd.ui.str('ui_compute', 'en'));
            tc.verifyEqual(app.Fields.K_transient.Value, '1.375');
            tc.verifyEqual(app.UIFigure.Name, gbd.ui.str('ui_title', 'en'));
            setLanguage(app, 'tr');
            tc.verifySubstring(app.StepPanels(1).Title, 'Adım 1');
            tc.verifyError(@() setLanguage(app, 'de'), 'gbd:ui:lang');
        end

        % ---- steps and fields
        function testStepsOpenInOrder(tc)
            app = openApp(tc);
            tc.verifyEqual(states(app.StepPanels, 'Enable'), {'on', 'off', 'off'});
            tc.verifyError(@() setValue(app, 'n_prop_rpm', 1700), 'gbd:app:locked');
            applyLibrary(app, 'study_t700', 'study_pc12');
            tc.verifyEqual(app.Fields.engine_id.Value, 'study_t700');   % applyLibrary writes engine_id too
            S = studyRegistry().toStruct();
            for id = {'M_tip_max', 'V_cruise_kmh', 'h_cruise_m', 'aircraft_type', 'MTOW_kg', ...
                    'axis_layout', 'prop_config'}
                tc.verifyEqual(char(app.StepPanels(2).Enable), 'off', id{1});
                setValue(app, id{1}, S.(id{1}));
            end
            tc.verifyEqual(states(app.StepPanels, 'Enable'), {'on', 'on', 'off'});   % step 3 waits for step 2
            setValue(app, 'n_prop_rpm', 1700);
            setValue(app, 'gear_steel', 'carb_1500');
            tc.verifyEqual(states(app.StepPanels, 'Enable'), {'on', 'on', 'on'});
            tc.verifyTrue(isComputeEnabled(app));
            % a conflict in step 1 closes the later steps again
            setValue(app, 'V_cruise_kmh', 1100);
            tc.verifyEqual(states(app.StepPanels, 'Enable'), {'on', 'off', 'off'});
            tc.verifyFalse(isComputeEnabled(app));
        end

        function testFieldsShowUnitsRangesAndDerivedValues(tc)
            app = openApp(tc);
            enterStudy(app);
            % the live range next to the field, Turkish format, bounds rounded inward
            tc.verifyEqual(app.Fields.n_prop_rpm.Value, '1.700');
            tc.verifyEqual(app.Units.n_prop_rpm.Text, 'rpm');
            tc.verifyEqual(app.Ranges.n_prop_rpm.Text, '592,1 – 1.703,5');
            setValue(app, 'D_prop_m', 3.0);                         % the range follows its drivers
            tc.verifyEqual(app.Ranges.n_prop_rpm.Text, '592,1 – 1.516,1');   % n_prop_max 1516.12 rpm
            setValue(app, 'D_prop_m', 2.67);
            % every number shows its unit ('–' for a pure number)
            defs = gbd.params.definitions();
            for d = defs(strcmp({defs.type}, 'number'))
                tc.verifyEqual(app.Units.(d.id).Text, d.unit, d.id);
            end
            % derived values cannot be edited; the tooltip gives the formula as text
            for d = defs(strcmp({defs.kind}, 'derived'))
                tc.verifyEqual(char(app.Fields.(d.id).Editable), 'off', d.id);
                tc.verifyNotEmpty(app.Fields.(d.id).Tooltip, d.id);
            end
            tc.verifyError(@() setValue(app, 'T_TO_Nm', 500), 'gbd:params:derived');
            tc.verifyEqual(app.Fields.n_prop_max_rpm.Value, '1.703,5');
            tip = strjoin(cellstr(app.Fields.omega_out_rads.Tooltip), ' ');
            tc.verifySubstring(tip, 'ω_out');
            tc.verifyFalse(contains(tip, '\'));                     % no raw LaTeX
            % the field of a value in conflict is marked; it clears when fixed
            plain = app.Fields.n_prop_rpm.BackgroundColor;
            setValue(app, 'n_prop_rpm', 1750);
            tc.verifyNotEqual(app.Fields.n_prop_rpm.BackgroundColor, plain);
            setValue(app, 'n_prop_rpm', 1700);
            tc.verifyEqual(app.Fields.n_prop_rpm.BackgroundColor, plain);
        end

        % ---- results
        function testTraceFollowsTheLanguage(tc)
            app = openApp(tc);
            enterStudy(app);
            compute(app);
            E = app.Result.trace;
            nodes = app.TraceTree.Children;
            tc.assertNumElements(nodes, numel(E));
            for k = 1:numel(E)                                      % the head of each title
                tc.verifyTrue(startsWith(E(k).title_tr, nodeTitle(nodes(k), k)), nodes(k).Text);
            end
            html = app.TraceDetail.HTMLSource;                      % the first step is shown
            tc.verifySubstring(html, esc(E(1).title_tr));
            tc.verifySubstring(html, esc(E(1).note_tr));
            tc.verifySubstring(html, 'src="data:image/png;base64,');  % its formula (texImage)
            showTraceStep(app, 6);
            html = app.TraceDetail.HTMLSource;
            tc.verifySubstring(html, esc(E(6).title_tr));
            tc.verifySubstring(html, '<td>S_H</td>');
            % numbers of the trace in the format of the language (the report keeps a point)
            turkish = '<td class="num">\d{1,3}(\.\d{3})*,\d+</td>';
            english = '<td class="num">\d{1,3}(,\d{3})*\.\d+</td>';
            tc.verifyNotEmpty(regexp(html, turkish, 'once'));
            tc.verifyEmpty(regexp(html, '<td class="num">\d+\.\d{1,2}</td>', 'once'));
            setLanguage(app, 'en');
            for k = 1:numel(E)
                tc.verifyTrue(startsWith(E(k).title_en, nodeTitle(nodes(k), k)), nodes(k).Text);
            end
            html = app.TraceDetail.HTMLSource;                      % step 6 again, in English
            tc.verifySubstring(html, esc(E(6).title_en));
            tc.verifySubstring(html, esc(E(6).note_en));
            tc.verifySubstring(html, 'parameter: ');                % translated source prefixes
            tc.verifyFalse(contains(html, 'parametre: '));
            tc.verifyNotEmpty(regexp(html, english, 'once'));
            tc.verifyEmpty(regexp(html, '<td class="num">\d+,\d{1,2}</td>', 'once'));
        end

        function testOutputsWritten(tc)
            app = openApp(tc);
            folder = newFolder(tc);
            tc.verifyError(@() exportReport(app, folder), 'gbd:app:outputs');   % nothing run yet
            enterStudy(app);
            compute(app);
            script = exportScript(app, folder);
            report = exportReport(app, folder);
            figs = exportFigures(app, folder);
            tc.verifyEqual(script, fullfile(folder, 'gearbox_design.m'));
            tc.verifyEqual(report, fullfile(folder, 'report', 'index.html'));
            tc.verifyTrue(all(isfile([{script, report}, figs])));
            tc.verifyNumElements(figs, 3);
            tc.verifySubstring(fileread(report), '<html lang="tr">');   % the language of the interface
            tc.verifySubstring(app.OutputStatus.Text, fullfile('figures', 'gearbox_3d.png'));
            tc.verifyEqual(app.OutputFolderField.Value, folder);
            setLanguage(app, 'en');
            tc.verifySubstring(fileread(exportReport(app, folder)), '<html lang="en">');
            % stale results are not written
            setValue(app, 'm_max_kg', 90);
            tc.verifyError(@() exportScript(app, folder), 'gbd:app:outputs');
        end

        function testUnexpectedErrorShownAndAppUsable(tc)         % Review Focus 5
            app = openApp(tc);
            enterStudy(app);
            app.RunFcn = @failingRun;
            compute(app);
            tc.verifySubstring(app.StatusLabel.Text, 'boom');
            tc.verifyTrue(isRed(app.StatusLabel.FontColor));
            tc.verifyTrue(isComputeEnabled(app));                   % not left busy
            tc.verifyEqual(app.RunCount, 1);
            % the next run goes through (a quick one that stops at the tooth sets)
            app.RunFcn = @gbd.run;
            setValue(app, 'planet_counts', 5);
            setValue(app, 'n_prop_rpm', 660);
            compute(app);
            tc.verifyEqual(app.RunCount, 2);
            tc.verifyFalse(contains(app.StatusLabel.Text, 'boom'));
            tc.verifyFalse(app.Result.ok);
        end

        function testScreenshotAndClose(tc)
            app = GearboxDesigner('Visible', 'off');
            fig = app.UIFigure;
            file = fullfile(newFolder(tc), 'app.png');
            exportScreenshot(app, file);
            info = imfinfo(file);
            tc.verifyEqual(info.Format, 'png');
            tc.verifyGreaterThan(info.Width, 800);
            delete(app);
            tc.verifyFalse(isvalid(fig));                           % no window left open
        end
    end
end

function app = openApp(tc)
% A new app window, invisible, closed after the test.
app = GearboxDesigner('Visible', 'off');
tc.addTeardown(@delete, app);
end

function enterStudy(app)
% The study values of studyRegistry entered as a user would: the library entries first,
% then every other input of steps 1 to 3 in their order.
S = studyRegistry().toStruct();
applyLibrary(app, 'study_t700', 'study_pc12');
fromLibrary = {'engine_id', 'P_TO_kW', 'P_MC_kW', 'n_out_rpm', 'K_transient', 'n_cruise_pct', ...
    'D_prop_m', 'prop_mass_kg', 'prop_Ip_kgm2', 'prop_blades'};
defs = gbd.params.definitions();
for d = defs(~strcmp({defs.kind}, 'derived'))
    if ~any(strcmp(d.id, fromLibrary))
        setValue(app, d.id, S.(d.id));
    end
end
end

function res = computeAgainThenRun(app, reg, seen)
% Stands in for gbd.run: calls compute again while the first call runs, records what
% the second call did in seen (a containers.Map, so the caller sees it), then runs.
seen('enabled') = isComputeEnabled(app);
t = tic;
compute(app);
seen('elapsed') = toc(t);
seen('count') = app.RunCount; %#ok<NASGU> a handle: the caller reads it
res = gbd.run(reg);
end

function s = nodeTitle(node, k)
% The title part of trace tree node k ("✓  6. First stage" gives "First stage").
s = extractAfter(node.Text, sprintf('%d. ', k));
end

function res = failingRun(~) %#ok<STOUT> it raises before any output
% Stands in for gbd.run: an unexpected error.
error('test:boom', 'boom');
end

function s = states(h, prop)
% The on/off states of property prop of the components h, as text.
s = arrayfun(@(x) char(x.(prop)), h, 'UniformOutput', false);
end

function tf = isRed(c)
tf = c(1) > 0.5 && c(2) < 0.35 && c(3) < 0.35;
end

function folder = newFolder(tc)
f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
folder = f.Folder;
end

function s = esc(s)
% HTML escaping as the report does it.
s = strrep(s, '&', '&amp;');
s = strrep(s, '<', '&lt;');
s = strrep(s, '>', '&gt;');
s = strrep(s, '"', '&quot;');
s = strrep(s, '''', '&#39;');
end
