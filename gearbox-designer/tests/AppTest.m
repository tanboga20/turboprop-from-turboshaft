classdef AppTest < matlab.unittest.TestCase
%APPTEST The app window GearboxDesigner, run through its test hooks.
%   The first tests cover the main flow: the study from its inputs to its result, an
%   unchanged value that keeps it current, a conflict that turns Compute off, results
%   marked stale after a driver change, a second Compute during a run, a failed run, the
%   stop message of an automatic run kept line by line in the card and the language
%   switch. Then the comparison of the architectures (the tool after the engine: one row
%   per candidate, a forced run's architecture alone, stale after a change of the
%   architecture, a run without a candidate left, a run of the history, a run stopped
%   by its progress function), the progress of a run, the tooltips of the inputs some
%   architectures read and a card as tall as its content. Then the conflict list: each
%   input that can resolve a conflict with the
%   direction and the bound (a bound entered as shown resolves it), without raw ids, and
%   its links, which go to the field; the run history (its file, its actions, its 50
%   entries and a run whose summary fails) and "Örnek yükle" and "Hepsini temizle", which give the
%   fresh window and the study; the list of examples at the start of step 1 (its names
%   in both languages, an example chosen from it, then the reset and the history) and
%   the question on unsaved work before the study, an example or a run of the history
%   replaces the inputs.
%   The others cover the order in which the steps open, the fields
%   (unit and live range next to each, derived values read-only with their formula as
%   the tooltip, the inputs the sizing does not read), a library engine that clears a
%   typed torque limit, a custom engine sized with the study's fixed assumptions, the
%   result of a stand-in architecture shown through the describe and draw of its
%   catalog, the setup of the path, a limit entered in step 1 that never locks its own
%   step, typed numbers and the library drop-downs (through the components' callbacks),
%   a group separator read outside a range, the calculation trace in both languages, the
%   outputs after a good and a failed run (the figures of a run stopped by the axis
%   offset too), errors of the trace and language callbacks (cleared by the next one that goes
%   through, while an error of a run stays) and of the views after a run, a result the
%   app cannot show (on the first run and after a good one: one result in every view),
%   messages that follow the language, the output buttons and the folder choice, an
%   unexpected error during a run, the visible window with its progress dialog and the
%   screenshot. Each test opens its own window, hidden (Visible 'off') but for the
%   visible-window test, and closes it.

    methods (Test)
        % ---- the main flow
        function testStudyFlow(tc)                               % the window's own run: gbd.run
            app = openApp(tc);
            app.RunFcn = @gbd.run;
            enterStudy(app, true);                                  % typed one by one, as a user does
            other = openApp(tc);
            enterStudy(other);                                      % at once, as the other tests do
            verifySameInputs(tc, other, app);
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
            tc.verifyEqual(t.mass(k), string(strrep(sprintf('%.2f', gbd.arch.massOf(best)), '.', ',')));
            tc.verifyEqual(t.state(k), string(gbd.ui.str('ui_row_selected', 'tr')));
            tc.verifyEqual(nnz(t.state ~= ""), 1);
            d = gbd.arch.m1.describe(best, 'tr');
            tc.verifyEqual([t.teeth(k), t.modules(k)], string({gbd.ui.prose(d.teeth, 'plain'), gbd.ui.prose(d.modules, 'plain')}));
            tc.verifyEqual(t.i(k), string(strrep(sprintf('%.3f', best.t.i), '.', ',')));
            tc.verifyFalse(isRed(app.StatusLabel.FontColor));
            % one mass, with two decimals, in the card, the status line and the 3-D view
            mass = strrep(sprintf('%.2f kg', gbd.arch.massOf(best)), '.', ',');
            tc.verifySubstring(app.ResultCard.HTMLSource, mass);
            tc.verifySubstring(app.StatusLabel.Text, mass);
            tc.verifySubstring(app.StatusLabel.Text, d.short);
            % the 3-D view of the selected design (the draw of M1) with its numbers
            tc.verifyNumElements(findobj(app.ViewAxes, 'Tag', 'planet', 'Type', 'surface'), best.t.N);
            tc.verifySubstring(app.ViewCaption.Text, mass);
            tc.verifySubstring(app.ViewCaption.Text, gbd.ui.prose(d.line, 'plain'));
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
            verifySays(tc, app.ResultCard.HTMLSource, {'M1', 'helis', 'kademe'});
            tc.verifySubstring(app.ResultCard.HTMLSource, esc(gbd.ui.str('sum_offset', 'tr')));
            tc.verifySubstring(app.Header.HTMLSource, 'kaçık birinci kademe');
            tc.verifySubstring(app.Header.HTMLSource, gbd.arch.labelWord('M1', 'tr'));      % the label data/labels.csv records
            tc.verifyFalse(contains(app.Header.HTMLSource, 'helisel'));
            tc.verifyFalse(contains(app.ResultCard.HTMLSource, 'ofset'));
            % the study's own architecture keeps the study's assumptions: no notice
            tc.verifyFalse(contains(app.ResultCard.HTMLSource, 'class="notice"'));
            % the card's safety rows: the lowest gear safety factors and the shaft safety
            % nearest to its limit (the summary's line); the table under the card holds
            % the selected design of each group
            T = gbd.ui.str('tr');
            verifySays(tc, T.sum_safety, {'emniyet'});
            [~, rows] = gbd.report.summaryText(app.Result, 'tr');
            shaft = rows(strcmp(rows(:, 1), T.sum_shaft_safety), 2);
            tc.assertNumElements(shaft, 1);
            tc.verifySubstring(app.ResultCard.HTMLSource, esc(T.sum_safety));
            tc.verifySubstring(app.ResultCard.HTMLSource, esc(T.sum_shaft_safety));
            tc.verifySubstring(app.ResultCard.HTMLSource, gbd.ui.prose(shaft{1}, 'html'));
            verifySays(tc, T.ui_table_title, {'seçilen', 'tasarım'});
            verifySays(tc, gbd.ui.str('ui_table_title', 'en'), {'selected', 'design'});
            tc.verifyNumElements(findall(app.UIFigure, 'Type', 'uilabel', 'Text', T.ui_table_title), 1);
        end

        function testCachedRunEqualsTheRun(tc)
            % the run the other tests of this class share is the one gbd.run gives, its
            % progress calls and the registry's revision too, kept or not
            reg = studyRegistry();
            seen = containers.Map('KeyType', 'double', 'ValueType', 'any');
            kept = containers.Map('KeyType', 'double', 'ValueType', 'any');
            expected = gbd.run(reg, 'Progress', @(varargin) noteCall(seen, varargin));
            cachedRun(reg);
            res = cachedRun(reg, 'Progress', @(varargin) noteCall(kept, varargin));
            tc.verifyTrue(expected.ok, expected.message);
            tc.verifyEqual(rmfield(res, 'catalog'), rmfield(expected, 'catalog'));
            tc.verifyEqual({res.catalog.code}, {expected.catalog.code});
            % one call before each arrangement; a second run of the same inputs weighs fewer designs
            % again, so the calls that count them (weigh_M1) differ
            runs = @(calls) calls(~cellfun(@(c) startsWith(c{1}, {'weigh_', 'width_'}), calls));
            tc.verifyNotEmpty(runs(seen.values));
            tc.verifyEqual(runs(kept.values), runs(seen.values));
            % other inputs are another run
            reg.set('offset_min_mm', 2000, 'test');
            res = cachedRun(reg);
            tc.verifyFalse(res.ok);
            tc.verifyEqual(res.revision, reg.revision());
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
            setValue(app, 'SH_min', 1.2);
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
            text = visibleText(app.ConflictViews(2).HTMLSource);
            verifySays(tc, text, {1750, 'rpm', 'sınır'});
            verifySays(tc, text, {1703.5, 'rpm', 'azalt'});
            tc.verifySubstring(app.ConflictViews(2).HTMLSource, 'color:#b42318');
            tc.verifyGreaterThan(app.ConflictViews(2).Parent.RowHeight{app.ConflictViews(2).Layout.Row}, 0);
            setLanguage(app, 'en');
            text = visibleText(app.ConflictViews(2).HTMLSource);
            verifySays(tc, text, {1750, 'rpm', 'speed', 'limit'});
            verifySays(tc, text, {1703.5, 'rpm', 'decrease'});
            % fixed: the message goes and Compute opens
            setValue(app, 'n_prop_rpm', 1700);
            tc.verifyEmpty(getConflicts(app));
            tc.verifyEmpty(visibleText(app.ConflictViews(2).HTMLSource));
            tc.verifyEqual(app.ConflictViews(2).Parent.RowHeight{app.ConflictViews(2).Layout.Row}, 0);
            tc.verifyEmpty(app.MessageLabels(2).Text);
            tc.verifyTrue(isComputeEnabled(app));
        end

        % ---- conflicts that say which input to change and how
        function testConflictSaysWhichInputToChangeAndHow(tc)
            % the tip Mach limit of a PT6A-like propeller (D 2,362 m at 2.189,4 rpm) at the
            % study's cruise point: the reason first, then every input that can resolve it
            % alone within its range with its value, the direction and the bound (a bound
            % entered as shown resolves it); the cruise speed and altitude, which cannot,
            % are left out
            app = openApp(tc);
            enterStudy(app);
            setValue(app, 'D_prop_m', 2.362);
            setValue(app, 'n_prop_rpm', 2189.4);
            C = getConflicts(app);
            tc.assertEqual({C.id}, {'n_prop_rpm'});
            html = app.ConflictViews(2).HTMLSource;
            text = visibleText(html);
            verifySays(tc, text, {2189.4, 'rpm', 0.85, 0.9425, 'sınır', 'devir', 'seyir'});
            verifySays(tc, text, {2189.4, 'rpm', 1925.6, 'azalt'});
            fixes = {'D_prop_m', 'Pervane çapı (D) şimdi 2,362 m. Azalt, en çok ', ' m olabilir.'
                'M_tip_max', 'Seyirde uç Mach sınırı (Mtip,max) şimdi 0,85. Artır, en az ', ' olmalı.'
                'n_cruise_pct', 'Seyirdeki pervane devri (ncr) şimdi %100. Azalt, en çok %', ' olabilir.'};
            for j = 1:size(fixes, 1)
                tc.verifySubstring(html, sprintf('data-id="%s"', fixes{j, 1}));
                bound = regexp(text, [regexptranslate('escape', fixes{j, 2}) '([\d.,]+)' ...
                    regexptranslate('escape', fixes{j, 3})], 'tokens', 'once');
                tc.assertNotEmpty(bound, fixes{j, 1});
                old = inputState(app).values.(fixes{j, 1});
                setValue(app, fixes{j, 1}, gbd.ui.parseNum(bound{1}, 'tr'));     % entered as shown
                tc.verifyEmpty(getConflicts(app), fixes{j, 1});
                setValue(app, fixes{j, 1}, old);
            end
            for id = {'V_cruise_kmh', 'h_cruise_m'}
                tc.verifyFalse(contains(html, sprintf('data-id="%s"', id{1})), id{1});
            end
            % the status line of the step names the input as readably
            tc.verifyEqual(char(app.StepStatus(2).Interpreter), 'html');
            tc.verifyEqual(app.StepStatus(2).Text, ...
                sprintf(gbd.ui.str('ui_step_conflict', 'tr'), gbd.ui.symbolHtml('n_prop_rpm', 'tr')));
            verifyNoRawIds(tc, app);
            setLanguage(app, 'en');
            text = visibleText(app.ConflictViews(2).HTMLSource);
            verifySays(tc, text, {2189.4, 'rpm', 1925.6, 'speed', 'decrease'});
            verifySays(tc, text, {2.362, 'diameter', 'decrease'});
            verifySays(tc, text, {0.85, 'increase'});
            verifyNoRawIds(tc, app);
        end

        function testConflictBelowItsMinimumOrOfAChoice(tc)
            % a value below its minimum is to be increased, here to the thrust the first step of
            % the mission takes, which is above the smallest one allowed; a choice names the choices
            % that resolve it, and so does each choice input behind it that can
            app = openApp(tc);
            enterStudy(app);
            setValue(app, 'thrust_N', 50);
            verifySays(tc, visibleText(app.ConflictViews(2).HTMLSource), {50, 18000, 'artır'});
            setLanguage(app, 'en');
            verifySays(tc, visibleText(app.ConflictViews(2).HTMLSource), {50, 18000, 'increase'});
            setLanguage(app, 'tr');
            setValue(app, 'thrust_N', 20000);
            setValue(app, 'architecture', 'M4');            % M4 needs a coaxial propeller axis
            html = app.ConflictViews(1).HTMLSource;
            text = visibleText(html);
            T = gbd.ui.str('tr');
            verifySays(tc, text, {'M4', 'mimari', gbd.arch.genericName('M4', 'tr'), ...
                T.choice_axis_layout_offset});
            verifySays(tc, text, {'mimari', gbd.arch.genericName('M4', 'tr'), T.choice_architecture_auto, ...
                gbd.arch.genericName('M0', 'tr'), gbd.arch.genericName('M1', 'tr')});
            verifySays(tc, text, {T.choice_axis_layout_offset, T.choice_axis_layout_coaxial, ...
                T.choice_axis_layout_any});
            tc.verifyFalse(contains(html, 'data-id="prop_rotation"'));      % no direction resolves it
            verifyNoRawIds(tc, app);
            setLanguage(app, 'en');
            tc.verifySubstring(visibleText(app.ConflictViews(1).HTMLSource), ...
                sprintf('Choose one of these: %s, %s, %s', gbd.ui.str('choice_architecture_auto', 'en'), ...
                gbd.arch.genericName('M0', 'en'), gbd.arch.genericName('M1', 'en')));
            verifyNoRawIds(tc, app);
        end

        function testConflictLinkGoesToTheField(tc)
            % a click on an input of the conflict list (the event its page sends) shows its
            % field highlighted with its allowed range for about three seconds; a field in
            % a locked step is unlocked for the fix
            app = openApp(tc);
            enterStudy(app);
            setValue(app, 'D_prop_m', 2.362);
            setValue(app, 'n_prop_rpm', 2189.4);
            view = app.ConflictViews(2);
            tc.verifySubstring(view.HTMLSource, 'sendEventToMATLAB');
            click(view, 'D_prop_m');
            tc.verifyEqual(app.Highlighted, 'D_prop_m');
            tc.verifyEqual(app.Fields.D_prop_m.BackgroundColor, app.HIGHLIGHT_COLOR);
            tc.verifyEqual(app.Ranges.D_prop_m.BackgroundColor, app.HIGHLIGHT_COLOR);
            tc.verifyNotEqual(app.Fields.n_prop_rpm.BackgroundColor, app.HIGHLIGHT_COLOR);
            started = tic;
            click(view, 'n_prop_rpm');                      % the highlight moves
            tc.verifyEqual(app.Highlighted, 'n_prop_rpm');
            tc.verifyEqual(app.Fields.D_prop_m.BackgroundColor, [1 1 1]);
            tc.verifyEqual(app.Ranges.D_prop_m.BackgroundColor, 'none');
            tc.verifyEqual(app.Fields.n_prop_rpm.BackgroundColor, app.HIGHLIGHT_COLOR);
            % it lasts three seconds: one timer, that of the last click, set to them, ends
            % it by itself and not before. How long a busy computer then takes to run the
            % timer is not the window's
            t = timerfindall('Tag', 'gbd.tools.design.EnginePage.highlight');
            tc.assertNumElements(t, 1);
            tc.verifyEqual(t.StartDelay, 3);
            tc.verifyEqual(char(t.ExecutionMode), 'singleShot');
            while (~isempty(app.Highlighted) || isvalid(t)) && toc(started) < 60
                pause(0.1);
            end
            tc.verifyEmpty(app.Highlighted);
            tc.verifyFalse(isvalid(t), 'the timer is deleted when it has run');
            tc.verifyGreaterThan(toc(started), 2.9);
            tc.verifyNotEqual(app.Fields.n_prop_rpm.BackgroundColor, app.HIGHLIGHT_COLOR);
            tc.verifyEqual(app.Ranges.n_prop_rpm.BackgroundColor, 'none');
            % step 1 incomplete: step 2 locks, its conflict stands; the link unlocks it. The
            % list stands outside the step's panel, so its links work while it is locked
            setValue(app, 'P_TO_kW', []);
            tc.verifyEqual(states(app.StepPanels, 'Enable'), {'on', 'off', 'off'});
            tc.verifyNotEmpty(visibleText(app.ConflictViews(2).HTMLSource));
            p = app.ConflictViews(2).Parent;
            page = pageRoot(app, 'design.engine');             % the one panel around it, which never locks
            while ~isa(p, 'matlab.ui.Figure')
                tc.verifyFalse(isa(p, 'matlab.ui.container.Panel') && p ~= page);
                p = p.Parent;
            end
            click(app.ConflictViews(2), 'n_prop_rpm');
            t = timerfindall('Tag', 'gbd.tools.design.EnginePage.highlight');
            tc.assertNumElements(t, 1);
            t.TimerFcn = '';                                % its time does not run out during the entry
            tc.verifyEqual(states(app.StepPanels, 'Enable'), {'on', 'on', 'off'});
            typeInto(tc, app, 'n_prop_rpm', '1.700');
            tc.verifyEmpty(getConflicts(app));
            tc.verifyEqual(states(app.StepPanels, 'Enable'), {'on', 'off', 'off'});   % locked again
            % an entry does not end the highlight
            tc.verifyEqual(app.Highlighted, 'n_prop_rpm');
            tc.verifyEqual(app.Fields.n_prop_rpm.BackgroundColor, app.HIGHLIGHT_COLOR);
            % an unknown id or another event does nothing
            click(app.ConflictViews(2), 'no_such_input');
            view.HTMLEventReceivedFcn(view, struct('HTMLEventName', 'other', 'HTMLEventData', 'D_prop_m'));
            tc.verifyEqual(app.Highlighted, 'n_prop_rpm');
            tc.verifyFalse(isRed(app.StatusLabel.FontColor));
        end

        % ---- the run history
        function testHistoryKeepsEveryRun(tc)
            file = fullfile(newFolder(tc), 'history.mat');
            app = openApp(tc, 'HistoryFile', file);
            tc.verifyEqual(height(historyTable(app)), 0);
            enterStudy(app);
            compute(app);
            t = historyTable(app);
            tc.assertEqual(height(t), 1);
            tc.verifyEqual(t.Properties.VariableNames, {'no', 'time', 'inputs', 'arch', 'teeth', 'N', 'mass', 'state'});
            tc.verifyEqual(t.no(1), "1");
            tc.verifyTrue(matches(t.time(1), regexpPattern('\d\d\.\d\d\.\d{4} \d\d:\d\d:\d\d')), t.time(1));
            tc.verifyEqual(t.inputs(1), "895 kW · 22.000 → 1.700 rpm · i = 12,941");
            tc.verifyEqual(t.arch(1), "M1 (" + gbd.ui.str('ui_hist_forced', 'tr') + ")");
            tc.verifyEqual(t.teeth(1), "z1/z2 = 31/90 · zs/zp/zr = 35/43/121");
            tc.verifyEqual([t.N(1), t.mass(1)], ["4", string(studyPins('tr').settled)]);
            tc.verifyEqual(t.state(1), string(gbd.ui.str('ui_hist_ok', 'tr')));
            % a run without a design is kept as well, with its message; newest first
            setValue(app, 'offset_min_mm', 2000);
            compute(app);
            tc.assertFalse(app.Result.ok);
            t = historyTable(app);
            tc.assertEqual(height(t), 2);
            tc.verifyEqual(t.no', ["2" "1"]);
            tc.verifyEqual(t.state(1), string(gbd.ui.prose(strtrim(extractBefore([app.Result.message newline], newline)), 'plain')));
            tc.verifyEqual([t.N(1), t.mass(1)], ["—", "—"]);
            % Load inputs: the inputs of the first run in the fields, the result shown stale
            loadHistoryInputs(app, 2);
            tc.verifyEqual(app.Fields.offset_min_mm.Value, '');
            tc.verifyTrue(resultsStale(app));
            tc.verifySubstring(app.ResultCard.HTMLSource, esc(gbd.ui.str('ui_badge_stale', 'tr')));
            % Show result of a run of this session: its result in every view, current, no run
            setValue(app, 'SH_min', 1.4);
            openTool(app, 'design.history');
            showHistoryResult(app, 2);
            tc.verifyEqual(currentTool(app), 'design.result');
            tc.verifyEqual(app.RunCount, 2);
            tc.verifyEqual(app.Fields.SH_min.Value, '1,2');
            tc.verifyTrue(app.Result.ok);
            tc.verifyFalse(resultsStale(app));
            tc.verifySubstring(app.ResultCard.HTMLSource, [studyPins('tr').settled ' kg']);
            tc.verifyEqual(height(summaryTable(app)), 3);
            tc.verifyGreaterThanOrEqual(traceNodeCount(app), 12);
            tc.verifySubstring(app.ViewCaption.Text, [studyPins('tr').settled ' kg']);
            tc.verifyTrue(isComputeEnabled(app));
            % English
            setLanguage(app, 'en');
            t = historyTable(app);
            tc.verifyEqual(t.inputs(2), "895 kW · 22,000 → 1,700 rpm · i = 12.941");
            tc.verifyEqual(t.arch(2), "M1 (" + gbd.ui.str('ui_hist_forced', 'en') + ")");
            tc.verifyEqual(t.state(1), string(gbd.ui.prose(strtrim(extractBefore([app.History(1).summary.message_en newline], ...
                newline)), 'plain')));
            setLanguage(app, 'tr');
            % the file keeps the inputs and summaries only; a new window reads them and
            % computes again a run it holds no result of
            S = load(file);
            tc.verifyNumElements(S.history, 2);
            tc.verifyFalse(isfield(S.history, 'result'));
            other = openApp(tc, 'HistoryFile', file);
            tc.verifyEqual(historyTable(other), historyTable(app));
            openTool(other, 'design.history');                 % shown from the history's page
            showHistoryResult(other, 2);
            tc.verifyEqual(currentTool(other), 'design.result');
            tc.verifyEqual(other.RunCount, 1);
            tc.verifyTrue(other.Result.ok);
            tc.verifyEqual(other.Result.R.best.mass.total, app.Result.R.best.mass.total, 'AbsTol', 1e-9);
            tc.verifyEqual(height(historyTable(other)), 3);
            % Delete, and Clear history after asking (Cancel keeps it)
            deleteHistoryEntry(other, 1);
            tc.verifyEqual(historyTable(other).no', ["2" "1"]);
            other.ConfirmFcn = @(varargin) varargin{5}{2};
            clearHistory(other);
            tc.verifyEqual(height(historyTable(other)), 2);
            other.ConfirmFcn = @(varargin) varargin{5}{1};
            clearHistory(other);
            tc.verifyEqual(height(historyTable(other)), 0);
            S = load(file);
            tc.verifyEmpty(S.history);
        end

        function testHistoryRowsOfTheArchitectures(tc)
            % a run of M2 in the history: its teeth without the planet counts, the planet
            % counts of both stages as its 3-D view writes them, its mass, in both
            % languages; a run of M4 keeps the form of one stage (M1's row is pinned in
            % testHistoryKeepsEveryRun). No entry keeps the valid designs of its search,
            % nor those of the candidates of an automatic run. The three rows go through
            % the history file: a second window on it shows the same table, the counts of
            % both runs of M2 as text, in both languages
            file = fullfile(newFolder(tc), 'history.mat');
            app = openApp(tc, 'HistoryFile', file);
            enterStudy(app);
            values = {'architecture', 'M2'; 'axis_layout', 'coaxial'; 'P_TO_kW', 559.3; ...
                'P_MC_kW', 559.3; 'D_prop_m', 2.362; 'n_cruise_pct', 85; 'n_out_rpm', 15000; 'n_prop_rpm', 1000};
            for k = 1:size(values, 1)
                setValue(app, values{k, :});
            end
            compute(app);
            tc.assertTrue(app.Result.ok, app.Result.message_en);
            L = app.Result.R.best;
            t = historyTable(app);
            tc.assertEqual(height(t), 1);
            tc.verifyEqual(t.teeth(1), string(sprintf('zs/zp/zr = %d/%d/%d · %d/%d/%d', L.t1.zs, L.t1.zp, ...
                L.t1.zr, L.t2.zs, L.t2.zp, L.t2.zr)));
            tc.verifyEqual([t.N(1), t.mass(1)], [string(sprintf('%d + %d', L.t1.N, L.t2.N)), ...
                string(gbd.ui.fmt(gbd.arch.massOf(L), 'tr', 'Decimals', 2))]);
            setLanguage(app, 'en');
            t = historyTable(app);
            tc.verifyEqual(t.teeth(1), string(sprintf('zs/zp/zr = %d/%d/%d · %d/%d/%d', L.t1.zs, L.t1.zp, ...
                L.t1.zr, L.t2.zs, L.t2.zp, L.t2.zr)));
            tc.verifyEqual([t.N(1), t.mass(1)], [string(sprintf('%d + %d', L.t1.N, L.t2.N)), ...
                string(gbd.ui.fmt(gbd.arch.massOf(L), 'en', 'Decimals', 2))]);
            setLanguage(app, 'tr');
            tc.verifyEmpty(app.History(1).result.R.designs);
            forced = L;
            % an automatic run: M2 its only candidate at i = 15 on a coaxial axis
            setValue(app, 'architecture', 'auto');
            compute(app);
            tc.assertTrue(app.Result.ok, app.Result.message_en);
            tc.assertEqual(app.Result.arch, 'M2');
            auto = app.Result.R.best;
            e = app.History(1).result;
            tc.verifyEmpty(e.R.designs);
            for c = reshape(e.candidates, 1, [])
                if isstruct(c.R)
                    tc.verifyEmpty(c.R.designs, c.code);
                end
            end
            % M4: one stage, one planet count
            setValue(app, 'architecture', 'M4');
            setValue(app, 'n_out_rpm', 9000);
            setValue(app, 'n_prop_rpm', 1500);
            compute(app);
            tc.assertTrue(app.Result.ok, app.Result.message_en);
            L = app.Result.R.best;
            t = historyTable(app);
            tc.verifyEqual(t.teeth(1), string(sprintf('zs/zp/zr = %d/%d/%d', L.t.zs, L.t.zp, L.t.zr)));
            tc.verifyEqual([t.N(1), t.mass(1)], [string(sprintf('%d', L.t.N)), ...
                string(gbd.ui.fmt(gbd.arch.massOf(L), 'tr', 'Decimals', 2))]);
            tc.verifyEmpty(app.History(1).result.R.designs);
            % the three runs, newest first: the automatic run and the forced run of M2
            % read the planet counts of both stages with their masses; a second window on the file reads the same
            tc.assertEqual(height(t), 3);
            counts = @(L) string(sprintf('%d + %d', L.t1.N, L.t2.N));
            tc.verifyEqual(t.N(2:3)', [counts(auto), counts(forced)]);
            tc.verifyEqual(t.mass(2:3)', [string(gbd.ui.fmt(gbd.arch.massOf(auto), 'tr', 'Decimals', 2)), ...
                string(gbd.ui.fmt(gbd.arch.massOf(forced), 'tr', 'Decimals', 2))]);
            other = openApp(tc, 'HistoryFile', file);
            for lang = {'tr', 'en'}
                setLanguage(app, lang{1});
                setLanguage(other, lang{1});
                tc.verifyEqual(historyTable(other), historyTable(app), lang{1});
            end
            tc.verifyEqual(historyTable(other).N(2:3)', [counts(auto), counts(forced)]);
        end

        function testHistoryButtonsActOnTheSelectedRow(tc)
            app = openApp(tc);
            enterStudy(app);
            compute(app);
            buttons = [app.HistoryLoadButton, app.HistoryShowButton, app.HistoryDeleteButton];
            tc.verifyEqual(states(buttons, 'Enable'), {'off', 'off', 'off'});
            tc.verifyEqual(char(app.HistoryClearButton.Enable), 'on');
            selectRow(app.HistoryTable, 1);
            tc.verifyEqual(states(buttons, 'Enable'), {'on', 'on', 'on'});
            setValue(app, 'SH_min', 1.4);
            app.ChoiceFcn = @(text, options) 2;                     % Kaydetme: the work goes
            press(app.HistoryLoadButton);
            tc.verifyEqual(app.Fields.SH_min.Value, '1,2');
            press(app.HistoryDeleteButton);
            tc.verifyEqual(height(historyTable(app)), 0);
            tc.verifyEqual(states([buttons, app.HistoryClearButton], 'Enable'), {'off', 'off', 'off', 'off'});
        end

        function testHistoryKeepsTheLastFiftyAndSurvivesABadFile(tc)
            folder = newFolder(tc);
            file = fullfile(folder, 'history.mat');
            fid = fopen(file, 'w');
            fwrite(fid, 'not a MAT file');
            fclose(fid);
            app = openApp(tc, 'HistoryFile', file);         % unreadable: empty, no error
            tc.verifyEqual(height(historyTable(app)), 0);
            enterStudy(app);
            app.RunFcn = @(reg) gbd.run(struct('bogus', 1));   % a quick run without a design
            for k = 1:52
                compute(app);
            end
            t = historyTable(app);
            tc.verifyEqual(height(t), 50);
            tc.verifyEqual(t.no([1 end])', ["52" "3"]);
            S = load(file);
            tc.verifyNumElements(S.history, 50);
            other = openApp(tc, 'HistoryFile', fullfile(folder, 'none', 'history.mat'));   % missing
            tc.verifyEqual(height(historyTable(other)), 0);
            % a file that loads but holds a field of another type (text, a logical N or
            % mass, an ok of NaN), an N that is text but not the planet counts of stages
            % ('3 +', 'abc', two rows) or a summary that is a struct array: those entries
            % are left out, the window opens with the others; the counts of two stages as
            % text ('3 + 5') are kept and shown
            good = struct('arch', 'M1', 'mode', 'forced', 'ok', true, 'teeth', 'z', 'N', 5, ...
                'mass', 79.36, 'message_tr', '', 'message_en', '');
            [text, logicalMass, logicalN, nanOk, counts, partial, letters, rows] = deal(good);
            text.mass = 'abc';
            logicalMass.mass = true;
            logicalN.N = true;
            nanOk.ok = NaN;
            counts.arch = 'M2';
            counts.N = '3 + 5';
            partial.N = '3 +';
            letters.N = 'abc';
            rows.N = ['3 + 5'; '4 + 4'];
            inputs = struct('values', struct('P_TO_kW', 895, 'n_out_rpm', 22000, 'n_prop_rpm', 1700), ...
                'sources', struct());
            history = struct('no', {16, 15, 14, 13, 12, 11, 10, 9, 8, 7}, 'time', 739000, 'inputs', inputs, ...
                'summary', {[good good], rows, letters, partial, counts, nanOk, logicalN, logicalMass, text, good});
            typed = fullfile(folder, 'typed.mat');
            save(typed, 'history');
            other = openApp(tc, 'HistoryFile', typed);
            t = historyTable(other);
            tc.verifyEqual(t.no', ["12" "7"]);
            tc.verifyEqual(t.N', ["3 + 5" "5"]);
            tc.verifyEqual(t.mass', ["79,36" "79,36"]);
        end

        function testHistoryKeepsARunWhoseSummaryFails(tc)
            % a run whose description raises once the run is done: its row stays in the
            % history and in its file with the run's mass and messages, without teeth and
            % planet counts, and the error reaches the status line in red
            file = fullfile(newFolder(tc), 'history.mat');
            app = openApp(tc, 'HistoryFile', file);
            enterStudy(app);
            setValue(app, 'architecture', 'auto');
            app.RunFcn = @(reg) gbd.run(reg, 'Catalog', stubCatalog(struct('code', 'S1', 'mass', 61.5, ...
                'fail', 'describe')));
            compute(app);
            t = historyTable(app);
            tc.assertEqual(height(t), 1);
            tc.verifyEqual([t.arch(1), t.teeth(1), t.N(1), t.mass(1)], ["S1 (otomatik)", "—", "—", "61,50"]);
            tc.verifyEqual(t.state(1), string(gbd.ui.str('ui_hist_ok', 'tr')));
            verifyErrorStatus(tc, app);
            tc.verifySubstring(char(app.StatusLabel.Text), 'the description failed');
            S = load(file);
            tc.verifyNumElements(S.history, 1);
            tc.verifyEqual(S.history(1).summary.mass, 61.5);
        end

        function testHistoryFileSharedByTwoWindows(tc)
            % two windows on one history file keep each other's runs: before each write a
            % window reads the file again and merges by entry (its time and a random id
            % written with it), the newest first; a run one window deletes does not come
            % back from the other
            file = fullfile(newFolder(tc), 'history.mat');
            a = openApp(tc, 'HistoryFile', file);
            b = openApp(tc, 'HistoryFile', file);
            for app = [a, b]
                enterStudy(app);
                app.RunFcn = @(reg) gbd.run(struct('bogus', 1));   % a quick run without a design
            end
            compute(a);
            compute(b);
            compute(a);
            S = load(file);
            tc.verifyNumElements(S.history, 3);
            tc.verifyTrue(all(cellfun(@(x) ischar(x) && ~isempty(x), {S.history.id})));
            tc.verifyNumElements(unique({S.history.id}), 3);
            tc.verifyTrue(issorted([S.history.time], 'descend'));
            tc.verifyEqual(height(historyTable(a)), 3);
            tc.verifyEqual(historyTable(openApp(tc, 'HistoryFile', file)), historyTable(a));
            % the run of b deleted in a stays deleted when b writes again
            own = find(strcmp({a.History.id}, b.History(1).id));
            tc.assertNumElements(own, 1);
            deleteHistoryEntry(a, own);
            compute(b);
            S = load(file);
            tc.verifyNumElements(S.history, 3);
            tc.verifyEqual(sort({S.history.id}), sort([{b.History(1).id}, {a.History.id}]));
            tc.verifyEqual(height(historyTable(b)), 3);
            % Clear history in one window clears the file; the other does not refill it
            a.ConfirmFcn = @(varargin) varargin{5}{1};
            clearHistory(a);
            compute(b);
            S = load(file);
            tc.verifyNumElements(S.history, 1);
            tc.verifyEqual(S.history.id, b.History(1).id);
        end

        function testHistoryKeepsItsRunsWhenTheFileCannotBeRead(tc)
            % a file that cannot be read once the window has read it (damaged, or caught
            % in the middle of another window's write) is no deletion: the window keeps
            % its runs, does not write over the file and writes again, merged, once the
            % file reads again
            folder = newFolder(tc);
            file = fullfile(folder, 'history.mat');
            app = openApp(tc, 'HistoryFile', file);
            enterStudy(app);
            app.RunFcn = @(reg) gbd.run(struct('bogus', 1));   % a quick run without a design
            compute(app);
            compute(app);
            good = fullfile(folder, 'good.mat');
            copyfile(file, good);
            fid = fopen(file, 'w');
            fwrite(fid, 'not a MAT file');
            fclose(fid);
            compute(app);
            tc.verifyEqual(height(historyTable(app)), 3);
            tc.verifyEqual(fileread(file), 'not a MAT file');     % not written over, not emptied
            % a second window opened on the damaged file starts empty and keeps its runs
            other = openApp(tc, 'HistoryFile', file);
            tc.verifyEqual(height(historyTable(other)), 0);
            % the file reads again: the next write merges the window's runs into it
            copyfile(good, file);
            compute(app);
            S = load(file);
            tc.verifyNumElements(S.history, 4);
            tc.verifyEqual(sort({S.history.id}), sort({app.History.id}));
            tc.verifyEqual(height(historyTable(app)), 4);
            tc.verifyEmpty(dir(fullfile(folder, 'tp*')));         % no temporary file left
        end

        % ---- the reset buttons
        function testClearAllGivesTheFreshWindow(tc)
            app = openApp(tc);
            enterStudy(app);
            compute(app);
            setValue(app, 'n_prop_rpm', 1750);              % a conflict too
            app.ConfirmFcn = @(varargin) varargin{5}{2};    % Cancel: nothing changes
            press(app.ClearAllButton);
            tc.verifyEqual(inputState(app).values.n_prop_rpm, 1750);
            tc.verifyNotEmpty(app.Result);
            app.ConfirmFcn = @(varargin) varargin{5}{1};
            press(app.ClearAllButton);
            verifySameInputs(tc, app, openApp(tc));
            verifyNoResultShown(tc, app);
            tc.verifyEmpty(app.Result);
            tc.verifyEqual(states(app.StepPanels, 'Enable'), {'on', 'off', 'off'});
            tc.verifyEqual(app.PropellerDropDown.Value, '');
            tc.verifyFalse(isComputeEnabled(app));
            tc.verifyEqual(height(historyTable(app)), 1);   % the history is kept
        end

        function testLoadExampleGivesEveryExample(tc)
            app = openApp(tc);
            app.ChoiceFcn = @(text, options) 2;                     % Kaydetme: the work goes
            setValue(app, 'P_TO_kW', 500);
            typeInto(tc, app, 'K_transient', '1,5');
            choose(tc, app.LoadExampleDropDown, 'study_t700');
            study = openApp(tc);
            applyExample(study, 'study_t700');              % each value with its source
            verifySameInputs(tc, app, study);
            tc.verifyEqual(app.ExampleDropDown.Value, 'study_t700');
            tc.verifyEqual(app.LoadExampleDropDown.Value, '');              % its name again
            tc.verifyEqual(app.LoadExampleDropDown.Items{1}, gbd.ui.str('ui_load_example', 'tr'));
            tc.verifyEqual(states(app.StepPanels, 'Enable'), {'on', 'on', 'on'});
            tc.verifyEqual(app.PropellerDropDown.Value, 'study_pc12');
            tc.verifyTrue(isComputeEnabled(app));
            % after a run as well: the result goes, the history stays
            compute(app);
            setValue(app, 'SH_min', 1.4);
            choose(tc, app.LoadExampleDropDown, 'study_t700');
            verifySameInputs(tc, app, study);
            verifyNoResultShown(tc, app);
            tc.verifyEqual(height(historyTable(app)), 1);
            for m = gbd.mat.inputs()                        % the example leaves the materials to the app
                setValue(app, m.id, gbd.lib.studyCase().(m.id));
            end
            setValue(app, 'face_width_ratio', 0.8);
            compute(app);                                   % the study's numbers at the study's width
            tc.verifyEqual(gbd.arch.massOf(app.Result.R.best), studyPins().settled, 'AbsTol', 1e-6);
            % the list holds every engine of the library, and none keeps a value of another
            E = gbd.lib.readLibrary(fullfile(fileparts(which('gbd_setup')), 'data', 'engines.csv'), {});
            ids = app.LoadExampleDropDown.ItemsData(2:end);
            tc.verifyEqual(sort(ids(~startsWith(ids, '#'))), reshape(sort(cellstr(E.id)), 1, []));
            for id = {'pt6a_1971', 'ct7_9'}
                choose(tc, app.LoadExampleDropDown, id{1});
                fresh = openApp(tc);
                applyExample(fresh, id{1});
                verifySameInputs(tc, app, fresh);
            end
        end

        % ---- the examples
        function testExampleDropDown(tc)
            % the examples at the start of step 1, each by its name in the language of
            % the interface (the stage-level case pt6_ts1 is none of them); one chosen
            % from the list fills the three steps with its values and sources, as
            % gbd.lib.applyExample does, and names its propeller in the propeller list;
            % a stand-in run of it carries the notice of the study's fixed assumptions
            app = openApp(tc);
            h = app.ExampleDropDown;
            entry = ~startsWith(h.ItemsData, '#') & ~strcmp(h.ItemsData, '');    % no heading, no prompt
            ids = h.ItemsData(entry);
            tc.verifyEqual(sort(ids), reshape(sort(cellstr(gbd.lib.engines().id)), 1, []));
            tc.verifyEqual(h.ItemsData{1}, '');
            tc.verifyEqual(h.Value, '');
            X = gbd.lib.examples();
            names = @(lang) cellfun(@(id) char(X.value(X.example == id & X.param == "name_" + lang)), ids, ...
                'UniformOutput', false);
            tc.verifyEqual(h.Items([1, find(entry)]), [{gbd.ui.str('ui_choose', 'tr')}, names('tr')]);
            verifySays(tc, h.Items{strcmp(h.ItemsData, 'pt6a_1971')}, {'SAE 710433', 1971});
            setLanguage(app, 'en');                                 % relabelled
            tc.verifyEqual(h.Items([1, find(entry)]), [{gbd.ui.str('ui_choose', 'en')}, names('en')]);
            verifySays(tc, h.Items{strcmp(h.ItemsData, 'pt6a_1971')}, {'SAE 710433', 1971});
            setLanguage(app, 'tr');
            choose(tc, h, 'ct7_9');
            reg = gbd.params.Registry();
            gbd.lib.applyExample(reg, 'ct7_9');
            S = inputState(app);
            for id = reshape(fieldnames(S.values), 1, [])
                tc.verifyTrue(isequaln(S.values.(id{1}), reg.value(id{1})), id{1});
                tc.verifyEqual(S.sources.(id{1}), reg.source(id{1}), id{1});
            end
            tc.verifyEqual(app.Fields.engine_id.Value, 'ct7_9');
            tc.verifyEqual(app.PropellerDropDown.Value, 'dowty_r389');
            tc.verifyEqual(states(app.StepPanels, 'Enable'), {'on', 'on', 'on'});
            tc.verifyEmpty(getConflicts(app));
            tc.verifyTrue(isComputeEnabled(app));
            % the source in the tooltip names the example, or the library row it took, by
            % its name (as the report does, gbd.report.sourceText), in the language of the
            % interface: in English the English source of its row, so no tooltip of an
            % input shows a Turkish sentence; no tooltip names a parameter by its id
            E = gbd.lib.engines();
            P = gbd.lib.propellers();
            row = X(X.example == "ct7_9" & X.param == "axis_layout", :);
            name = @(lang) X.value(X.example == "ct7_9" & X.param == "name_" + lang);
            tip = @(id) strjoin(cellstr(app.Fields.(id).Tooltip), newline);
            tc.verifySubstring(tip('axis_layout'), sprintf('%s: örnek: %s (%s)', ...
                gbd.ui.str('ui_tip_source', 'tr'), name('tr'), row.source));
            tc.verifySubstring(tip('P_TO_kW'), sprintf('%s: kütüphane: %s (%s)', ...
                gbd.ui.str('ui_tip_source', 'tr'), E.name_tr(E.id == "ct7_9"), E.source(E.id == "ct7_9")));
            % the field by its label, symbol and unit, never by its id (Hamit's decision)
            verifySays(tc, tip('P_TO_kW'), {'kalkış', 'güç'});
            tc.verifyFalse(contains(tip('P_TO_kW'), 'P_TO_kW'));
            setLanguage(app, 'en');
            tc.verifySubstring(tip('axis_layout'), sprintf('%s: example: %s (%s)', ...
                gbd.ui.str('ui_tip_source', 'en'), name('en'), row.source_en));
            tc.verifySubstring(tip('P_TO_kW'), sprintf('%s: library: %s (%s)', ...
                gbd.ui.str('ui_tip_source', 'en'), E.name_en(E.id == "ct7_9"), E.source_en(E.id == "ct7_9")));
            tc.verifySubstring(tip('D_prop_m'), sprintf('%s: library: %s (%s)', ...
                gbd.ui.str('ui_tip_source', 'en'), P.name_en(P.id == "dowty_r389"), ...
                P.source_en(P.id == "dowty_r389")));
            verifySays(tc, tip('P_TO_kW'), {'take-off', 'power'});
            defs = gbd.params.definitions();
            for d = reshape(defs, 1, [])
                if ~strcmp(d.kind, 'derived')
                    tc.verifyEmpty(regexp(tip(d.id), '[ığşçöüİĞŞÇÖÜ]', 'match', 'once'), d.id);
                end
                if any(d.id == '_')        % an id that is no plain word (architecture is one)
                    tc.verifyFalse(contains(tip(d.id), d.id), [d.id ': no id in its tooltip']);
                end
            end
            setLanguage(app, 'tr');
            app.RunFcn = @(reg, varargin) gbd.run(reg, 'Catalog', stubCatalog(struct('code', 'S1')), varargin{:});
            compute(app);
            tc.assertTrue(app.Result.ok, app.StatusLabel.Text);
            tc.verifySubstring(app.ResultCard.HTMLSource, extractBefore(esc(gbd.ui.str('owndata_short', 'tr')), '%s'));
        end

        function testExampleThenResetAndHistory(tc)
            % with an example applied the reset and the history work as ever: a run keeps
            % the example's values and sources in the history; "Hepsini temizle" gives
            % the fresh window, every input back to its default and the example and
            % propeller lists back to their prompt; the history loads the example's
            % inputs again
            app = openApp(tc);
            applyExample(app, 't56_a1');
            tc.verifyEqual(app.ExampleDropDown.Value, 't56_a1');
            tc.verifyEqual(app.PropellerDropDown.Value, 't56a1_prop');
            example = inputState(app);
            app.RunFcn = @(reg, varargin) gbd.run(reg, 'Catalog', stubCatalog(struct('code', 'S1')), varargin{:});
            compute(app);
            tc.assertTrue(app.Result.ok, app.StatusLabel.Text);
            kept = app.History(1).inputs.sources;                   % the inputs, no derived value
            tc.verifyEqual(kept, rmfield(example.sources, setdiff(fieldnames(example.sources), fieldnames(kept))));
            defs = gbd.params.definitions();
            tc.verifyNumElements(fieldnames(kept), nnz(~strcmp({defs.kind}, 'derived')));
            app.ConfirmFcn = @(varargin) varargin{5}{1};
            press(app.ClearAllButton);
            verifySameInputs(tc, app, openApp(tc));
            tc.verifyEqual(app.ExampleDropDown.Value, '');
            tc.verifyEqual(app.PropellerDropDown.Value, '');
            loadHistoryInputs(app, 1);
            S = inputState(app);
            tc.verifyTrue(isequaln(S.values, example.values));
            tc.verifyEqual(S.sources, example.sources);
            tc.verifyEqual(app.ExampleDropDown.Value, '');          % the list names no example
            tc.verifyTrue(isComputeEnabled(app));
        end

        function testEngineOrPropellerAfterAnExampleClearsIt(tc)
            % an engine or a propeller chosen from its library after an example replaces
            % values of the example: the list of examples shows its prompt again, so it
            % never names an example the inputs no longer hold
            app = openApp(tc);
            applyExample(app, 'pt6a_1971');
            tc.assertEqual(app.ExampleDropDown.Value, 'pt6a_1971');
            choose(tc, app.Fields.engine_id, 'ct7_9');
            tc.verifyEqual(app.ExampleDropDown.Value, '');
            tc.verifyEqual(app.Fields.engine_id.Value, 'ct7_9');
            applyExample(app, 'pt6a_1971');
            tc.assertEqual(app.ExampleDropDown.Value, 'pt6a_1971');
            choose(tc, app.PropellerDropDown, 'study_pc12');
            tc.verifyEqual(app.ExampleDropDown.Value, '');
            tc.verifyEqual(app.PropellerDropDown.Value, 'study_pc12');
        end

        function testReplacingTheInputsAsksOnUnsavedWork(tc)
            % "Örnek yükle", an example chosen from its list and the history's
            % Load inputs and Show result replace every input: on unsaved work each asks
            % the question of New and Open first (Kaydet, Kaydetme, Vazgeç). Vazgeç
            % changes nothing, the list of examples showing again what it showed;
            % Kaydetme lets each go on. Without unsaved work nothing is asked.
            app = openApp(tc);
            app.RunFcn = @(reg, varargin) gbd.run(reg, 'Catalog', stubCatalog(struct('code', 'S1')), varargin{:});
            asked = containers.Map('KeyType', 'char', 'ValueType', 'any');
            asked('n') = 0;
            app.ChoiceFcn = @(text, options) noteChoice(asked, text, options, 3);    % Vazgeç
            choose(tc, app.ExampleDropDown, 't56_a1');              % a fresh window: no question
            tc.verifyEqual(asked('n'), 0);
            tc.verifyEqual(app.Fields.engine_id.Value, 't56_a1');
            compute(app);
            tc.assertTrue(app.Result.ok, app.StatusLabel.Text);
            run = app.History(1).inputs.values;
            tc.assertNotEqual(run.SH_min, 1.4);
            setValue(app, 'SH_min', 1.4);
            before = inputState(app);
            % Vazgeç: nothing changes
            choose(tc, app.LoadExampleDropDown, 'study_t700');
            tc.verifyEqual(asked('n'), 1);
            tc.verifyEqual(asked('text'), gbd.ui.str('project_question', 'tr'));
            tc.verifyEqual(asked('options'), {gbd.ui.str('project_choice_save', 'tr'), ...
                gbd.ui.str('project_choice_discard', 'tr'), gbd.ui.str('project_choice_cancel', 'tr')});
            tc.verifyEqual(inputState(app), before);
            choose(tc, app.ExampleDropDown, 'ct7_9');
            tc.verifyEqual(asked('n'), 2);
            tc.verifyEqual(inputState(app), before);
            tc.verifyEqual(app.ExampleDropDown.Value, 't56_a1');    % the list as it was
            selectRow(app.HistoryTable, 1);
            press(app.HistoryLoadButton);
            tc.verifyEqual(asked('n'), 3);
            tc.verifyEqual(inputState(app), before);
            selectRow(app.HistoryTable, 1);
            press(app.HistoryShowButton);
            tc.verifyEqual(asked('n'), 4);
            tc.verifyEqual(inputState(app), before);
            tc.verifyTrue(resultsStale(app));                       % the result not shown again
            % Kaydetme: each replaces the inputs
            app.ChoiceFcn = @(text, options) noteChoice(asked, text, options, 2);
            selectRow(app.HistoryTable, 1);
            press(app.HistoryLoadButton);
            tc.verifyEqual(asked('n'), 5);
            S = inputState(app);
            tc.verifyEqual(S.values.SH_min, run.SH_min);
            setValue(app, 'SH_min', 1.4);
            selectRow(app.HistoryTable, 1);
            press(app.HistoryShowButton);
            tc.verifyEqual(asked('n'), 6);
            S = inputState(app);
            tc.verifyEqual(S.values.SH_min, run.SH_min);
            tc.verifyFalse(resultsStale(app));
            % the run's inputs already held: Sonucu göster asks nothing, as nothing is lost
            app.ChoiceFcn = @(text, options) noteChoice(asked, text, options, 3);    % Vazgeç
            openTool(app, 'design.engine');
            selectRow(app.HistoryTable, 1);
            press(app.HistoryShowButton);
            tc.verifyEqual(asked('n'), 6);
            tc.verifyEqual(currentTool(app), 'design.result');
            app.ChoiceFcn = @(text, options) noteChoice(asked, text, options, 2);    % Kaydetme
            choose(tc, app.ExampleDropDown, 'ct7_9');
            tc.verifyEqual(asked('n'), 7);
            tc.verifyEqual(app.Fields.engine_id.Value, 'ct7_9');
            tc.verifyEqual(app.ExampleDropDown.Value, 'ct7_9');
            choose(tc, app.LoadExampleDropDown, 'study_t700');
            tc.verifyEqual(asked('n'), 8);
            tc.verifyEqual(app.Fields.engine_id.Value, 'study_t700');
            tc.verifyEqual(app.PropellerDropDown.Value, 'study_pc12');
        end

        function testResultsMarkedStaleAfterDriverChange(tc)      % stale until the next run
            app = openApp(tc);
            enterStudy(app);
            compute(app);
            tc.verifyFalse(resultsStale(app));
            mark = gbd.ui.str('ui_stale_mark', 'tr');
            ids = {'design.arch', 'design.result', 'design.view', 'design.trace', 'reports.report', 'reports.script'};
            titles = @() cellfun(@(id) toolTitle(app, id), ids, 'UniformOutput', false);
            tc.verifyFalse(any(contains(titles(), mark)));
            setValue(app, 'D_prop_m', 3.0);
            tc.verifyTrue(resultsStale(app));
            tc.verifyFalse(isComputeEnabled(app));                  % n_prop_rpm breaks the tip limit now
            for id = ids
                tc.verifySubstring(toolTitle(app, id{1}), mark);
            end
            fea = gbd.ui.str('tool_design_fea_title', 'tr');        % the FEA tool does not depend on a run
            tc.verifyEqual(toolTitle(app, 'design.fea'), fea);
            tc.verifySubstring(app.ResultCard.HTMLSource, gbd.ui.str('ui_badge_stale', 'tr'));
            tc.verifyEqual(states([app.ScriptButton, app.ReportButton, app.FiguresButton], 'Enable'), ...
                {'off', 'off', 'off'});                             % no outputs from stale results
            % back to the study value: still stale until the next run, which clears it
            setValue(app, 'D_prop_m', 2.67);
            tc.verifyTrue(resultsStale(app));
            tc.verifyTrue(isComputeEnabled(app));
            compute(app);
            tc.verifyFalse(resultsStale(app));
            tc.verifyFalse(any(contains(titles(), mark)));
            tc.verifyEqual(toolTitle(app, 'design.fea'), fea);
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
            tc.verifyEqual(app.StatusLabel.Text, gbd.ui.prose(expected.message, 'plain'));  % in the panel, no dialog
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
            tc.verifySubstring(readUtf8(report), gbd.ui.prose(expected.message, 'html'));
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
            tc.verifySubstring(card, ['<div class="note fail">' esc(res.message) newline newline]);     % then what to do
            tc.verifyNotEmpty(regexp(card, '\.note\{[^}]*white-space:\s*pre-line', 'once'), ...
                'the note of the card keeps the line breaks of the message');
        end

        % ---- the comparison of the architectures and the progress of a run
        function testComparisonTabAfterAnAutoRun(tc)
            % a tool after the engine compares the candidates of an automatic run over
            % stand-ins (S1 of 52 kg and S2 of 50 kg ranked, S3 screened out by its axis):
            % one row per candidate in catalog order, the ranked rows with their masses in
            % the format of the language, the screened one with its reason and no mass,
            % the selected design's row highlighted; a selected row shows its state in
            % full under the table; a language switch writes it again, the row kept
            app = openApp(tc);
            enterStudy(app);
            setValue(app, 'architecture', 'auto');
            C = stubCatalog(struct('code', {'S1', 'S2', 'S3'}, 'mass', {52, 50, 50}, ...
                'axis', {'offset', 'offset', 'coaxial'}));
            app.RunFcn = @(reg, varargin) gbd.run(reg, 'Catalog', C, varargin{:});
            compute(app);
            res = app.Result;
            tc.assertTrue(~isempty(res) && res.ok, app.StatusLabel.Text);
            tc.assertEqual(res.arch, 'S2');
            design = toolIds(app, 'design');                                 % after the engine
            tc.verifyGreaterThan(find(strcmp(design, 'design.arch')), find(strcmp(design, 'design.engine')));
            tc.verifyEqual(toolTitle(app, 'design.arch'), gbd.ui.str('tool_design_arch_title', 'tr'));
            t = architectureTable(app);
            tc.verifyEqual(height(t), numel(res.candidates));
            tc.verifyEqual(t.code', ["S1" "S2" "S3"]);
            T = gbd.ui.str('tr');
            ranked = t.status == string(T.arch_status_ranked);
            tc.verifyEqual(ranked', [true true false]);
            tc.verifyTrue(all(matches(t.mass(ranked), regexpPattern('\d+,\d\d'))), strjoin(t.mass, ' | '));
            tc.verifyEqual(t.mass', ["52,00" "50,00" ""]);
            tc.verifyEqual(t.reason(3), string(res.candidates(3).reason_tr));
            tc.verifyNotEmpty(char(t.reason(3)));
            tc.verifyEqual(highlightedRows(app), 2);
            tc.verifyEqual(app.ArchitectureTable.ColumnName', cellfun(@(id) gbd.ui.str(id, 'tr'), ...
                {'ui_arch_col_code', 'ui_arch_col_name', 'ui_arch_col_axis', 'ui_arch_col_rotation', ...
                'ui_arch_col_status', 'ui_arch_col_rank', 'ui_arch_col_mass', 'ui_arch_col_dm', ...
                'ui_arch_col_eta', 'ui_arch_col_label', 'ui_arch_col_reason'}, 'UniformOutput', false));
            % the whole reason of a row under the table, as the summary writes the state
            tc.verifyEqual(app.ArchitectureDetail.Text, T.ui_arch_pick);
            selectRow(app.ArchitectureTable, 3);
            tc.verifyEqual(app.ArchitectureDetail.Text, ...
                ['S3: ' gbd.report.candidateText(res.candidates(3), 'tr')]);
            verifyNoRawIdShown(tc, [t.reason; string(app.ArchitectureDetail.Text)]);
            setLanguage(app, 'en');
            t = architectureTable(app);
            tc.verifyEqual(toolTitle(app, 'design.arch'), gbd.ui.str('tool_design_arch_title', 'en'));
            tc.verifyEqual(t.mass', ["52.00" "50.00" ""]);
            tc.verifyEqual(t.status(3), string(gbd.ui.str('arch_status_screened', 'en')));
            tc.verifyEqual(t.reason(3), string(res.candidates(3).reason_en));
            tc.verifyEqual(highlightedRows(app), 2);
            tc.verifyEqual(app.ArchitectureTable.Selection, 3);             % the row stays selected
            tc.verifyEqual(app.ArchitectureDetail.Text, ...
                ['S3: ' gbd.report.candidateText(res.candidates(3), 'en')]);
            selectRow(app.ArchitectureTable, 3);
            verifyNoRawIdShown(tc, [t.reason; string(app.ArchitectureDetail.Text)]);
        end

        function testForcedRunShowsItsArchitectureOnly(tc)
            % the study forces M1: the table holds its row only, in the words of the
            % dictionary (no raw id), highlighted, with the mass of the card and Δm 0
            app = openApp(tc);
            enterStudy(app);
            compute(app);
            res = app.Result;
            tc.assertTrue(res.ok, app.StatusLabel.Text);
            T = gbd.ui.str('tr');
            t = architectureTable(app);
            tc.verifyEqual(t.code, "M1");
            d = gbd.arch.m1.describe(res.R.best, 'tr');
            tc.verifyEqual([t.name, t.axis, t.rotation, t.status, t.rank, t.mass, t.dm, t.label, t.reason], ...
                string({d.short, T.arch_axis_offset, T.arch_rotation_opposite, T.arch_status_ranked, '1', ...
                studyPins('tr').settled, '0,00', gbd.arch.labelWord('M1', 'tr'), ''}));
            tc.verifyEqual(highlightedRows(app), 1);
            tc.verifyEmpty(regexp(strjoin(t{1, :}, ' '), '[a-z]+_[a-z]', 'once'));
        end

        function testArchitectureChangeMarksResultsStale(tc)
            % a change of the architecture input after a run marks the results stale, the
            % tool of the comparison too; the table keeps the rows of that run
            app = openApp(tc);
            enterStudy(app);
            setValue(app, 'architecture', 'auto');
            app.RunFcn = @(reg, varargin) gbd.run(reg, 'Catalog', stubCatalog(struct('code', 'S1')), varargin{:});
            compute(app);
            tc.assertFalse(resultsStale(app));
            tc.verifyEqual(toolTitle(app, 'design.arch'), gbd.ui.str('tool_design_arch_title', 'tr'));
            setValue(app, 'architecture', 'M1');
            tc.verifyTrue(resultsStale(app));
            tc.verifyEqual(toolTitle(app, 'design.arch'), ...
                [gbd.ui.str('tool_design_arch_title', 'tr') ' ' gbd.ui.str('ui_stale_mark', 'tr')]);
            tc.verifyEqual(architectureTable(app).code, "S1");
            setLanguage(app, 'en');
            tc.verifyEqual(toolTitle(app, 'design.arch'), ...
                [gbd.ui.str('tool_design_arch_title', 'en') ' ' gbd.ui.str('ui_stale_mark', 'en')]);
        end

        function testProgressNamesTheArchitectures(tc)
            % an automatic run over stand-ins, B screened out by its ratio window: the
            % progress function the window gives the run notes the codes searched, in
            % order, for each run anew; a run function that takes the registry alone is
            % called without it
            app = openApp(tc);
            enterStudy(app);
            setValue(app, 'architecture', 'auto');
            C = stubCatalog(struct('code', {'A', 'B', 'C'}, 'window', {[2 100], [2 8], [2 100]}));
            app.RunFcn = @(reg, varargin) gbd.run(reg, 'Catalog', C, varargin{:});
            compute(app);
            tc.assertTrue(app.Result.ok, app.StatusLabel.Text);
            tc.verifyEqual(app.ProgressLog, {'A', 'C'});
            compute(app);
            tc.verifyEqual(app.ProgressLog, {'A', 'C'});
            app.RunFcn = @(reg) gbd.run(reg, 'Catalog', C);
            compute(app);
            tc.verifyTrue(app.Result.ok);
            tc.verifyEmpty(app.ProgressLog);
            tc.verifyEqual(app.RunCount, 3);
        end

        function testTooltipsOfArchitectureInputs(tc)
            % an input that an architecture of the catalog reads names in its tooltip the
            % architectures that read it, from the catalog's reads: stage1_tooth M1 only,
            % planet_counts each architecture with planets; an input none of them reads
            % names none
            app = openApp(tc);
            enterStudy(app);
            C = gbd.arch.catalog();
            readers = @(id) {C(cellfun(@(r) any(strcmp(r, id)), {C.reads})).code};
            ids = unique([C.reads], 'stable');
            tc.verifyEmpty(setdiff({'stage1_tooth', 'planet_counts', 'offset_min_mm'}, ids));
            tc.verifyEqual(readers('stage1_tooth'), {'M1'});
            tc.verifyEmpty(setdiff({'M1', 'M2', 'M4'}, readers('planet_counts')));
            for lang = {'tr', 'en'}
                L = lang{1};
                setLanguage(app, L);
                for id = ids
                    codes = readers(id{1});
                    if isscalar(codes)
                        line = sprintf(gbd.ui.str('ui_tip_read_one', L), codes{1});
                    else
                        line = sprintf(gbd.ui.str('ui_tip_read_many', L), strjoin(codes, ', '));
                    end
                    tc.verifyTrue(any(strcmp(cellstr(app.Fields.(id{1}).Tooltip), line)), [L ' ' id{1}]);
                end
                head = extractBefore(gbd.ui.str('ui_tip_read_many', L), '%s');
                for id = {'P_TO_kW', 'axis_layout', 'architecture'}
                    tc.verifyFalse(contains(strjoin(cellstr(app.Fields.(id{1}).Tooltip), ' '), head), [L ' ' id{1}]);
                end
            end
            tc.verifySubstring(strjoin(cellstr(app.Fields.stage1_tooth.Tooltip), ' '), 'Only arrangement M1 uses this input.');
            setLanguage(app, 'tr');
            tc.verifySubstring(strjoin(cellstr(app.Fields.stage1_tooth.Tooltip), ' '), 'yalnız M1 düzeni kullanır');
        end

        function testNoCandidateLeftShownInTheWindow(tc)
            % an automatic run in which no candidate is left (stand-ins: A screened out by
            % its axis, B without a tooth set): the status line and the card carry a line
            % for each, the table their two rows with their reasons and no mass, and no
            % row is highlighted
            app = openApp(tc);
            enterStudy(app);
            setValue(app, 'architecture', 'auto');
            app.RunFcn = @(reg, varargin) gbd.run(reg, 'Catalog', stubCatalog(struct('code', {'A', 'B'}, ...
                'axis', {'coaxial', 'offset'}, 'fail', {'', 'noset'})), varargin{:});
            compute(app);
            res = app.Result;
            tc.assertFalse(isempty(res) || res.ok);
            for s = {app.StatusLabel.Text, visibleText(app.ResultCard.HTMLSource)}
                tc.verifySubstring(s{1}, ['- A: ' res.candidates(1).reason_tr]);
                tc.verifySubstring(s{1}, '- B: takım yok');
            end
            t = architectureTable(app);
            tc.verifyEqual(t.code', ["A" "B"]);
            tc.verifyEqual(t.reason', string({res.candidates.reason_tr}));
            tc.verifyTrue(all(strlength(t.reason) > 0));
            tc.verifyEqual(t.mass', ["" ""]);
            tc.verifyEqual(t.status', string({gbd.ui.str('arch_status_screened', 'tr'), ...
                gbd.ui.str('arch_status_failed', 'tr')}));
            tc.verifyEmpty(highlightedRows(app));
        end

        function testHistoryRunShowsItsOwnArchitectures(tc)
            % a run shown again from the history shows its own candidates, not those of
            % the last run
            app = openApp(tc);
            enterStudy(app);
            setValue(app, 'architecture', 'auto');
            app.RunFcn = @(reg, varargin) gbd.run(reg, 'Catalog', ...
                stubCatalog(struct('code', {'S1', 'S2'}, 'mass', {52, 50})), varargin{:});
            compute(app);
            app.RunFcn = @(reg, varargin) gbd.run(reg, 'Catalog', stubCatalog(struct('code', 'X1')), varargin{:});
            compute(app);
            tc.verifyEqual(architectureTable(app).code, "X1");
            showHistoryResult(app, 2);
            tc.verifyEqual(app.RunCount, 2);
            t = architectureTable(app);
            tc.verifyEqual(t.code', ["S1" "S2"]);
            tc.verifyEqual(t.mass', ["52,00" "50,00"]);
            tc.verifyEqual(highlightedRows(app), 2);
        end

        function testRunStoppedByItsProgressShownInEveryView(tc)
            % a progress function that raises stops the run with an unexpected error: the
            % candidates that did not run are marked so, and every view shows the result
            % (status line, card, table, the report written in both languages, history)
            app = openApp(tc);
            enterStudy(app);
            setValue(app, 'architecture', 'auto');
            C = stubCatalog(struct('code', {'A', 'B'}, 'axis', {'offset', 'coaxial'}));
            app.RunFcn = @(reg, name, f) gbd.run(reg, 'Catalog', C, name, @(code, k, K) progressThenFail(f, code, k, K));
            compute(app);
            res = app.Result;
            tc.assertFalse(isempty(res) || res.ok);
            tc.verifyEqual(app.ProgressLog, {'A'});                 % the window's progress ran first
            tc.verifyEqual(app.StatusLabel.Text, res.message);
            tc.verifyTrue(startsWith(res.message, 'Beklenmeyen hata: '), res.message);
            tc.verifySubstring(res.message, 'stopped by the progress');
            tc.verifyTrue(isRed(app.StatusLabel.FontColor));
            tc.verifySubstring(app.ResultCard.HTMLSource, gbd.ui.str('ui_badge_failed', 'tr'));
            tc.verifySubstring(app.ResultCard.HTMLSource, esc(res.message));
            for lang = {'tr', 'en'}
                L = lang{1};
                setLanguage(app, L);
                t = architectureTable(app);
                tc.verifyEqual(t.code', ["A" "B"], L);
                tc.verifyEqual(t.status', string({gbd.ui.str('arch_status_not_run', L), ...
                    gbd.ui.str('arch_status_screened', L)}), L);
                tc.verifyEqual(t.reason', string({res.candidates.(['reason_' L])}), L);
                tc.verifyTrue(all(strlength(t.reason) > 0), L);
                tc.verifyEqual(t.mass', ["" ""], L);
                tc.verifyEmpty(highlightedRows(app), L);
                html = readUtf8(exportReport(app, newFolder(tc)));
                tc.verifySubstring(html, esc(gbd.ui.str('arch_status_not_run', L)), L);
            end
            tc.verifyEqual(historyTable(app).state(1), string(strtrim(extractBefore([res.message_en newline], newline))));
        end

        function testCardHeightFollowsItsContent(tc)
            % the card of a run is as tall as its content: the longest stop message the
            % stand-ins give (five of them, each screened out by its axis, its rotation and
            % its ratio window) in a narrow window gets the lines it needs; a short one,
            % and a design of few lines, leave no blank space
            app = openApp(tc);
            app.UIFigure.Position(3:4) = [1100 760];
            enterStudy(app);
            setValue(app, 'architecture', 'auto');
            setValue(app, 'prop_rotation', 'opposite');
            app.RunFcn = @(reg) gbd.run(reg, 'Catalog', stubCatalog(struct('code', {'A', 'B', 'C', 'D', 'E'}, ...
                'axis', 'coaxial', 'rotation', 'same', 'window', [2 8])));
            compute(app);
            res = app.Result;
            tc.assertFalse(isempty(res) || res.ok);
            lines = splitlines(res.message);
            tc.assertNumElements(lines, 6);
            for w = {'aynı eksendedir', 'aynı yönde döndürür', 'oranları verebilir'}            % every rule fails
                tc.verifyTrue(all(contains(lines(2:end), w{1})), w{1});
            end
            long = cardRowHeight(app);
            % at least the lines of the message at 5.5 pixels a character over the card's
            % text width (12 px text at a line height of 1.45), and the card's heading
            text = max(app.ResultCard.Position(3) - 2 * (3 + 18) - 20, 180);
            tc.verifyGreaterThanOrEqual(long, 17.4 * sum(ceil(5.5 * strlength(lines) / text)) + 22);
            % a short stop message and what to do next: no taller than its lines at 6.3 pixels a
            % character need, with the card's paddings
            app.RunFcn = @(reg) gbd.run(reg, 'Catalog', stubCatalog(struct('code', 'B', 'fail', 'noset')));
            compute(app);
            tc.assertFalse(app.Result.ok);
            short = cardRowHeight(app);
            note = [app.Result.message newline newline ...
                sprintf(gbd.ui.str('ui_card_next', 'tr'), gbd.report.noDesign(app.Result, 'tr').next)];
            lines = max(1, ceil(6.3 * strlength(splitlines(note)) / text));
            tc.verifyLessThan(short, 17.4 * sum(lines) + 110);
            tc.verifyLessThan(short, long);
            % the card of a design of four lines is lower than that of the study's seven,
            % both with the notice of a case that leaves the study (another propeller)
            setValue(app, 'prop_blades', 4);
            app.RunFcn = @(reg) gbd.run(reg, 'Catalog', stubCatalog(struct('code', 'S1')));
            compute(app);
            tc.assertTrue(app.Result.ok);
            [~, rows] = gbd.report.summaryText(app.Result, 'tr');
            tc.assertEqual(find(cellfun(@isempty, rows(:, 2)), 1), 5);     % four lines before the heading
            notice = gbd.lib.dataNotice(app.Result, 'tr');
            few = cardRowHeight(app);
            setValue(app, 'architecture', 'M1');
            setValue(app, 'prop_rotation', 'any');
            app.RunFcn = @cachedRun;
            compute(app);
            tc.assertTrue(app.Result.ok, app.StatusLabel.Text);
            tc.assertEqual(gbd.lib.dataNotice(app.Result, 'tr'), notice);
            tc.verifyLessThan(few, cardRowHeight(app));
        end

        function testLanguageSwitch(tc)
            app = openApp(tc);
            tc.verifySubstring(app.StepPanels(1).Title, 'Adım 1');     % opens in Turkish
            tc.verifyEqual(app.Fields.SF_min.Value, '1,5');             % default 1.5
            verifySays(tc, app.Header.HTMLSource, {'adım', 'formül', 'birim'});   % the tagline
            tc.verifySubstring(app.Header.HTMLSource, 'Düzen: otomatik');   % the architecture input
            setLanguage(app, 'en');
            tc.verifySubstring(app.StepPanels(1).Title, 'Step 1');
            tc.verifyFalse(contains(app.StepPanels(1).Title, 'Adım'));
            tc.verifyEqual(app.ComputeButton.Text, gbd.ui.str('ui_compute', 'en'));
            tc.verifyEqual(app.Fields.SF_min.Value, '1.5');
            tc.verifyEqual(app.UIFigure.Name, gbd.ui.str('ui_title', 'en'));
            verifySays(tc, app.Header.HTMLSource, {'step', 'formula', 'unit'});
            tc.verifySubstring(app.Header.HTMLSource, 'Arrangement: automatic');
            verifyArchitectureItems(tc, app, 'en');
            tc.verifyEqual(app.Fields.architecture.Items(3:4), {'M0 · offset helical stage', ...
                'M1 · offset first stage + planetary'});
            tc.verifyEqual(app.Fields.stage1_tooth.Items, {'— choose —', 'Helical (β = 15°)', 'Spur (β = 0°)'});
            setLanguage(app, 'tr');
            tc.verifySubstring(app.StepPanels(1).Title, 'Adım 1');
            verifyArchitectureItems(tc, app, 'tr');
            tc.verifyEqual(app.Fields.architecture.Items(3:4), {'M0 · kaçık helisel kademe', ...
                'M1 · kaçık birinci kademe + planet'});
            % the tooth of the first stage of M1, helical by default
            tc.verifyEqual(app.Fields.stage1_tooth.Items, {'— seç —', 'Helisel (β = 15°)', 'Düz (β = 0°)'});
            tc.verifyEqual(app.Fields.stage1_tooth.Value, 'helical');
            tc.verifyEqual(app.Fields.prop_rotation.Items, {'— seç —', 'Motor miliyle aynı', 'Motor milinin tersi', 'Fark etmez'});
            tc.verifyEqual(app.Fields.axis_layout.Items{end}, 'Fark etmez');
            tc.verifyError(@() setLanguage(app, 'de'), 'gbd:ui:lang');
        end

        % ---- steps and fields
        function testStepsOpenInOrder(tc)
            app = openApp(tc);
            tc.verifyEqual(states(app.StepPanels, 'Enable'), {'on', 'off', 'off'});
            tc.verifyError(@() setValue(app, 'n_prop_rpm', 1700), 'gbd:app:locked');
            tc.verifyError(@() setValues(app, struct('n_prop_rpm', 1700)), 'gbd:app:locked');
            applyLibrary(app, 'study_t700', 'study_pc12');
            tc.verifyEqual(app.Fields.engine_id.Value, 'study_t700');   % applyLibrary writes engine_id too
            S = studyRegistry().toStruct();
            for id = {'M_tip_max', 'V_cruise_kmh', 'h_cruise_m', 'MTOW_kg', ...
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
            tc.verifySubstring(tip, 'ωout');                        % the formula, its symbols plain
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
            % the losses are computed at the maximum continuous power
            tc.verifySubstring(strjoin(cellstr(app.Fields.P_MC_kW.Tooltip), ' '), gbd.ui.str('help_P_MC_kW', 'tr'));
            for id = {'P_TO_kW', 'P_MC_kW', 'axis_layout', 'prop_rotation', 'architecture'}
                tc.verifyFalse(contains(strjoin(cellstr(app.Fields.(id{1}).Tooltip), ' '), unused), id{1});
            end
            setLanguage(app, 'en');
            tc.verifySubstring(strjoin(cellstr(app.Fields.prop_config.Tooltip), ' '), gbd.ui.str('ui_tip_unused', 'en'));
            % the take-off mass sets the category of the aircraft, unless that is chosen
            tc.verifyFalse(contains(strjoin(cellstr(app.Fields.MTOW_kg.Tooltip), ' '), gbd.ui.str('ui_tip_unused', 'en')));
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
            for id = {'M_tip_max', 'V_cruise_kmh', 'h_cruise_m', 'MTOW_kg', ...
                    'axis_layout', 'prop_config', 'n_prop_rpm', 'gear_steel', 'mat_gear', 'mat_ring', 'mat_pin', ...
                    'mat_shaft', 'mat_carrier', 'mat_housing', 'mat_race', 'mat_flown', 'face_width_ratio'}
                setValue(app, id{1}, S.(id{1}));
            end
            compute(app);
            tc.assertTrue(app.Result.ok, app.StatusLabel.Text);
            tc.verifyEqual(app.Result.params.T_design_Nm, 388.483, 'AbsTol', 1e-3);
            tc.verifyEqual(gbd.arch.massOf(app.Result.R.best), studyPins().settled, 'AbsTol', 1e-6);
            tc.verifySubstring(app.ResultCard.HTMLSource, [studyPins('tr').settled ' kg']);
        end

        function testCustomEngineTakesNothingOfTheStudy(tc)
            % a custom engine chosen after the T700 study leaves none of the study's data
            % behind: Compute closes and the step names what is missing; with the user's own
            % data and the two choices made in sight it opens again. The study does not get
            % the notice of the views; an MTOW above the 8,618 kg of CS 23 adds that the
            % gyroscopic manoeuvre is a rule of that code
            app = openApp(tc);
            enterStudy(app);
            compute(app);
            note = @(lang) extractBefore(esc(gbd.ui.str('owndata_short', lang)), '%s');
            tc.verifyFalse(contains(app.ResultCard.HTMLSource, note('tr')));
            applyLibrary(app, 'custom');
            tc.verifyFalse(isComputeEnabled(app));
            for id = {'P_TO_kW', 'K_transient', 'n_over_pct', 'mission_t', 'M_1P_Nm', ...
                    'overhang_mm', 'L10_req_h', 'thrust_N', 'D_prop_m', 'prop_mass_kg'}
                tc.verifyEqual(app.Fields.(id{1}).Value, '', id{1});
            end
            own = {'P_TO_kW', 1000; 'P_MC_kW', 1000; 'n_out_rpm', 21000; 'D_prop_m', 2.67; 'MTOW_kg', 20000; ...
                'prop_mass_kg', 76.4; 'prop_blades', 5};
            for k = 1:size(own, 1)
                setValue(app, own{k, :});
            end
            setValue(app, 'L10_req_h', 8000);
            tc.verifySubstring(app.StepStatus(2).Text, gbd.ui.symbolHtml('mission_mode', 'tr'));
            tc.verifySubstring(app.MessageLabels(2).Text, gbd.ui.str('engdata_note_step', 'tr'));
            setValue(app, 'mission_mode', 'continuous');
            setValue(app, 'onep_mode', 'left_out');
            tc.verifyEqual(app.MessageLabels(2).Text, '');
            tc.assertTrue(isComputeEnabled(app));
            compute(app);
            res = app.Result;
            tc.assertTrue(res.ok, app.StatusLabel.Text);
            tc.verifyEqual([res.R.in.M_1P, res.R.in.K_over], [0 1.25]);
            for lang = {'tr', 'en'}
                L = lang{1};
                setLanguage(app, L);
                notice = esc(gbd.lib.dataNotice(res, L));
                mtow = esc(sprintf(gbd.ui.str('note_study_mtow', L), gbd.ui.fmt(20000, L)));
                tc.verifySubstring(notice, note(L), L);
                tc.verifySubstring(notice, mtow, L);
                % the card without the CS 23 sentence, which its warning row shows
                card = esc(gbd.lib.dataNotice(res, L, false));
                tc.verifySubstring(app.ResultCard.HTMLSource, ['<div class="notice">' card '</div>'], L);
                tc.verifyFalse(contains(app.ResultCard.HTMLSource, mtow), L);
                html = readUtf8(exportReport(app, newFolder(tc)));
                tc.verifySubstring(extractBefore(html, '<section class="card">'), notice, L);   % above the summary
            end
        end

        function testCardShowsALongNoticeWhole(tc)
            % a long notice (where the values come from; the sentence on CS 23 is the
            % warning table's) in a narrow window: the card's row grows by the notice's
            % estimated height and the card's page scrolls, so no text is cut off where
            % the estimate is short
            app = openApp(tc);
            app.UIFigure.Position(3:4) = [900 700];
            enterStudy(app);
            setValue(app, 'prop_blades', 4);
            setValue(app, 'MTOW_kg', 20000);
            compute(app);
            tc.assertTrue(app.Result.ok, app.StatusLabel.Text);
            card = app.ResultCard.HTMLSource;
            tc.verifySubstring(card, esc(gbd.lib.dataNotice(app.Result, 'tr', false)));
            tc.verifyFalse(contains(card, esc(sprintf(gbd.ui.str('note_study_mtow', 'tr'), gbd.ui.fmt(20000, 'tr')))));
            tc.verifyMatches(card, 'body\{[^}]*overflow-y:auto');
            tc.verifyMatches(card, 'html,body\{height:100%');
            tc.verifyGreaterThan(cardRowHeight(app), 346 + 100);   % the card of a run, 346 px
        end

        function testStubResultShownGenerically(tc)
            % the result of a stand-in architecture (an automatic run over a stand-in
            % catalog) shows in every view through the describe and draw of its catalog
            % entry: the card with its lines and the notice on the study's values,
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
                tc.verifySubstring(card, esc(T.owndata_study_moved), L);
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

        function testSetupWhenTheSizingIsNotOnThePath(tc)
            % opened from the repository folder without gbd_setup, the window adds the
            % folders itself, so Compute finds the sizing functions
            sizing = fileparts(which('rgb_layout'));
            tc.assertNotEmpty(sizing);
            tc.addTeardown(@() addpath(sizing));
            rmpath(sizing);
            tc.assertEqual(exist('rgb_layout', 'file'), 0);
            [printed, app] = evalc('GearboxDesigner(''Visible'', ''off'');');
            tc.addTeardown(@delete, app);
            tc.verifyEqual(exist('rgb_layout', 'file'), 2);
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
            verifySays(tc, visibleText(app.ConflictViews(2).HTMLSource), {0.65, 'dururken', 'sınır'});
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
            E = gbd.lib.engines();
            tc.verifySubstring(strjoin(cellstr(app.Fields.P_TO_kW.Tooltip), ' '), ...
                "kütüphane: " + E.name_tr(E.id == "study_t700"));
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
            tc.verifyEqual(app.MessageLabels(2).Text, oneNumberNote('n_prop_rpm', 'tr'));
            tc.verifySubstring(app.MessageLabels(2).Text, 'Pervane devri (');   % its label, no id
            tc.verifyEmpty(rawIds(app.MessageLabels(2).Text, 'tr'));
            tc.verifyFalse(contains(app.MessageLabels(2).Text, '_'));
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
            tc.verifySubstring(note, '“1.375” yazdın, uygulama bunu 1375 olarak okudu.');
            typeInto(tc, app, 'n_out_rpm', '22.000');
            tc.verifyEqual(app.Fields.n_out_rpm.Value, '22.000');
            tc.verifyFalse(contains(app.MessageLabels(1).Text, '“22.000”'));
            tc.verifyFalse(contains(app.MessageLabels(1).Text, 'olarak okudu'));
            setLanguage(app, 'en');
            typeInto(tc, app, 'K_transient', '1,375');
            note = sprintf(gbd.ui.str('ui_group_read', 'en'), '1,375', '1375', ' (1.375)');
            tc.verifySubstring(app.MessageLabels(1).Text, note);
            tc.verifySubstring(note, 'You typed “1,375”, and the app read it as 1375.');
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
            tc.verifySubstring(html, '<html lang="tr">');           % its capitals are Turkish: GİRDİLER
            tc.verifySubstring(html, gbd.ui.prose(E(1).title_tr, 'html'));
            tc.verifySubstring(html, gbd.ui.prose(gbd.report.citationWords(gbd.report.sourceText(E(1).note_tr, 'tr', {E.id}), 'tr'), 'html'));
            tc.verifySubstring(html, 'src="data:image/png;base64,');  % its formula (texImage)
            % an optional parameter not given reads as a dash, not NaN
            tc.verifySubstring(html, '<td>T<sub>lim</sub></td><td class="num">—</td>');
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
            tc.verifySubstring(html, gbd.ui.prose(E(6).title_tr, 'html'));
            tc.verifySubstring(html, '<td>S<sub>H</sub></td>');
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
            tc.verifySubstring(html, '<html lang="en">');
            tc.verifySubstring(html, gbd.ui.prose(E(6).title_en, 'html'));
            tc.verifySubstring(html, gbd.ui.prose(gbd.report.citationWords(gbd.report.sourceText(E(6).note_en, 'en', {E.id}), 'en'), 'html'));
            tc.verifySubstring(html, 'input: ');                    % translated source prefixes
            tc.verifyFalse(contains(html, {'parametre: ', 'girdi: '}));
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
            setValue(app, 'SH_min', 1.3);
            tc.verifyError(@() exportScript(app, folder), 'gbd:app:outputs');
            % a new run clears the status line, which named the files of the last one
            tc.assertNotEmpty(app.OutputStatus.Text);
            compute(app);
            tc.verifyEmpty(app.OutputStatus.Text);
        end

        function testFiguresOfARunStoppedByTheAxisOffset(tc)
            % the run stopped by the minimum axis offset has no design, yet gbd.report.figures
            % draws its mass breakdown and the safety factors of its lightest design
            app = openApp(tc);
            enterStudy(app);
            setValue(app, 'offset_min_mm', 2000);                   % no design reaches it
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
            app.RunFcn = @cachedRun;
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
            app.RunFcn = @(reg) undrawableEntry(cachedRun(reg), 2);   % entry 1 still draws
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
            setValue(app, 'SH_min', 1.3);                           % the app goes on
            tc.verifyFalse(isRed(app.StatusLabel.FontColor));
        end

        function testFailureAfterTheResultIsShownDropsIt(tc)
            % the views take the result, then the refresh after the run fails (the list of
            % the figures cannot read a broken trace entry): the result is dropped, every
            % view shows none, the error is the red status line, nothing escapes compute
            app = openApp(tc);
            enterStudy(app);
            app.RunFcn = @(reg) brokenForTheFigures(cachedRun(reg));
            compute(app);
            tc.verifyEmpty(app.Result);
            verifyErrorStatus(tc, app);
            verifyNoResultShown(tc, app);
            tc.verifyTrue(isComputeEnabled(app));
            goOn(app);
            app.RunFcn = @cachedRun;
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
            openTool(app, 'design.trace');                          % its formula is drawn at once
            enterStudy(app);
            app.RunFcn = @(reg) undrawable(cachedRun(reg));
            compute(app);
            tc.verifyEqual(app.RunCount, 1);
            tc.verifyEmpty(app.Result);
            verifyErrorStatus(tc, app);
            verifyNoResultShown(tc, app);
            goOn(app);                                              % no view raises
            verifyNoResultShown(tc, app);
            app.RunFcn = @cachedRun;                                % a good run shows in full
            compute(app);
            res = app.Result;
            tc.assertTrue(res.ok);
            v = viewsOf(app);
            mass = gbd.ui.fmt(gbd.arch.massOf(res.R.best), 'tr', 'Decimals', 2);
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
            openTool(app, 'design.trace');                          % its formula is drawn at once
            enterStudy(app);
            compute(app);
            before = app.Result;
            tc.assertTrue(before.ok);
            shown = viewsOf(app);
            setValue(app, 'planet_counts', [3 4]);                  % another design: N = 4
            app.RunFcn = @(reg) undrawable(cachedRun(reg));
            compute(app);
            tc.verifyEqual(app.RunCount, 2);
            tc.verifyEqual(app.Result, before);
            verifyErrorStatus(tc, app);
            kept = viewsOf(app);
            tc.verifyEqual(kept.table, shown.table);
            tc.verifyEqual(kept.arch, shown.arch);
            tc.verifyEqual(kept.planets, before.R.best.t.N);
            tc.verifyEqual(kept.legend, shown.legend);
            tc.verifyEqual(kept.caption, [gbd.ui.str('ui_stale_mark', 'tr') ' ' shown.caption]);
            tc.verifyEqual(kept.nodes, shown.nodes);
            tc.verifyEqual(kept.detail, shown.detail);
            tc.verifySubstring(kept.card, gbd.ui.fmt(gbd.arch.massOf(before.R.best), 'tr', 'Decimals', 2));
            tc.verifySubstring(kept.card, gbd.ui.str('ui_badge_stale', 'tr'));
            goOn(app);                                              % no view raises
            tc.verifyEqual(viewsOf(app).planets, before.R.best.t.N);
            app.RunFcn = @cachedRun;                                % a good run shows in full
            compute(app);
            res = app.Result;
            tc.assertTrue(res.ok);
            tc.verifyEqual(res.R.best.t.N, 4);
            v = viewsOf(app);
            mass = gbd.ui.fmt(gbd.arch.massOf(res.R.best), 'tr', 'Decimals', 2);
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
            tc.verifyEqual(app.MessageLabels(2).Text, oneNumberNote('n_prop_rpm', 'tr'));
            tc.verifyEqual(app.OutputStatus.Text, sprintf(gbd.ui.str('ui_out_written', 'tr'), 'gearbox_design.m'));
            setLanguage(app, 'en');
            tc.verifyEqual(app.MessageLabels(2).Text, oneNumberNote('n_prop_rpm', 'en'));
            tc.verifySubstring(app.MessageLabels(2).Text, 'Propeller speed (');
            tc.verifyEmpty(rawIds(app.MessageLabels(2).Text, 'en'));
            tc.verifyFalse(contains(app.MessageLabels(2).Text, '_'));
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
            % the buttons of the Report page: "Seç…" asks for the folder (FolderFcn stands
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
            setValue(app, 'SH_min', 1.3);
            tc.verifyEqual(char(app.FiguresButton.Enable), 'off');
            press(app.FiguresButton);
            tc.verifyEqual(app.OutputStatus.Text, gbd.ui.str('ui_out_need_fresh', 'en'));
            tc.verifyTrue(isRed(app.OutputStatus.FontColor));
            setLanguage(app, 'tr');
            tc.verifyEqual(app.OutputStatus.Text, gbd.ui.str('ui_out_need_fresh', 'tr'));
        end

        function testReportPdfThroughTheEdgeHook(tc)
            % the PDF of the Report page: the report written (exportReport), then printed
            % by the PDF hook (Microsoft Edge; a stand-in here) from report/index.html to
            % report/report.pdf, the status line of the outputs naming both; stale
            % results are refused as for the report
            app = openApp(tc);
            enterStudy(app);
            compute(app);
            folder = newFolder(tc);
            seen = containers.Map();
            app.PdfFcn = @(html, pdf) stubPdf(seen, html, pdf);
            file = exportPdf(app, folder);
            report = fullfile(folder, 'report');
            tc.verifyEqual(file, fullfile(report, 'report.pdf'));
            tc.verifyEqual(seen('html'), fullfile(report, 'index.html'));
            tc.verifyTrue(isfile(file));
            tc.verifyTrue(isfile(fullfile(report, 'index.html')));
            tc.verifyEqual(app.OutputStatus.Text, sprintf(gbd.ui.str('ui_out_written', 'tr'), ...
                strjoin({fullfile('report', 'index.html'), fullfile('report', 'report.pdf')}, ', ')));
            tc.verifyFalse(isRed(app.OutputStatus.FontColor));
            % the button of the page does the same, in the folder chosen
            delete(file);
            P = toolPage(app, 'reports.report');
            tc.verifyEqual(char(P.Buttons.pdf.Tooltip), gbd.ui.str('export_tip_pdf_report', 'tr'));
            setLanguage(app, 'en');
            tc.verifyEqual(char(P.Buttons.pdf.Tooltip), gbd.ui.str('export_tip_pdf_report', 'en'));
            setLanguage(app, 'tr');
            tc.verifyEqual(char(P.Buttons.pdf.Enable), 'on');
            press(P.Buttons.pdf);
            tc.verifyTrue(isfile(file));
            % stale results: the button is off, a press anyway refused in red
            setValue(app, 'SH_min', 1.3);
            tc.verifyError(@() exportPdf(app, folder), 'gbd:app:outputs');
            tc.verifyEqual(char(P.Buttons.pdf.Enable), 'off');
            press(P.Buttons.pdf);
            tc.verifyEqual(app.OutputStatus.Text, gbd.ui.str('ui_out_need_fresh', 'tr'));
            tc.verifyTrue(isRed(app.OutputStatus.FontColor));
        end

        function testReportPdfWithoutEdgeKeepsTheHtml(tc)
            % without Microsoft Edge the PDF is not written: the HTML report stays, and
            % the status line of the outputs says so in red, in the language chosen
            app = openApp(tc);
            enterStudy(app);
            compute(app);
            folder = newFolder(tc);
            app.PdfFcn = @(html, pdf) deal(false, 'no_edge');
            file = exportPdf(app, folder);
            tc.verifyEmpty(file);
            tc.verifyTrue(isfile(fullfile(folder, 'report', 'index.html')));
            tc.verifyFalse(isfile(fullfile(folder, 'report', 'report.pdf')));
            html = fullfile('report', 'index.html');
            tc.verifyEqual(app.OutputStatus.Text, sprintf(gbd.ui.str('export_pdf_no_edge', 'tr'), html));
            tc.verifySubstring(app.OutputStatus.Text, 'Microsoft Edge');
            tc.verifyTrue(isRed(app.OutputStatus.FontColor));
            setLanguage(app, 'en');
            tc.verifyEqual(app.OutputStatus.Text, sprintf(gbd.ui.str('export_pdf_no_edge', 'en'), html));
        end

        function testVisibleWindowRun(tc)
            % the visible window: a run shows the progress dialog, which names the
            % architecture being searched and is gone after the run; the window stays
            % usable and closes; its history, settings and recovery copy go to files of
            % the test, not to the user's (closing it, the question on the changed work
            % answers Kaydetme, so the test does not wait)
            tc.assumeTrue(logical(feature('ShowFigureWindows')), 'MATLAB cannot show windows here.');
            folder = newFolder(tc);
            app = GearboxDesigner('HistoryFile', fullfile(folder, 'history.mat'), ...
                'SettingsFile', fullfile(folder, 'settings.json'), 'RecoveryFolder', fullfile(folder, 'recovery'));
            tc.addTeardown(@delete, app);
            app.ChoiceFcn = @(text, options) find(strcmp(options, gbd.ui.str('project_choice_discard', 'tr')));
            tc.verifyEqual(char(app.UIFigure.Visible), 'on');
            enterStudy(app);
            setValue(app, 'n_prop_rpm', 1690);                      % no other test had it, so the run has to search
            seen = containers.Map();
            app.RunFcn = @(reg, name, f) noteDialogThenRun(app, reg, seen, name, f);
            compute(app);
            tc.verifyTrue(seen('dialog'));                          % open during the run
            tc.verifyEqual(seen('first'), gbd.ui.str('ui_progress_start', 'tr'));
            told = seen('messages');
            tc.verifyEqual(told{1}, sprintf(gbd.ui.str('ui_progress_msg', 'tr'), 'M1', 1, 1));
            weighing = extractBefore(sprintf(gbd.ui.str('width_weighed', 'tr'), 'M1', 0), ' 0 ');
            tc.verifyTrue(startsWith(told{end}, weighing), told{end});
            tc.verifyFalse(isvalid(seen('handle')));                % closed after it, not only forgotten
            tc.verifyEmpty(app.ProgressDialog);
            tc.verifyTrue(app.Result.ok);
            tc.verifyTrue(isComputeEnabled(app));
            fig = app.UIFigure;
            requestClose(app);                                      % as its close button does
            tc.verifyFalse(isvalid(fig));
            tc.verifyTrue(isfile(fullfile(folder, 'settings.json')));
        end

        function testScreenshotAndClose(tc)
            folder = newFolder(tc);
            app = GearboxDesigner('Visible', 'off', 'SettingsFile', fullfile(folder, 'settings.json'), ...
                'RecoveryFolder', fullfile(folder, 'recovery'));
            fig = app.UIFigure;
            file = fullfile(folder, 'app.png');
            exportScreenshot(app, file);
            info = imfinfo(file);
            tc.verifyEqual(info.Format, 'png');
            tc.verifyGreaterThan(info.Width, 800);
            delete(app);
            tc.verifyFalse(isvalid(fig));                           % no window left open
        end
    end
end

function app = openApp(tc, varargin)
% A new app window, invisible, closed after the test; varargin as GearboxDesigner takes
% it ('HistoryFile'). It searches each set of inputs once in the session (cachedRun); a
% test of the window's own run sets RunFcn to gbd.run.
app = GearboxDesigner('Visible', 'off', varargin{:});
app.RunFcn = @cachedRun;
tc.addTeardown(@delete, app);
end

function s = visibleText(html)
% The text a page of the app shows: no script, style or markup, references decoded.
s = regexprep(html, '<(script|style)[^>]*>.*?</\1>', '');
s = regexprep(s, '<[^>]*>', '');
s = strrep(strrep(strrep(strrep(s, '&lt;', '<'), '&gt;', '>'), '&quot;', '"'), '&#39;', '''');
s = strtrim(regexprep(strrep(s, '&amp;', '&'), '\s+', ' '));
end

function verifyNoRawIds(tc, app)
% No conflict text of the window (the lists under the steps and their status lines)
% holds a raw id pattern or a parameter id with an underscore (architecture is a word).
defs = gbd.params.definitions();
ids = {defs.id};
ids = ids(contains(ids, '_'));
for k = 1:3
    for s = {visibleText(app.ConflictViews(k).HTMLSource), visibleText(app.StepStatus(k).Text)}
        tc.verifyEmpty(regexp(s{1}, '[a-z]+_[a-z]', 'match'), s{1});
        tc.verifyEmpty(intersect(regexp(s{1}, '\w+', 'match'), ids), s{1});
    end
end
end

function verifyNoRawIdShown(tc, texts)
% No text of texts (the reasons of the table of the architectures and the line under it)
% holds a parameter id, a raw id pattern with an underscore or a choice id after "= ":
% an input is named by its label and its value by the name of its choice (an
% architecture by its code, which the window shows as its name).
defs = gbd.params.definitions();
choices = unique([defs(strcmp({defs.type}, 'choice') & ~strcmp({defs.id}, 'architecture')).choices]);
for s = reshape(cellstr(texts), 1, [])
    tc.verifyEmpty(regexp(s{1}, '[a-z]+_[a-z]', 'match'), s{1});
    tc.verifyEmpty(intersect(regexp(s{1}, '\w+', 'match'), {defs.id}), s{1});
    values = regexp(s{1}, '= (\w+)', 'tokens');
    tc.verifyEmpty(intersect([{}, values{:}], choices), s{1});
end
end

function click(view, id)
% A click on the link of input id in the conflict list view: the event its page sends.
view.HTMLEventReceivedFcn(view, struct('HTMLEventName', 'input', 'HTMLEventData', id));
end

function selectRow(t, r)
% Selects row r of the table t, as a user does (its callback).
t.Selection = r;
t.SelectionChangedFcn(t, struct('Selection', r));
end

function verifySameInputs(tc, a, b)
% Two windows hold the same inputs: values and sources, the fields and their tooltips,
% the open steps, the conflicts and the propeller of the library.
A = inputState(a);
B = inputState(b);
for id = reshape(fieldnames(B.values), 1, [])
    tc.verifyTrue(isequaln(A.values.(id{1}), B.values.(id{1})), id{1});
    tc.verifyEqual(A.sources.(id{1}), B.sources.(id{1}), id{1});
    tc.verifyEqual(a.Fields.(id{1}).Value, b.Fields.(id{1}).Value, id{1});
    tc.verifyEqual(a.Fields.(id{1}).Tooltip, b.Fields.(id{1}).Tooltip, id{1});
end
tc.verifyEqual(states(a.StepPanels, 'Enable'), states(b.StepPanels, 'Enable'));
tc.verifyEqual(getConflicts(a), getConflicts(b));
tc.verifyEqual(a.PropellerDropDown.Value, b.PropellerDropDown.Value);
end

function res = computeAgainThenRun(app, reg, seen)
% Stands in for gbd.run: calls compute again while the first call runs, records what
% the second call did in seen (a containers.Map, so the caller sees it), then runs.
seen('enabled') = isComputeEnabled(app);
t = tic;
compute(app);
seen('elapsed') = toc(t);
seen('count') = app.RunCount; %#ok<NASGU> a handle: the caller reads it
res = cachedRun(reg);
end

function res = noteDialogThenRun(app, reg, seen, name, f)
% Stands in for gbd.run: records whether the progress dialog is open, the dialog and its
% message, then runs with the window's progress function f (option name), recording the
% messages of the dialog, one after each call.
d = app.ProgressDialog;
seen('dialog') = isa(d, 'matlab.ui.dialog.ProgressDialog') && isvalid(d);
seen('handle') = d;
[seen('first'), seen('messages')] = deal('', {});
if seen('dialog')
    seen('first') = d.Message;
end
res = gbd.run(reg, name, @(code, k, K) noteMessage(d, seen, f, code, k, K));
end

function noteMessage(d, seen, f, code, k, K)
% The window's progress function f, then the message of the dialog d recorded in seen.
f(code, k, K);
seen('messages') = [seen('messages'), {d.Message}]; %#ok<NASGU> a handle: the caller reads it
end

function noteCall(calls, args)
% The arguments of one call of a progress function, noted in calls (a containers.Map).
calls(calls.Count + 1) = args; %#ok<NASGU> a handle: the caller reads it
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
res = cachedRun(reg);
end

function v = viewsOf(app)
% What the result views show: the card, the table, the comparison of the architectures,
% the 3-D view (planets drawn, legend and caption), the trace tree and its detail.
v.card = app.ResultCard.HTMLSource;
v.table = summaryTable(app);
v.arch = architectureTable(app);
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
tc.verifyEqual(height(v.arch), 0);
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
s = studyRegistry().value('SH_min');
setValue(app, 'SH_min', s + 0.1);
setValue(app, 'SH_min', s);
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

function progressThenFail(f, code, k, K)
% A progress function of gbd.run that calls the window's own, f, then raises.
f(code, k, K);
error('test:progress', 'stopped by the progress function');
end

function r = highlightedRows(app)
% The rows of the table of the architectures that carry a style (the highlight of the
% selected design's row), as a row vector; [] for none.
s = app.ArchitectureTable.StyleConfigurations;
r = zeros(1, 0);
for k = 1:height(s)
    if strcmp(char(s.Target(k)), 'row')
        r = [r, reshape(s.TargetIndex{k}, 1, [])]; %#ok<AGROW>
    end
end
if isempty(r)
    r = [];
end
end

function h = cardRowHeight(app)
% The height of the row of the summary card [pixels].
h = app.ResultCard.Parent.RowHeight{app.ResultCard.Layout.Row};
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

function k = noteChoice(asked, text, options, k)
% A question of the window (ChoiceFcn) that counts the questions, notes the text and
% options of the last and answers k.
asked('n') = asked('n') + 1;
asked('text') = text;
asked('options') = options; %#ok<NASGU> a handle: the test reads it
end

function s = oneNumberNote(id, lang)
% The note under a step on a field of one number given several: the input named by
% its label and its symbol in lang, never by its id.
defs = gbd.params.definitions();
d = defs(strcmp({defs.id}, id));
s = sprintf(gbd.ui.str('ui_one_number', lang), sprintf('%s (%s)', d.(['label_' lang]), ...
    gbd.ui.symbolText(id)));
end

function [ok, why] = stubPdf(seen, html, pdf)
% Stands in for Microsoft Edge: notes the page it is given and writes a small PDF.
seen('html') = html; %#ok<NASGU> a handle: the test reads it
gbd.io.writeAtomic(pdf, sprintf('%%PDF-1.4\n%%%%EOF\n'));
[ok, why] = deal(true, '');
end

function s = esc(s)
% HTML escaping as the report does it.
s = strrep(s, '&', '&amp;');
s = strrep(s, '<', '&lt;');
s = strrep(s, '>', '&gt;');
s = strrep(s, '"', '&quot;');
s = strrep(s, '''', '&#39;');
end
