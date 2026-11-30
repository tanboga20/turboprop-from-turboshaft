classdef AppTest < matlab.unittest.TestCase
%APPTEST The app window GearboxDesigner, run through its test hooks.
%   The first tests cover the main flow: the study from its inputs to its result, an
%   unchanged value that keeps it current, a conflict that turns Compute off, results
%   marked stale after a driver change, a second Compute during a run, a failed run, the
%   stop message of an automatic run kept line by line in the card and the language
%   switch. The others cover the order in which the steps open, the fields
%   (unit and live range next to each, derived values read-only with their formula as
%   the tooltip, the inputs the sizing does not read), a library engine that clears a
%   typed torque limit, a custom engine sized with the study's fixed assumptions, the
%   result of a stand-in architecture shown through the describe and draw of its
%   catalog, the setup of the path, a limit entered in step 1 that never locks its own
%   step, typed numbers and the library drop-downs (through the components' callbacks),
%   a group separator read outside a range, the calculation trace in both languages, the
%   outputs after a good and a failed run (the figures of a run stopped by the mass limit
%   too), errors of the trace and language callbacks (cleared by the next one that goes
%   through, while an error of a run stays) and of the views after a run, a result the
%   app cannot show (on the first run and after a good one: one result in every view),
%   messages that follow the language, the output buttons and the folder choice, an
%   unexpected error during a run, the visible window with its progress dialog and the
%   screenshot. Each test opens its own window, hidden (Visible 'off') but for the
%   visible-window test, and closes it.

    methods (Test)
        % ---- the main flow
        function testStudyFlow(tc)
            app = openApp(tc);
            enterStudy(app);
            tc.verifyEmpty(getConflicts(app));
            tc.verifyTrue(isComputeEnabled(app));
            % before a result the badge of the title bar names the architecture input
            tc.verifySubstring(app.Header.HTMLSource, esc(sprintf(gbd.ui.str('ui_badge_input', 'tr'), 'M1')));
            compute(app);
            t = summaryTable(app);
            tc.verifyEqual(height(t), 3);                           % N = 3, 4 and 5
            tc.verifyGreaterThanOrEqual(traceNodeCount(app), 12);
            tc.verifyFalse(resultsStale(app));
            tc.verifyEqual(app.RunCount, 1);
            tc.verifyTrue(app.Result.ok);
            % one row per group, a planet count of M1, numbers in the Turkish format; the
            % tooth counts and modules as the description of M1 writes them; the selected one
            tc.verifyEqual(t.Properties.VariableNames, {'group', 'teeth', 'modules', 'i', 'mass', 'state'});
            tc.verifyEqual(t.group', ["N = 3" "N = 4" "N = 5"]);
            tc.verifyTrue(all(matches(t.mass, regexpPattern('\d+,\d\d'))), strjoin(t.mass, ' | '));
            best = app.Result.R.best;
            k = find(t.group == sprintf("N = %d", best.t.N));
            tc.verifyEqual(t.mass(k), string(strrep(sprintf('%.2f', best.mass.total), '.', ',')));
            tc.verifyEqual(t.state(k), string(gbd.ui.str('ui_row_selected', 'tr')));
            tc.verifyEqual(nnz(t.state ~= ""), 1);
            d = gbd.arch.m1.describe(best, 'tr');
            tc.verifyEqual([t.teeth(k), t.modules(k)], string({d.teeth, d.modules}));
            tc.verifyEqual(t.i(k), string(strrep(sprintf('%.3f', best.t.i), '.', ',')));
            tc.verifyFalse(isRed(app.StatusLabel.FontColor));
            % one mass, with two decimals, in the card, the status line and the 3-D view
            mass = strrep(sprintf('%.2f kg', best.mass.total), '.', ',');
            tc.verifySubstring(app.ResultCard.HTMLSource, mass);
            tc.verifySubstring(app.StatusLabel.Text, mass);
            tc.verifySubstring(app.StatusLabel.Text, d.short);
            % the 3-D view of the selected design (the draw of M1) with its numbers
            tc.verifyNumElements(findobj(app.ViewAxes, 'Tag', 'planet', 'Type', 'surface'), best.t.N);
            tc.verifySubstring(app.ViewCaption.Text, mass);
            tc.verifySubstring(app.ViewCaption.Text, d.line);
            % the labels of the power flow stand at the points the drawing gives, its
            % margins included: the view adds none of its own
            fig = figure('Visible', 'off');
            tc.addTeardown(@close, fig);
            p = gbd.viz.drawM1(axes(fig), best);
            for label = {'fig_from_turbine', 'fig_to_propeller'; p.input, p.output}
                h = findobj(app.ViewAxes, 'Type', 'text', 'String', gbd.ui.str(label{1}, 'tr'));
                tc.assertNumElements(h, 1, label{1});
                tc.verifyEqual(h.Position, label{2}, 'AbsTol', 1e-9, label{1});
            end
            % one Turkish term for the first stage: kaçık helisel, in the card; the badge
            % names the architecture by its short name, without the tooth type, and its label
            tc.verifySubstring(app.ResultCard.HTMLSource, 'M1, kaçık helisel birinci kademe');
            tc.verifySubstring(app.ResultCard.HTMLSource, esc(gbd.ui.str('sum_offset', 'tr')));
            tc.verifySubstring(app.Header.HTMLSource, 'kaçık birinci kademe');
            tc.verifySubstring(app.Header.HTMLSource, gbd.ui.str('arch_label_experimental', 'tr'));
            tc.verifyFalse(contains(app.Header.HTMLSource, 'helisel'));
            tc.verifyFalse(contains(app.ResultCard.HTMLSource, 'ofset'));
            % the study's own architecture keeps the study's assumptions: no notice
            tc.verifyFalse(contains(app.ResultCard.HTMLSource, esc(gbd.ui.str('note_study_fixed', 'tr'))));
            % the card's safety rows: the lowest gear safety factors and the shaft safety
            % nearest to its limit (the summary's line); the table under the card holds
            % the selected design of each group
            T = gbd.ui.str('tr');
            tc.verifyEqual(T.sum_safety, 'En düşük dişli emniyet katsayıları');
            [~, rows] = gbd.report.summaryText(app.Result, 'tr');
            shaft = rows(strcmp(rows(:, 1), T.sum_shaft_safety), 2);
            tc.assertNumElements(shaft, 1);
            tc.verifySubstring(app.ResultCard.HTMLSource, esc(T.sum_safety));
            tc.verifySubstring(app.ResultCard.HTMLSource, esc(T.sum_shaft_safety));
            tc.verifySubstring(app.ResultCard.HTMLSource, esc(shaft{1}));
            tc.verifyEqual(T.ui_table_title, 'Gruplara göre seçilen tasarımlar');
            tc.verifyEqual(gbd.ui.str('ui_table_title', 'en'), 'Selected designs per group');
            tc.verifyNumElements(findall(app.UIFigure, 'Type', 'uilabel', 'Text', T.ui_table_title), 1);
        end

        function testUnchangedValueKeepsTheResultCurrent(tc)
            % entering a value the input already holds changes nothing: the result stays
            % current (typed in another writing, chosen again, cleared again)
            app = openApp(tc);
            enterStudy(app);
            compute(app);
            tc.assertFalse(resultsStale(app));
            typeInto(tc, app, 'n_prop_rpm', '1700');                % over the shown "1.700"
            tc.verifyFalse(resultsStale(app));
            typeInto(tc, app, 'planet_counts', '[3 4 5]');
            choose(tc, app.Fields.gear_steel, 'carb_1500');
            typeInto(tc, app, 'M_tip_static_max', '');             % an optional input not given
            setValue(app, 'm_max_kg', 100);
            tc.verifyFalse(resultsStale(app));
            tc.verifyEqual(states([app.ScriptButton, app.ReportButton, app.FiguresButton], 'Enable'), ...
                {'on', 'on', 'on'});
            typeInto(tc, app, 'n_prop_rpm', '1650');                % a change marks it stale
            tc.verifyTrue(resultsStale(app));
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

        function testResultsMarkedStaleAfterDriverChange(tc)      % stale until the next run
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
            fea = gbd.ui.str('ui_tab_fea', 'tr');                   % the FEA tab does not depend on a run
            tc.verifyEqual(app.FeaTab.Title, fea);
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
            tc.verifyEqual(app.FeaTab.Title, fea);
        end

        function testComputeReentryIgnored(tc)                    % a second click during a run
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

        function testComputeErrorShownAndAppUsable(tc)            % a failed run, no dialog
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
            % its report and script can be written (they show the failure); the figures
            % cannot: the run stopped before anything they draw
            tc.verifyEqual(states([app.ScriptButton, app.ReportButton, app.FiguresButton], 'Enable'), ...
                {'on', 'on', 'off'});
            folder = newFolder(tc);
            tc.verifyError(@() exportFigures(app, folder), 'gbd:app:outputs');
            press(app.FiguresButton);                               % what is missing, in red
            tc.verifyEqual(app.OutputStatus.Text, gbd.ui.str('ui_out_nothing_to_draw', 'tr'));
            tc.verifyTrue(isRed(app.OutputStatus.FontColor));
            report = exportReport(app, folder);
            tc.verifySubstring(readUtf8(report), esc(expected.message));
            tc.verifyEqual(app.OutputStatus.Text, sprintf(gbd.ui.str('ui_out_written', 'tr'), ...
                fullfile('report', 'index.html')));
            % usable: the valid values run
            setValue(app, 'planet_counts', [3 4 5]);
            setValue(app, 'n_prop_rpm', 1700);
            compute(app);
            tc.verifyTrue(app.Result.ok);
            tc.verifyEqual(height(summaryTable(app)), 3);
            tc.verifyFalse(isRed(app.StatusLabel.FontColor));
            tc.verifyEqual(app.RunCount, 2);
        end

        function testStopMessageKeepsItsLinesInTheCard(tc)
            % an automatic run in which no candidate is left (stand-ins: A screened out by
            % its axis, B without a tooth set) stops with a head and a line "- <code>:
            % <reason>" for each candidate: the card shows the message as the run wrote
            % it, its note keeping the line breaks, as the report does
            app = openApp(tc);
            enterStudy(app);
            setValue(app, 'architecture', 'auto');
            app.RunFcn = @(reg) gbd.run(reg, 'Catalog', stubCatalog(struct('code', {'A', 'B'}, ...
                'axis', {'coaxial', 'offset'}, 'fail', {'', 'noset'})));
            compute(app);
            res = app.Result;
            tc.assertFalse(isempty(res) || res.ok);
            tc.assertEqual(numel(splitlines(res.message)), 3, res.message);
            card = app.ResultCard.HTMLSource;
            tc.verifySubstring(card, ['<div class="note fail">' esc(res.message) '</div>']);
            tc.verifyNotEmpty(regexp(card, '\.note\{[^}]*white-space:\s*pre-line', 'once'), ...
                'the note of the card keeps the line breaks of the message');
        end

        function testLanguageSwitch(tc)
            app = openApp(tc);
            tc.verifySubstring(app.StepPanels(1).Title, 'Adım 1');     % opens in Turkish
            tc.verifyEqual(app.Fields.K_transient.Value, '1,375');      % default 1.375
            tc.verifySubstring(app.Header.HTMLSource, 'Her adım formülü, birimi ve kaynağıyla');   % the tagline
            tc.verifySubstring(app.Header.HTMLSource, 'Mimari: otomatik');   % the architecture input
            setLanguage(app, 'en');
            tc.verifySubstring(app.StepPanels(1).Title, 'Step 1');
            tc.verifyFalse(contains(app.StepPanels(1).Title, 'Adım'));
            tc.verifyEqual(app.ComputeButton.Text, gbd.ui.str('ui_compute', 'en'));
            tc.verifyEqual(app.Fields.K_transient.Value, '1.375');
            tc.verifyEqual(app.UIFigure.Name, gbd.ui.str('ui_title', 'en'));
            tc.verifySubstring(app.Header.HTMLSource, 'Every step with its formula, unit and source');
            tc.verifySubstring(app.Header.HTMLSource, 'Architecture: automatic');
            verifyArchitectureItems(tc, app, 'en');
            tc.verifyEqual(app.Fields.architecture.Items{3}, 'M1 · offset first stage + planetary');
            tc.verifyEqual(app.Fields.stage1_tooth.Items, {'— choose —', 'Helical (β = 15°)', 'Spur (β = 0°)'});
            setLanguage(app, 'tr');
            tc.verifySubstring(app.StepPanels(1).Title, 'Adım 1');
            verifyArchitectureItems(tc, app, 'tr');
            tc.verifyEqual(app.Fields.architecture.Items{3}, 'M1 · kaçık birinci kademe + planet');
            % the tooth of the first stage of M1, helical by default
            tc.verifyEqual(app.Fields.stage1_tooth.Items, {'— seçin —', 'Helisel (β = 15°)', 'Düz (β = 0°)'});
            tc.verifyEqual(app.Fields.stage1_tooth.Value, 'helical');
            tc.verifyEqual(app.Fields.prop_rotation.Items, {'— seçin —', 'Aynı yön', 'Ters yön', 'Fark etmez'});
            tc.verifyEqual(app.Fields.axis_layout.Items{end}, 'Fark etmez');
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
            % formula constants in the format of the language, whole numbers as they are
            tip = strjoin(cellstr(app.Fields.a_cruise_ms.Tooltip), ' ');
            tc.verifySubstring(tip, 'T = 288,15 - 0,0065 h');
            tc.verifyFalse(contains(tip, '288.15'));
            setLanguage(app, 'en');
            tc.verifySubstring(strjoin(cellstr(app.Fields.a_cruise_ms.Tooltip), ' '), 'T = 288.15 - 0.0065 h');
            setLanguage(app, 'tr');
            % the field of a value in conflict is marked; it clears when fixed
            plain = app.Fields.n_prop_rpm.BackgroundColor;
            setValue(app, 'n_prop_rpm', 1750);
            tc.verifyNotEqual(app.Fields.n_prop_rpm.BackgroundColor, plain);
            setValue(app, 'n_prop_rpm', 1700);
            tc.verifyEqual(app.Fields.n_prop_rpm.BackgroundColor, plain);
            % the required inputs the sizing of this version does not read say so; the
            % inputs the screening and the run read do not
            unused = gbd.ui.str('ui_tip_unused', 'tr');
            for id = gbd.arch.unusedInputs()
                tc.verifySubstring(strjoin(cellstr(app.Fields.(id{1}).Tooltip), ' '), unused, id{1});
            end
            for id = {'P_TO_kW', 'axis_layout', 'prop_rotation', 'architecture'}
                tc.verifyFalse(contains(strjoin(cellstr(app.Fields.(id{1}).Tooltip), ' '), unused), id{1});
            end
            setLanguage(app, 'en');
            tc.verifySubstring(strjoin(cellstr(app.Fields.MTOW_kg.Tooltip), ' '), gbd.ui.str('ui_tip_unused', 'en'));
        end

        function testLibraryEngineClearsATypedLimit(tc)
            % a torque limit typed for a custom engine does not stay when the T700 study
            % engine is chosen from the library: its empty cell clears the limit, and the
            % study gives its own design
            app = openApp(tc);
            applyLibrary(app, 'custom');
            setValue(app, 'P_TO_kW', 895);
            setValue(app, 'P_MC_kW', 895);
            setValue(app, 'n_out_rpm', 22000);
            setValue(app, 'T_lim_Nm', 450);
            tc.assertEqual(app.Fields.T_design_Nm.Value, '450');
            applyLibrary(app, 'study_t700', 'study_pc12');
            tc.verifyEqual(app.Fields.T_lim_Nm.Value, '');                 % not given, as in the library
            tc.verifyEqual(app.Fields.T_design_Nm.Value, '388,48');
            S = studyRegistry().toStruct();                                 % the inputs a user enters
            for id = {'M_tip_max', 'V_cruise_kmh', 'h_cruise_m', 'aircraft_type', 'MTOW_kg', ...
                    'axis_layout', 'prop_config', 'n_prop_rpm', 'gear_steel'}
                setValue(app, id{1}, S.(id{1}));
            end
            compute(app);
            tc.assertTrue(app.Result.ok, app.StatusLabel.Text);
            tc.verifyEqual(app.Result.params.T_design_Nm, 388.483, 'AbsTol', 1e-3);
            tc.verifyEqual(app.Result.R.best.mass.total, 78.71, 'AbsTol', 0.005);
            tc.verifySubstring(app.ResultCard.HTMLSource, '78,71 kg');
        end

        function testCustomEngineKeepsTheStudyAssumptions(tc)
            % an engine other than the T700 study's is sized with the study's fixed load
            % and layout assumptions, and the card and the report say so (the study does
            % not get the note); an MTOW above the 8,618 kg of CS 23 adds that the
            % study's gyroscopic manoeuvre is a rule of that code
            app = openApp(tc);
            enterStudy(app);
            compute(app);
            note = @(lang) esc(gbd.ui.str('note_study_fixed', lang));
            tc.verifyFalse(contains(app.ResultCard.HTMLSource, note('tr')));
            applyLibrary(app, 'custom');
            setValue(app, 'P_TO_kW', 1000);
            setValue(app, 'P_MC_kW', 1000);
            setValue(app, 'n_out_rpm', 21000);
            setValue(app, 'MTOW_kg', 20000);
            compute(app);
            res = app.Result;
            tc.assertTrue(res.ok, app.StatusLabel.Text);
            b = res.R.best;
            tc.verifyEqual([b.t.z1 b.t.z2 b.t.zs b.t.zp b.t.zr b.t.N], [33 112 44 36 116 5]);
            tc.verifyEqual(b.mass.total, 80.75, 'AbsTol', 0.005);
            for lang = {'tr', 'en'}
                L = lang{1};
                setLanguage(app, L);
                notice = esc(gbd.lib.studyNotice(res.params, res.arch, L));
                tc.verifySubstring(notice, note(L), L);
                tc.verifySubstring(notice, esc(sprintf(gbd.ui.str('note_study_mtow', L), gbd.ui.fmt(20000, L))), L);
                tc.verifySubstring(app.ResultCard.HTMLSource, ['<div class="notice">' notice '</div>'], L);
                html = readUtf8(exportReport(app, newFolder(tc)));
                tc.verifySubstring(extractBefore(html, '<section class="card">'), notice, L);   % above the summary
            end
        end

        function testStubResultShownGenerically(tc)
            % the result of a stand-in architecture (an automatic run over a stand-in
            % catalog) shows in every view through the describe and draw of its catalog
            % entry: the card with its lines and the notice on the study's assumptions,
            % as it is not M1; one table row for its one group; its drawing with its
            % legend; the line of its description under the view; the status line and
            % the badge with its short name; no error, in both languages
            app = openApp(tc);
            enterStudy(app);
            setValue(app, 'architecture', 'auto');
            C = stubCatalog(struct('code', 'S1'));
            app.RunFcn = @(reg) gbd.run(reg, 'Catalog', C);
            compute(app);
            res = app.Result;
            tc.assertTrue(~isempty(res) && res.ok, app.StatusLabel.Text);
            tc.verifyEqual(res.arch, 'S1');
            for lang = {'tr', 'en'}
                L = lang{1};
                setLanguage(app, L);
                T = gbd.ui.str(L);
                d = C.describe(res.R.best, L);
                mass = gbd.ui.fmt(50, L, 'Decimals', 2);
                tc.verifyFalse(isRed(app.StatusLabel.FontColor), L);
                tc.verifyEqual(app.StatusLabel.Text, sprintf(T.ui_status_ok, d.short, mass), L);
                card = app.ResultCard.HTMLSource;
                tc.verifySubstring(card, esc([d.name ' · ' T.arch_label_experimental]), L);
                tc.verifySubstring(card, esc(d.teeth), L);
                tc.verifySubstring(card, [mass ' kg'], L);
                tc.verifySubstring(card, esc(T.note_study_fixed), L);
                t = summaryTable(app);
                tc.verifyEqual(height(t), 1, L);
                tc.verifyEqual([t.group, t.teeth, t.modules, t.mass, t.state], ...
                    string({'—', d.teeth, d.modules, mass, T.ui_row_selected}), L);
                tc.verifyNumElements(findobj(app.ViewAxes, 'Tag', 'shaft', 'Type', 'surface'), 1);
                lg = findall(app.UIFigure, 'Type', 'legend');
                tc.assertNumElements(lg, 1);
                tc.verifyEqual(lg.String, {T.fig_shaft}, L);
                tc.verifySubstring(app.ViewCaption.Text, d.line, L);
                tc.verifySubstring(app.ViewCaption.Text, mass, L);
                tc.verifySubstring(app.Header.HTMLSource, esc([d.short ' · ' T.arch_label_experimental]), L);
            end
        end

        function testSetupWhenTheLegacyIsNotOnThePath(tc)
            % opened from the repository folder without gbd_setup, the window adds the
            % folders itself, so Compute finds the legacy sizing
            legacy = fileparts(which('rgb_search'));
            tc.assertNotEmpty(legacy);
            tc.addTeardown(@() addpath(legacy));
            rmpath(legacy);
            tc.assertEqual(exist('rgb_search', 'file'), 0);
            [printed, app] = evalc('GearboxDesigner(''Visible'', ''off'');');
            tc.addTeardown(@delete, app);
            tc.verifyEqual(exist('rgb_search', 'file'), 2);
            tc.verifySubstring(printed, 'gbd_setup');
        end

        function testStaticTipLimitLocksNoStepItIsEnteredIn(tc)
            % the static tip Mach limit is a step-1 driver: entered there, its conflict
            % lands on n_prop_rpm of step 2, which stays editable while step 3 waits; the
            % limit itself can be changed or cleared again
            app = openApp(tc);
            enterStudy(app);
            typeInto(tc, app, 'M_tip_static_max', '0,65');              % allows 1.582,1 rpm < 1.700
            C = getConflicts(app);
            tc.verifyEqual({C.id}, {'n_prop_rpm'});
            tc.verifySubstring(app.MessageLabels(2).Text, C.msg_tr);
            tc.verifyEqual(states(app.StepPanels, 'Enable'), {'on', 'on', 'off'});
            tc.verifyFalse(isComputeEnabled(app));
            typeInto(tc, app, 'n_prop_rpm', '1.500');
            tc.verifyEmpty(getConflicts(app));
            tc.verifyEqual(states(app.StepPanels, 'Enable'), {'on', 'on', 'on'});
            tc.verifyTrue(isComputeEnabled(app));
            typeInto(tc, app, 'M_tip_static_max', '0,6');               % allows 1.460,5 rpm < 1.500
            C = getConflicts(app);
            tc.verifyEqual({C.id}, {'n_prop_rpm'});
            typeInto(tc, app, 'M_tip_static_max', '');                  % not given again
            tc.verifyEmpty(getConflicts(app));
            tc.verifyEqual(app.Fields.M_tip_static_max.Value, '');
            tc.verifyEqual(states(app.StepPanels, 'Enable'), {'on', 'on', 'on'});
        end

        function testTypedNumbersAndLibraryChoices(tc)
            % what a user types is read in the format of the language; the library
            % drop-downs enter their entries
            app = openApp(tc);
            typeInto(tc, app, 'D_prop_m', '2,67');
            tc.verifyEqual(app.Fields.D_prop_m.Value, '2,67');
            tc.verifyEmpty(app.MessageLabels(1).Text);
            typeInto(tc, app, 'D_prop_m', '2.67');                      % a point is no Turkish decimal separator
            tc.verifyEqual(app.MessageLabels(1).Text, sprintf(gbd.ui.str('ui_bad_number', 'tr'), '2.67'));
            tc.verifyEqual(app.Fields.D_prop_m.Value, '2,67');      % the stored value shows again
            setLanguage(app, 'en');
            typeInto(tc, app, 'D_prop_m', '2.8');
            tc.verifyEqual(app.Fields.D_prop_m.Value, '2.8');
            tc.verifyEmpty(app.MessageLabels(1).Text);
            setLanguage(app, 'tr');
            choose(tc, app.Fields.engine_id, 'study_t700');
            tc.verifyEqual(app.Fields.P_TO_kW.Value, '895');
            tc.verifySubstring(strjoin(cellstr(app.Fields.P_TO_kW.Tooltip), ' '), 'kütüphane: study_t700');
            choose(tc, app.PropellerDropDown, 'study_pc12');
            tc.verifyEqual(app.Fields.D_prop_m.Value, '2,67');
            tc.verifyEqual(app.Fields.prop_mass_kg.Value, '76,4');
            % a list field takes several numbers; a field of one number refuses them
            enterStudy(app);
            typeInto(tc, app, 'planet_counts', '3 5');
            tc.verifyEqual(app.Fields.planet_counts.Value, '3 5');
            typeInto(tc, app, 'planet_counts', '3 4 5');
            tc.verifyEqual(app.Fields.planet_counts.Value, '3 4 5');
            typeInto(tc, app, 'n_prop_rpm', '1.700 1.750');
            tc.verifyEqual(app.MessageLabels(2).Text, sprintf(gbd.ui.str('ui_one_number', 'tr'), 'n_prop_rpm'));
            tc.verifyEqual(app.Fields.n_prop_rpm.Value, '1.700');
        end

        function testGroupSeparatorReadingNoted(tc)
            % a number typed with the group separator of the language and read outside the
            % static range of its field gets a note on how it was read; the reading itself
            % stays, and 22.000 rpm (inside its range) gets no note
            app = openApp(tc);
            typeInto(tc, app, 'K_transient', '1.375');
            tc.verifyEqual(app.Fields.K_transient.Value, '1.375');         % 1375, out of range
            note = sprintf(gbd.ui.str('ui_group_read', 'tr'), '1.375', '1375', ' (1,375)');
            tc.verifySubstring(app.MessageLabels(1).Text, note);
            tc.verifySubstring(note, '“1.375” 1375 olarak okundu');
            typeInto(tc, app, 'n_out_rpm', '22.000');
            tc.verifyEqual(app.Fields.n_out_rpm.Value, '22.000');
            tc.verifyFalse(contains(app.MessageLabels(1).Text, '“22.000”'));
            tc.verifyFalse(contains(app.MessageLabels(1).Text, 'olarak okundu'));
            setLanguage(app, 'en');
            typeInto(tc, app, 'K_transient', '1,375');
            note = sprintf(gbd.ui.str('ui_group_read', 'en'), '1,375', '1375', ' (1.375)');
            tc.verifySubstring(app.MessageLabels(1).Text, note);
            tc.verifySubstring(note, '“1,375” was read as 1375');
        end

        % ---- results
        function testTraceFollowsTheLanguage(tc)
            app = openApp(tc);
            enterStudy(app);
            compute(app);
            E = app.Result.trace;
            nodes = app.TraceTree.Children;
            tc.assertNumElements(nodes, numel(E));
            tc.verifyEqual([nodes.NodeData], 1:numel(E));           % each node knows its entry
            html = app.TraceDetail.HTMLSource;                      % the first step is shown
            tc.verifySubstring(html, esc(E(1).title_tr));
            tc.verifySubstring(html, esc(E(1).note_tr));
            tc.verifySubstring(html, 'src="data:image/png;base64,');  % its formula (texImage)
            % an optional parameter not given reads as a dash, not NaN
            tc.verifySubstring(html, '<td>T_lim</td><td class="num">—</td>');
            tc.verifyFalse(contains(html, 'NaN'));
            % formula images follow the language: 3.6 is drawn 3,6 in Turkish (entry 3)
            showTraceStep(app, 3);
            image_tr = imageOf(app.TraceDetail.HTMLSource);
            setLanguage(app, 'en');
            tc.verifyNotEqual(imageOf(app.TraceDetail.HTMLSource), image_tr);
            setLanguage(app, 'tr');
            tc.verifyEqual(imageOf(app.TraceDetail.HTMLSource), image_tr);   % from the cache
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
            for k = 1:numel(E)                                      % the head of each title
                tc.verifySubstring(nodes(k).Text, sprintf('%d. %s', k, regexprep(E(k).title_en, '\s*[:(,].*$', '')));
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
            % a new run clears the status line, which named the files of the last one
            tc.assertNotEmpty(app.OutputStatus.Text);
            compute(app);
            tc.verifyEmpty(app.OutputStatus.Text);
        end

        function testFiguresOfARunStoppedByTheMassLimit(tc)
            % the run stopped by the mass limit has no design, yet gbd.report.figures
            % draws its mass breakdown and the safety factors of its lightest design
            app = openApp(tc);
            enterStudy(app);
            setValue(app, 'm_max_kg', 60);                          % the lightest design is 78,71 kg
            compute(app);
            tc.assertFalse(app.Result.ok);
            tc.verifyEqual(states([app.ScriptButton, app.ReportButton, app.FiguresButton], 'Enable'), ...
                {'on', 'on', 'on'});
            folder = newFolder(tc);
            files = exportFigures(app, folder);
            names = {'mass_breakdown.png', 'safety_factors.png'};
            tc.verifyEqual(files, fullfile(folder, 'figures', names));
            tc.verifyTrue(all(isfile(files)));
            tc.verifyEqual(app.OutputStatus.Text, sprintf(gbd.ui.str('ui_out_written', 'tr'), ...
                strjoin(fullfile('figures', names), ', ')));
        end

        function testUnexpectedErrorShownAndAppUsable(tc)         % an error during a run, no dialog
            app = openApp(tc);
            enterStudy(app);
            app.RunFcn = @failingRun;
            compute(app);
            tc.verifySubstring(app.StatusLabel.Text, 'boom');
            tc.verifyTrue(isRed(app.StatusLabel.FontColor));
            tc.verifyTrue(isComputeEnabled(app));                   % not left busy
            tc.verifyEqual(app.RunCount, 1);
            % a callback that goes through leaves the error of a run in red: it stays
            % until the inputs change
            box = app.LanguageDropDown;
            box.Value = 'en';
            box.ValueChangedFcn(box, struct('Value', 'en'));
            tc.verifySubstring(app.StatusLabel.Text, 'boom');
            tc.verifyTrue(isRed(app.StatusLabel.FontColor));
            % the next run goes through (a quick one that stops at the tooth sets)
            app.RunFcn = @gbd.run;
            setValue(app, 'planet_counts', 5);
            setValue(app, 'n_prop_rpm', 660);
            compute(app);
            tc.verifyEqual(app.RunCount, 2);
            tc.verifyFalse(contains(app.StatusLabel.Text, 'boom'));
            tc.verifyFalse(app.Result.ok);
        end

        function testTraceAndLanguageErrorsShownInRed(tc)
            % an error while showing a trace step (a formula the interpreter cannot draw)
            % or while switching the language does not escape the callback of the tree or
            % of the drop-down: it is the red status line, and the app goes on; the next
            % of these callbacks that goes through clears it, the status of the run is back
            app = openApp(tc);
            enterStudy(app);
            app.RunFcn = @(reg) undrawableEntry(gbd.run(reg), 2);   % entry 1 still draws
            compute(app);
            tc.assertTrue(~isempty(app.Result) && app.Result.ok, app.StatusLabel.Text);
            nodes = app.TraceTree.Children;
            tree = app.TraceTree;
            tree.SelectionChangedFcn(tree, struct('SelectedNodes', nodes(2)));   % a click
            verifyErrorStatus(tc, app);
            tc.verifySubstring(app.StatusLabel.Text, 'notacommand');
            box = app.LanguageDropDown;
            box.Value = 'en';
            box.ValueChangedFcn(box, struct('Value', 'en'));       % entry 2 again, in English
            tc.verifyEqual(app.Lang, 'en');
            verifyErrorStatus(tc, app);
            tree.SelectionChangedFcn(tree, struct('SelectedNodes', nodes(1)));      % başarılı tıklama
            tc.verifySubstring(app.TraceDetail.HTMLSource, esc(app.Result.trace(1).title_en));
            tc.verifyFalse(isRed(app.StatusLabel.FontColor));
            tc.verifySubstring(app.StatusLabel.Text, extractBefore(gbd.ui.str('ui_status_ok', 'en'), '%s'));
            setValue(app, 'm_max_kg', 101);                         % the app goes on
            tc.verifyFalse(isRed(app.StatusLabel.FontColor));
        end

        function testFailureAfterTheResultIsShownDropsIt(tc)
            % the views take the result, then the refresh after the run fails (the list of
            % the figures cannot read a broken trace entry): the result is dropped, every
            % view shows none, the error is the red status line, nothing escapes compute
            app = openApp(tc);
            enterStudy(app);
            app.RunFcn = @(reg) brokenForTheFigures(gbd.run(reg));
            compute(app);
            tc.verifyEmpty(app.Result);
            verifyErrorStatus(tc, app);
            verifyNoResultShown(tc, app);
            tc.verifyTrue(isComputeEnabled(app));
            goOn(app);
            app.RunFcn = @gbd.run;
            compute(app);
            tc.verifyTrue(app.Result.ok);
        end

        function testComputeLetsNothingEscape(tc)
            % even when not one view can be refreshed after a run (a part of the window
            % gone during it), compute raises nothing: the error is the red status line
            % and Compute is on again
            app = openApp(tc);
            enterStudy(app);
            app.RunFcn = @(reg) breakWindowThenRun(app, reg);
            compute(app);
            verifyErrorStatus(tc, app);
            tc.verifyTrue(isComputeEnabled(app));
        end

        function testRenderErrorOnTheFirstRunShowsNoResult(tc)
            % a result the app cannot show is not taken: before any other, every result
            % view (card, table, 3-D view, trace) stays empty, the error is the red
            % status line, nothing escapes compute and the app goes on
            app = openApp(tc);
            enterStudy(app);
            app.RunFcn = @(reg) undrawable(gbd.run(reg));
            compute(app);
            tc.verifyEqual(app.RunCount, 1);
            tc.verifyEmpty(app.Result);
            verifyErrorStatus(tc, app);
            verifyNoResultShown(tc, app);
            goOn(app);                                              % no view raises
            verifyNoResultShown(tc, app);
            app.RunFcn = @gbd.run;                                  % a good run shows in full
            compute(app);
            res = app.Result;
            tc.assertTrue(res.ok);
            v = viewsOf(app);
            mass = gbd.ui.fmt(res.R.best.mass.total, 'tr', 'Decimals', 2);
            tc.verifySubstring(v.card, mass);
            tc.verifyEqual(height(v.table), 3);
            tc.verifySubstring(v.caption, mass);
            tc.verifyEqual(v.planets, res.R.best.t.N);
            tc.verifyNumElements(v.nodes, numel(res.trace));
            tc.verifyFalse(isRed(app.StatusLabel.FontColor));
        end

        function testRenderErrorAfterAGoodRunShowsTheLastResult(tc)
            % after a good run, a result the app cannot show is not taken: every result
            % view shows the last result (stale now), none the rejected one, the error is
            % the red status line, nothing escapes compute and the app goes on
            app = openApp(tc);
            enterStudy(app);
            compute(app);
            before = app.Result;
            tc.assertTrue(before.ok);
            shown = viewsOf(app);
            setValue(app, 'planet_counts', [3 4]);                  % another design: N = 4
            app.RunFcn = @(reg) undrawable(gbd.run(reg));
            compute(app);
            tc.verifyEqual(app.RunCount, 2);
            tc.verifyEqual(app.Result, before);
            verifyErrorStatus(tc, app);
            kept = viewsOf(app);
            tc.verifyEqual(kept.table, shown.table);
            tc.verifyEqual(kept.planets, before.R.best.t.N);
            tc.verifyEqual(kept.legend, shown.legend);
            tc.verifyEqual(kept.caption, [gbd.ui.str('ui_stale_mark', 'tr') ' ' shown.caption]);
            tc.verifyEqual(kept.nodes, shown.nodes);
            tc.verifyEqual(kept.detail, shown.detail);
            tc.verifySubstring(kept.card, gbd.ui.fmt(before.R.best.mass.total, 'tr', 'Decimals', 2));
            tc.verifySubstring(kept.card, gbd.ui.str('ui_badge_stale', 'tr'));
            goOn(app);                                              % no view raises
            tc.verifyEqual(viewsOf(app).planets, before.R.best.t.N);
            app.RunFcn = @gbd.run;                                  % a good run shows in full
            compute(app);
            res = app.Result;
            tc.assertTrue(res.ok);
            tc.verifyEqual(res.R.best.t.N, 4);
            v = viewsOf(app);
            mass = gbd.ui.fmt(res.R.best.mass.total, 'tr', 'Decimals', 2);
            tc.verifySubstring(v.card, mass);
            tc.verifyEqual(height(v.table), 2);
            tc.verifySubstring(v.caption, mass);
            tc.verifyEqual(v.planets, 4);
            tc.verifySubstring(v.legend{4}, '4');
            tc.verifyNumElements(v.nodes, numel(res.trace));
            tc.verifyFalse(isRed(app.StatusLabel.FontColor));
        end

        function testMessagesFollowTheLanguage(tc)
            % a note under a step and the status line of the outputs are written again
            % in the language chosen after them; a note on a number typed in the format
            % of one language goes, as it explains that format
            app = openApp(tc);
            enterStudy(app);
            compute(app);
            exportScript(app, newFolder(tc));
            typeInto(tc, app, 'n_prop_rpm', '1.700 1.750');
            tc.verifyEqual(app.MessageLabels(2).Text, sprintf(gbd.ui.str('ui_one_number', 'tr'), 'n_prop_rpm'));
            tc.verifyEqual(app.OutputStatus.Text, sprintf(gbd.ui.str('ui_out_written', 'tr'), 'gearbox_design.m'));
            setLanguage(app, 'en');
            tc.verifyEqual(app.MessageLabels(2).Text, sprintf(gbd.ui.str('ui_one_number', 'en'), 'n_prop_rpm'));
            tc.verifyEqual(app.OutputStatus.Text, sprintf(gbd.ui.str('ui_out_written', 'en'), 'gearbox_design.m'));
            setLanguage(app, 'tr');
            typeInto(tc, app, 'D_prop_m', '2.67');                  % a point: no Turkish decimal separator
            tc.verifyEqual(app.MessageLabels(1).Text, sprintf(gbd.ui.str('ui_bad_number', 'tr'), '2.67'));
            setLanguage(app, 'en');
            tc.verifyEmpty(app.MessageLabels(1).Text);
            setLanguage(app, 'tr');
            tc.verifyEmpty(app.MessageLabels(1).Text);              % gone, not hidden
        end

        function testOutputButtonsAndFolderChoice(tc)
            % the buttons of the Outputs tab: "Seç…" asks for the folder (FolderFcn stands
            % in for uigetdir), a button writes there and says so; what cannot be written
            % is shown in red under the buttons, never as a dialog
            app = openApp(tc);
            enterStudy(app);
            compute(app);
            folder = newFolder(tc);
            app.FolderFcn = @(start, title) 0;                      % cancelled
            press(app.OutputFolderButton);
            tc.verifyEqual(app.OutputFolderField.Value, '');
            app.FolderFcn = @(start, title) folder;
            press(app.OutputFolderButton);
            tc.verifyEqual(app.OutputFolderField.Value, folder);
            press(app.ScriptButton);
            tc.verifyTrue(isfile(fullfile(folder, 'gearbox_design.m')));
            tc.verifyEqual(app.OutputStatus.Text, sprintf(gbd.ui.str('ui_out_written', 'tr'), 'gearbox_design.m'));
            tc.verifyFalse(isRed(app.OutputStatus.FontColor));
            % a folder that cannot take the files: the system's message, in red
            blocker = fullfile(folder, 'not_a_folder');
            fclose(fopen(blocker, 'w'));
            app.FolderFcn = @(start, title) blocker;
            press(app.OutputFolderButton);
            press(app.ReportButton);
            tc.verifyNotEmpty(app.OutputStatus.Text);
            tc.verifyTrue(isRed(app.OutputStatus.FontColor));
            setLanguage(app, 'en');                                 % a message it cannot rewrite goes
            tc.verifyEmpty(app.OutputStatus.Text);
            % stale results: the buttons are off, and a press anyway is refused in red
            setValue(app, 'm_max_kg', 90);
            tc.verifyEqual(char(app.FiguresButton.Enable), 'off');
            press(app.FiguresButton);
            tc.verifyEqual(app.OutputStatus.Text, gbd.ui.str('ui_out_need_fresh', 'en'));
            tc.verifyTrue(isRed(app.OutputStatus.FontColor));
            setLanguage(app, 'tr');
            tc.verifyEqual(app.OutputStatus.Text, gbd.ui.str('ui_out_need_fresh', 'tr'));
        end

        function testVisibleWindowRun(tc)
            % the visible window: a run shows the progress dialog, which is gone after it;
            % the window stays usable and closes
            tc.assumeTrue(logical(feature('ShowFigureWindows')), 'MATLAB cannot show windows here.');
            app = GearboxDesigner();
            tc.addTeardown(@delete, app);
            tc.verifyEqual(char(app.UIFigure.Visible), 'on');
            enterStudy(app);
            seen = containers.Map();
            app.RunFcn = @(reg) noteDialogThenRun(app, reg, seen);
            compute(app);
            tc.verifyTrue(seen('dialog'));                          % open during the run
            tc.verifyFalse(isvalid(seen('handle')));                % closed after it, not only forgotten
            tc.verifyEmpty(app.ProgressDialog);
            tc.verifyTrue(app.Result.ok);
            tc.verifyTrue(isComputeEnabled(app));
            fig = app.UIFigure;
            delete(app);
            tc.verifyFalse(isvalid(fig));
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

function res = noteDialogThenRun(app, reg, seen)
% Stands in for gbd.run: records whether the progress dialog is open, and the dialog,
% then runs.
d = app.ProgressDialog;
seen('dialog') = isa(d, 'matlab.ui.dialog.ProgressDialog') && isvalid(d);
seen('handle') = d; %#ok<NASGU> a handle: the caller reads it
res = gbd.run(reg);
end

function res = undrawable(res)
% A result the app cannot show: no formula of its trace can be drawn (texImage raises
% gbd:report:tex), so it fails in the trace, after the other views took it.
for k = 1:numel(res.trace)
    res.trace(k).formula_tex = '\notacommand{x}';
end
end

function res = undrawableEntry(res, k)
% A result whose trace entry k has a formula the interpreter cannot draw; the others draw.
res.trace(k).formula_tex = '\notacommand{x}';
end

function res = brokenForTheFigures(res)
% A result the views take (the first trace entry draws) but the list of its figures
% cannot read: the outputs of stage1 are no table.
res.trace(strcmp({res.trace.id}, 'stage1')).outputs = [];
end

function res = breakWindowThenRun(app, reg)
% Stands in for gbd.run: removes a part of the window every refresh writes (the status
% line of step 1), then runs.
delete(app.StepStatus(1));
res = gbd.run(reg);
end

function v = viewsOf(app)
% What the result views show: the card, the table, the 3-D view (planets drawn, legend
% and caption), the trace tree and its detail.
v.card = app.ResultCard.HTMLSource;
v.table = summaryTable(app);
v.planets = numel(findobj(app.ViewAxes, 'Tag', 'planet', 'Type', 'surface'));
v.legend = {};
lg = findall(app.UIFigure, 'Type', 'legend');
if ~isempty(lg)
    v.legend = lg(1).String;
end
v.caption = app.ViewCaption.Text;
v.nodes = arrayfun(@(n) n.Text, app.TraceTree.Children, 'UniformOutput', false);
v.detail = app.TraceDetail.HTMLSource;
end

function verifyNoResultShown(tc, app)
% Every result view as before the first run.
v = viewsOf(app);
tc.verifySubstring(v.card, esc(gbd.ui.str('ui_card_none_title', app.Lang)));
tc.verifyEqual(height(v.table), 0);
tc.verifyEqual(v.planets, 0);
tc.verifyEmpty(findobj(app.ViewAxes, 'Type', 'surface'));
tc.verifyEmpty(v.legend);
tc.verifyEmpty(v.caption);
tc.verifyNotEmpty(findobj(app.ViewAxes, 'Type', 'text', 'String', gbd.ui.str('ui_view_none', app.Lang)));
tc.verifyEmpty(v.nodes);
tc.verifySubstring(v.detail, esc(gbd.ui.str('ui_trace_none', app.Lang)));
end

function verifyArchitectureItems(tc, app, lang)
% The choices of the architecture input in the language lang: auto by its dictionary
% row, then each code of the catalog with its short name (arch_<code>_short), as
% "<code> · <short>", the codes the conflict messages name; auto, its default, chosen.
codes = {gbd.arch.catalog().code};
h = app.Fields.architecture;
tc.verifyEqual(h.ItemsData, [{''}, {'auto'}, codes]);
tc.verifyEqual(h.Items, [{gbd.ui.str('ui_choose', lang), gbd.ui.str('choice_architecture_auto', lang)}, ...
    cellfun(@(c) [c ' · ' gbd.ui.str(['arch_' c '_short'], lang)], codes, 'UniformOutput', false)]);
tc.verifyEqual(h.Value, 'auto');
end

function verifyErrorStatus(tc, app)
% The status line under Compute names an unexpected error, in red.
prefix = extractBefore(gbd.ui.str('ui_status_error', app.Lang), '%s');
tc.verifyTrue(startsWith(app.StatusLabel.Text, prefix), app.StatusLabel.Text);
tc.verifyTrue(isRed(app.StatusLabel.FontColor));
end

function goOn(app)
% What a user does next, none of which may raise: two entries, both languages and two
% trace steps.
m = studyRegistry().value('m_max_kg');
setValue(app, 'm_max_kg', m + 1);
setValue(app, 'm_max_kg', m);
setLanguage(app, 'en');
showTraceStep(app, 2);
setLanguage(app, 'tr');
showTraceStep(app, 1);
end

function typeInto(tc, app, id, text)
% Types text into the field of id and leaves it, as a user does (the field's callback).
% A field in a closed step takes no typing.
h = app.Fields.(id);
tc.assertTrue(isOpen(h), sprintf('%s is in a closed step', id));
h.Value = text;
h.ValueChangedFcn(h, struct('Value', text));
end

function choose(tc, h, value)
% Chooses value in the drop-down h, as a user does (its callback), in an open step.
tc.assertTrue(isOpen(h), 'the drop-down is in a closed step');
h.Value = value;
h.ValueChangedFcn(h, struct('Value', value));
end

function tf = isOpen(h)
% The step panel holding the component h is enabled.
p = h.Parent;
while ~isa(p, 'matlab.ui.container.Panel')
    p = p.Parent;
end
tf = strcmp(char(p.Enable), 'on');
end

function press(h)
% Presses the button h, as a user does: its callback.
h.ButtonPushedFcn(h, struct());
end

function s = imageOf(html)
% The formula image of a trace page (its data URI).
s = regexp(html, 'src="(data:image/png;base64,[^"]+)"', 'tokens', 'once');
s = s{1};
end

function txt = readUtf8(file)
fid = fopen(file, 'r');
c = onCleanup(@() fclose(fid));
txt = native2unicode(fread(fid, Inf, '*uint8').', 'UTF-8');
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
