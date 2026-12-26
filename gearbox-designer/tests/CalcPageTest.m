classdef CalcPageTest < matlab.unittest.TestCase
%CALCPAGETEST The standard page of a calculator (gbd.tools.CalcPage), drawn from the
%   stand-in calculator stubcalc in a hidden window with a stand-in shell (StubContext):
%   its inputs by section with typeset symbols, units and tooltips; the headline,
%   summary and tables of a result; a check that cannot be evaluated never shown as
%   passed; a warning that goes to its field; a stale result; values taken from a
%   design; reset; the language switch; the panels; the inputs kept in the context, whose
%   result is always that of its inputs (cleared by an input change, taken with a
%   project's inputs); a number the field cannot read; the drawing tabs and an error of
%   compute.

    methods (Test)
        function testPageShowsSpecInputsBySection(tc)
            ctx = StubContext();
            P = openPage(tc, ctx);
            S = stubcalc.spec();
            % the section headings in the order of the inputs, above their inputs
            heads = findall(P.Root, 'Tag', 'section');
            [~, order] = sort(arrayfun(@(h) h.Layout.Row, heads));
            heads = heads(order);
            tc.verifyEqual(arrayfun(@(h) h.Text, heads, 'UniformOutput', false)', ...
                unique({S.inputs.section_tr}, 'stable'));
            for d = S.inputs
                head = heads(strcmp(arrayfun(@(h) h.Text, heads, 'UniformOutput', false), d.section_tr));
                f = P.Fields.(d.id);
                tc.verifyGreaterThan(f.Layout.Row, head.Layout.Row, d.id);
                % the symbol typeset by TeX, the unit, the tooltip
                sym = findall(P.Root, 'Tag', ['symbol.' d.id]);
                tc.assertNumElements(sym, 1, d.id);
                tc.verifyEqual(sym.Interpreter, 'tex', d.id);
                tc.verifyEqual(sym.Text, d.symbol, d.id);
                label = findall(P.Root, 'Tag', ['label.' d.id]);
                tc.verifyEqual(label.Text, d.label_tr, d.id);
                unit = findall(P.Root, 'Tag', ['unit.' d.id]);
                tc.verifyEqual(unit.Text, d.unit, d.id);
                tip = strjoin(cellstr(f.Tooltip), ' | ');
                for part = {d.label_tr, d.source_tr, gbd.ui.str('src_default', 'tr')}
                    tc.verifySubstring(tip, part{1}, d.id);
                end
                if ~any(strcmp(d.unit, {'', '–'}))
                    tc.verifySubstring(tip, d.unit, d.id);
                end
                tc.verifyEqual(P.Sources.(d.id), gbd.ui.str('src_default', 'tr'), d.id);
            end
            % the defaults in the format of the language, the choice by its label
            tc.verifyEqual(P.Fields.P_kW.Value, gbd.ui.fmt(1000, 'tr'));
            tc.verifyEqual(P.Fields.P_kW.Value, '1.000');
            tc.verifyEqual(P.Fields.n_rpm.Value, gbd.ui.fmt(1700, 'tr'));
            tc.verifyEqual(P.Fields.gear_steel.Value, 'carb_1500');
            tc.verifyEqual(P.Fields.gear_steel.Items, {gbd.ui.str('choice_gear_steel_carb_1500', 'tr'), ...
                gbd.ui.str('choice_gear_steel_carb_1300', 'tr')});
            tc.verifyEqual(P.Fields.spectrum.Data, {'60', '100'; '40', '70'});
            tc.verifyEqual(P.Fields.spectrum.ColumnName(:)', {'Süre payı (%)', 'Güç oranı (%)'});
            tc.verifyEqual(P.In, gbd.calc.defaults(S));
            % no underscore and no raw id in any text shown (the typeset symbols aside)
            verifyNoRawIds(tc, P, S);
            % the result side is empty, the copy button off
            tc.verifyEmpty(P.Out);
            tc.verifyEqual(P.Headline.Text, gbd.ui.str('page_no_result', 'tr'));
            tc.verifyEqual(char(P.Buttons.copy.Enable), 'off');
        end

        function testComputeFillsHeadlineSummaryAndTables(tc)
            ctx = StubContext();
            P = openPage(tc, ctx);
            S = stubcalc.spec();
            compute(P);
            out = stubcalc.compute(gbd.calc.defaults(S));
            tc.verifyFalse(P.Stale);
            tc.verifyEqual(P.Out.headline, out.headline);
            tc.verifySubstring(P.Headline.Text, out.headline.label_tr);
            tc.verifySubstring(P.Headline.Text, [gbd.ui.fmtShort(out.headline.value, 'tr') ' MPa']);
            tc.verifyEqual(P.Headline.FontColor, P.GREEN);
            tc.verifyEqual(P.Summary.Text, out.summary_tr);
            % the results: quantity with its symbol, value in the language's format, unit,
            % method, source
            R = P.ResultsTable.Data;
            tc.verifySize(R, [numel(out.rows) 5]);
            for k = 1:numel(out.rows)
                tc.verifyTrue(startsWith(R{k, 1}, out.rows(k).label_tr), R{k, 1});
                tc.verifyEqual(R{k, 2}, gbd.ui.fmt(out.rows(k).value, 'tr'));
                source = gbd.report.calcSource(out.rows(k).source);       % a program is named as the app
                tc.verifyEqual(R(k, 3:5), {out.rows(k).unit, out.rows(k).method_tr, source{1}});
                tc.verifyFalse(contains(R{k, 1}, {'_', '\', '{'}), R{k, 1});
            end
            tc.verifyEqual(R{3, 1}, 'Eşdeğer burulma gerilmesi (τeq)');
            tc.verifyEqual(P.ResultsTable.ColumnName(:)', {'Büyüklük', 'Değer', 'Birim', 'Yöntem', 'Kaynak'});
            % the checks: their state by word, value and limit in the format of the language
            C = rows(P.Checks);
            tc.verifySize(C, [numel(out.checks) 6]);
            tc.verifyEqual(C(:, 2)', repmat({gbd.ui.str('page_state_pass', 'tr')}, 1, numel(out.checks)));
            tc.verifyEqual(C{1, 3}, gbd.ui.fmt(out.checks(1).value, 'tr'));
            tc.verifyEqual(C{1, 4}, gbd.ui.fmt(out.checks(1).limit, 'tr'));
            tc.verifyEqual(states(P.Checks), {out.checks.state});     % its colour: the state's
            tc.verifySubstring(P.Checks.Table.HTMLSource, ['<span class="pill pass">' C{1, 2} '</span>']);
            % the coverage of the definition, its states by word
            K = rows(P.Coverage);
            words = {'supported', 'page_coverage_supported'; 'partial', 'page_coverage_partial'; ...
                'unsupported', 'page_coverage_unsupported'};
            tc.verifySize(K, [numel(S.coverage) 3]);
            for k = 1:numel(S.coverage)
                word = gbd.ui.str(words{strcmp(words(:, 1), S.coverage(k).state), 2}, 'tr');
                tc.verifyEqual(K(k, :), {S.coverage(k).item_tr, word, S.coverage(k).reason_tr});
            end
            % the warning of the stand-in without a field
            W = rows(P.Warnings);
            tc.verifyEqual(W(1, :), {gbd.ui.str('page_severity_info', 'tr'), out.warnings(1).msg_tr, ...
                out.warnings(1).action_tr, '—'});
            % the context keeps the result
            tc.verifyEqual(ctx.Results('calc.stub').headline, out.headline);
            tc.verifyEmpty(ctx.Errors);
        end

        function testAnInputSaysWhatItIs(tc)
            % an input with an explanation (gbd.calc.helpText) shows it first in its
            % tooltip and, by the button beside its field, in the box under the inputs; one
            % without has no button. Its label is whole: its lines wrap
            ctx = StubContext();
            P = openPage(tc, ctx);
            S = stubcalc.spec();
            d = S.inputs(strcmp({S.inputs.id}, 'd_mm'));
            tc.verifyNotEmpty(d.help_tr);
            tip = cellstr(P.Fields.d_mm.Tooltip);
            tc.verifySubstring(tip{1}, d.label_tr);
            tc.verifyEqual(tip{2}, d.help_tr);
            tc.verifyEmpty(findall(P.Root, 'Tag', 'help.P_kW'));
            b = findall(P.Root, 'Tag', 'help.d_mm');
            tc.assertNumElements(b, 1);
            tc.verifyEqual(char(P.Help.Visible), 'off');
            pushButton(b);
            tc.verifyEqual(char(P.Help.Visible), 'on');
            tc.verifyEqual(reshape(cellstr(P.Help.Text), 1, []), reshape(tip, 1, []));
            ctx.Lang = 'en';
            relabel(P);
            tc.verifySubstring(strjoin(cellstr(P.Help.Text)), d.help_en);
            pushButton(b);
            tc.verifyEqual(char(P.Help.Visible), 'off');
            % a row of the dictionary is all a calculator needs: <tool>_help_<id>
            tc.verifyEmpty(gbd.calc.helpText('calc.stub', struct('id', 'P_kW'), 'tr'));
            tc.verifyEqual(gbd.calc.helpText('x.page', struct('id', 'none', 'help_en', 'What it is.'), 'en'), ...
                'What it is.');
        end

        function testLabelsAreNeverCut(tc)
            % the label of an input stands above its field over the whole width of the
            % column and its lines wrap
            P = openPage(tc, StubContext());
            for d = stubcalc.spec().inputs
                label = findall(P.Root, 'Tag', ['label.' d.id]);
                tc.verifyEqual(char(label.WordWrap), 'on', d.id);
                tc.verifyEqual(label.Layout.Column, [1 numel(label.Parent.ColumnWidth)], d.id);
                tc.verifyEqual(label.Parent.RowHeight{label.Layout.Row}, 'fit', d.id);
                tc.verifyLessThan(label.Layout.Row, P.Fields.(d.id).Layout.Row, d.id);
            end
        end

        function testInputsLeaveRoomForTheScrollBar(tc)
            % On a narrow screen the fields end where the vertical scroll bar begins, and an
            % input at the end of the list is scrolled into view.
            C = gbd.tools.catalog('All');
            fig = uifigure('Position', [40 40 764 600]);           % the page on a screen 1024 wide
            tc.addTeardown(@() delete(fig));
            P = gbd.tools.CalcPage(uipanel(fig, 'Position', [1 1 764 600]), StubContext(), ...
                C(strcmp({C.id}, 'calc.bearing')));
            label = findall(fig, 'Tag', 'label.d_mm');
            fields = label(1).Parent;
            pane = fields.Parent;
            BAR = 10;                                               % less than any scroll bar [px]
            tc.verifyTrue(settles(@() fields.Position(4) > pane.Position(4) && ...
                fields.Position(3) > 100 && fields.Position(3) <= pane.Position(3) - BAR));
            top = pane.ScrollableViewportLocation;
            S = P.Spec;
            tc.verifyTrue(focusField(P, S.inputs(end).id));
            tc.verifyTrue(settles(@() ~isequal(pane.ScrollableViewportLocation, top)));
        end

        function testHeadlineNamesItsLimit(tc)
            % the main result with three digits, its unit unless it is a pure number and
            % its limit in words when it has one
            c = gbd.calc.check('c', {'a', 'b'}, 'pass', 1.2866, 1, '–', {'', ''});
            out = struct('zero_load', false, 'headline', ...
                gbd.calc.shared.headline({'Dayanım payı', 'Strength margin'}, 1.2866, '–', c, {'min', 1}));
            [~, tr] = gbd.ui.resultCause(out, 'tr');
            [~, en] = gbd.ui.resultCause(out, 'en');
            tc.verifyEqual({tr, en}, {'1,29 (en az 1 olmalı)', '1.29 (must be at least 1)'});
            out.headline = gbd.calc.shared.headline({'Sıcaklık', 'Temperature'}, 99.96, '°C', c, {'max', 100});
            [~, tr] = gbd.ui.resultCause(out, 'tr');
            tc.verifyEqual(tr, '99,96 °C (en çok 100 °C olmalı)');
            out.headline = gbd.calc.shared.headline({'Debi', 'Flow'}, 12.446, 'L/min', c);
            [~, en] = gbd.ui.resultCause(out, 'en');
            tc.verifyEqual(en, '12.4 L/min');
        end

        function testNotEvaluatedIsNeverShownAsPassed(tc)
            ctx = StubContext();
            P = openPage(tc, ctx);
            setInput(P, 'd_mm', '');
            compute(P);
            tc.assertNotEmpty(P.Out);
            C = rows(P.Checks);
            states = {P.Out.checks.state};
            tc.verifyTrue(all(strcmp(states, 'not_evaluated')));
            tc.verifySubstring(P.Checks.Table.HTMLSource, 'class="pill not_evaluated"');
            tc.verifyFalse(contains(P.Checks.Table.HTMLSource, 'class="pill pass"'));
            for k = find(strcmp(states, 'not_evaluated'))
                tc.verifyEqual(C{k, 2}, 'Değerlendirilemedi');
                tc.verifyNotEmpty(strtrim(C{k, 6}));
                tc.verifyEqual(C{k, 6}, P.Out.checks(k).reason_tr);
                tc.verifyEqual(C{k, 3}, '—');                       % no value; a limit may be known
                if isnan(P.Out.checks(k).limit)
                    tc.verifyEqual(C{k, 4}, '—');
                else
                    tc.verifyEqual(C{k, 4}, gbd.ui.fmt(P.Out.checks(k).limit, 'tr'));
                end
            end
            tc.verifyFalse(any(strcmp(C(:, 2), gbd.ui.str('page_state_pass', 'tr'))));
            tc.verifyNotEqual(P.Headline.FontColor, P.GREEN);
            tc.verifyEqual(P.Headline.FontColor, P.AMBER);
            tc.verifyFalse(contains(P.Headline.Text, 'NaN'));
        end

        function testWarningClickGoesToItsField(tc)
            ctx = StubContext();
            P = openPage(tc, ctx);
            setInput(P, 'd_mm', '');
            compute(P);
            k = find(strcmp({P.Out.warnings.field}, 'd_mm'));
            tc.assertNumElements(k, 1);
            W = rows(P.Warnings);
            tc.verifyEqual(W{k, 3}, P.Out.warnings(k).action_tr);
            tc.verifyEqual(W{k, 4}, 'Mil çapı (d)');
            tc.verifyEqual(W{k, 1}, gbd.ui.str('page_severity_warning', 'tr'));
            before = P.Fields.d_mm.BackgroundColor;
            goToWarning(P, k);
            tc.verifyEqual(P.Highlighted, 'd_mm');
            tc.verifyEqual(P.Fields.d_mm.BackgroundColor, P.HIGHLIGHT_COLOR);
            tc.verifyNotEqual(P.Fields.n_rpm.BackgroundColor, P.HIGHLIGHT_COLOR);
            % a warning without a field changes nothing
            other = find(cellfun(@isempty, {P.Out.warnings.field}), 1);
            tc.assertNotEmpty(other);
            goToWarning(P, other);
            tc.verifyEqual(P.Highlighted, 'd_mm');
            tc.verifyEqual(P.Fields.d_mm.BackgroundColor, P.HIGHLIGHT_COLOR);
            % the highlight ends by its single-shot timer after three seconds: the
            % timer's callback is run here rather than waited for
            t = timerfindall('Tag', 'gbd.tools.CalcPage.highlight');
            tc.assertNumElements(t, 1);
            tc.verifyEqual(t.StartDelay, 3);
            tc.verifyEqual(char(t.ExecutionMode), 'singleShot');
            t.TimerFcn(t, []);
            stop(t);                                            % its StopFcn deletes it
            tc.verifyEmpty(P.Highlighted);
            tc.verifyEqual(P.Fields.d_mm.BackgroundColor, before);
            % a click on the card is the same as goToWarning
            click(P.Warnings, k);
            tc.verifyEqual(P.Highlighted, 'd_mm');
            tc.verifyTrue(focusField(P, 'spectrum'));
            tc.verifyEqual(P.Highlighted, 'spectrum');
            tc.verifyEqual(P.Fields.d_mm.BackgroundColor, before);
            tc.verifyFalse(focusField(P, 'no_such_input'));
            tc.verifyEqual(P.Highlighted, 'spectrum');
        end

        function testInputChangeMarksTheResultStale(tc)
            ctx = StubContext();
            P = openPage(tc, ctx);
            mark = gbd.ui.str('ui_stale_mark', 'tr');
            compute(P);
            tc.verifyFalse(P.Stale);
            tc.verifyFalse(contains(P.Headline.Text, mark));
            shown = P.Headline.Text;
            setInput(P, 'd_mm', 70);
            tc.verifyTrue(P.Stale);
            tc.verifyTrue(startsWith(P.Headline.Text, mark));
            tc.verifySubstring(P.Headline.Text, shown);
            tc.verifyEqual(P.Headline.FontColor, P.FAINT);
            tc.verifyEqual(P.In.d_mm, 70);
            tc.verifyEqual(P.Fields.d_mm.Value, '70');
            tc.verifyEqual(P.Sources.d_mm, gbd.ui.str('src_user', 'tr'));
            compute(P);
            tc.verifyFalse(P.Stale);
            tc.verifyFalse(contains(P.Headline.Text, mark));
            tc.verifyEqual(P.Out.rows(2).value, 16 * P.Out.rows(1).value * 1e3 / (pi * 70^3), 'RelTol', 1e-12);
        end

        function testFromDesignOneSetAndSeveral(tc)
            ctx = StubContext();
            P = openPage(tc, ctx);
            % no design: the button is off and its tooltip says why
            tc.verifyEqual(char(P.Buttons.fromDesign.Visible), 'on');
            tc.verifyEqual(char(P.Buttons.fromDesign.Enable), 'off');
            tc.verifySubstring(strjoin(cellstr(P.Buttons.fromDesign.Tooltip)), ...
                gbd.ui.str('page_tip_from_design_none', 'tr'));
            tc.verifyEqual(char(P.FromDesignList.Visible), 'off');
            % a design with two sets: the list of their labels
            res = stubResult();
            ctx.Result = res;
            designChanged(P);
            tc.verifyEqual(char(P.Buttons.fromDesign.Enable), 'on');
            tc.verifyEqual(char(P.FromDesignList.Visible), 'on');
            tc.verifyEqual(P.FromDesignList.Items, {'Giriş mili', 'Pervane mili'});
            % the list has the width of the whole column, so the names in it can be read
            tc.verifyEqual(P.FromDesignList.Parent.RowHeight{1}, 'fit');
            tc.verifyEqual(P.FromDesignList.Parent, P.Message.Parent);
            takeFromDesign(P, 2);
            shafts = entryOf(res.trace, 'layout.shafts');
            critical = entryOf(res.trace, 'layout.critical');
            T = valueOf(shafts.inputs, 'T_prop,design');
            n = valueOf(critical.inputs, 'n_prop');
            tc.verifyEqual(P.In.P_kW, T * n / 9549.297, 'RelTol', 1e-15);
            tc.verifyEqual(P.In.n_rpm, n);
            tc.verifyEqual(P.In.d_mm, 60);                        % not in the set: untouched
            tc.verifyEqual(P.Fields.n_rpm.Value, gbd.ui.fmt(n, 'tr'));
            tc.verifyEqual(P.Sources.P_kW, ['tasarımdan: ' shafts.title_tr]);
            tc.verifyEqual(P.Sources.n_rpm, ['tasarımdan: ' critical.title_tr]);
            tc.verifyEqual(P.Sources.d_mm, gbd.ui.str('src_default', 'tr'));
            tc.verifySubstring(strjoin(cellstr(P.Fields.P_kW.Tooltip)), ['tasarımdan: ' shafts.title_tr]);
            tc.verifyEqual(ctx.Inputs('calc.stub').n_rpm, n);
            % the input shaft through the button and the list
            P.FromDesignList.Value = 1;
            pushButton(P.Buttons.fromDesign);
            tc.verifyEqual(P.In.n_rpm, valueOf(critical.inputs, 'n_in'));
            % a stale or a failed design: off, the tooltip says why
            ctx.Stale = true;
            designChanged(P);
            tc.verifyEqual(char(P.Buttons.fromDesign.Enable), 'off');
            tc.verifySubstring(strjoin(cellstr(P.Buttons.fromDesign.Tooltip)), ...
                gbd.ui.str('page_tip_from_design_stale', 'tr'));
            ctx.Stale = false;
            ctx.Result.ok = false;
            designChanged(P);
            tc.verifyEqual(char(P.Buttons.fromDesign.Enable), 'off');
            tc.verifySubstring(strjoin(cellstr(P.Buttons.fromDesign.Tooltip)), ...
                gbd.ui.str('page_tip_from_design_failed', 'tr'));
            % one set: no list
            entry = stubcalc.entry();
            entry.calc = @() withFromDesign(@(r) firstSet(r));
            ctx.Result = res;
            P = openPage(tc, ctx, entry);
            tc.verifyEqual(char(P.Buttons.fromDesign.Enable), 'on');
            tc.verifyEqual(char(P.FromDesignList.Visible), 'off');
            takeFromDesign(P, 1);
            tc.verifyEqual(P.In.n_rpm, valueOf(critical.inputs, 'n_in'));
            % nothing to take from a design: neither the button nor the list
            entry.calc = @() withFromDesign([]);
            P = openPage(tc, ctx, entry);
            tc.verifyEqual(char(P.Buttons.fromDesign.Visible), 'off');
            tc.verifyEqual(char(P.FromDesignList.Visible), 'off');
        end

        function testAChoiceTheListDoesNotOffer(tc)
            % a design or a project with a value the list of a choice does not have: the other
            % fields are filled, that one stays, and the message names it with the value
            ctx = StubContext();
            ctx.Result = stubResult();
            entry = stubcalc.entry();
            S = entry.calc();
            k = strcmp({S.inputs.id}, 'gear_steel');
            sets = S.fromDesign(ctx.Result);
            sets(1).values.gear_steel = 'M6 x 45';
            S.fromDesign = @(varargin) sets;
            entry.calc = @() S;
            P = openPage(tc, ctx, entry);
            takeFromDesign(P, 1);
            tc.verifyEqual(P.In.gear_steel, S.inputs(k).default);
            tc.verifyEqual(P.In.n_rpm, sets(1).values.n_rpm);
            tc.verifySubstring(P.Message.Text, [S.inputs(k).label_tr ' (']);
            tc.verifySubstring(P.Message.Text, 'M6 x 45');
            tc.verifySubstring(P.Message.Text, sets(1).label_tr);
            tc.verifyEmpty(ctx.Errors);
            % a project of another version: the default, and the same words
            setInputs(P, struct('n_rpm', 1234, 'gear_steel', 'no_such_steel'));
            tc.verifyEqual(P.In.gear_steel, S.inputs(k).default);
            tc.verifyEqual(P.In.n_rpm, 1234);
            tc.verifySubstring(P.Message.Text, 'no_such_steel');
            ctx.Lang = 'en';
            relabel(P);
            tc.verifySubstring(P.Message.Text, S.inputs(k).label_en);
        end

        function testFromDesignErrorSaidAsSuch(tc)
            % an error of the calculator's fromDesign is said as one of taking values
            % from the design, not as one of the calculation, in both languages; the
            % error goes to reportError and there is nothing to take
            ctx = StubContext();
            ctx.Result = stubResult();
            entry = stubcalc.entry();
            entry.calc = @() withFromDesign(@boom);
            P = openPage(tc, ctx, entry);
            designChanged(P);
            tc.verifyTrue(isRed(P.Message.FontColor));
            tc.verifyEqual(P.Message.Text, sprintf(gbd.ui.str('page_from_design_error', 'tr'), 'x'));
            tc.verifyEqual(ctx.Errors{end}.identifier, 'stub:boom');
            tc.verifyEqual(char(P.Buttons.fromDesign.Enable), 'off');
            ctx.Lang = 'en';
            relabel(P);
            tc.verifyEqual(P.Message.Text, sprintf(gbd.ui.str('page_from_design_error', 'en'), 'x'));
        end

        function testResetRestoresDefaults(tc)
            ctx = StubContext();
            P = openPage(tc, ctx);
            S = stubcalc.spec();
            setInput(P, 'd_mm', 70);
            setInput(P, 'gear_steel', 'carb_1300');
            compute(P);
            ctx.Confirm = false;
            reset(P);
            tc.verifyEqual(P.In.d_mm, 70);
            tc.verifyNotEmpty(P.Out);
            ctx.Confirm = true;
            reset(P);
            tc.verifyEqual(P.In, gbd.calc.defaults(S));
            tc.verifyEqual(P.Fields.d_mm.Value, '60');
            tc.verifyEqual(P.Fields.gear_steel.Value, 'carb_1500');
            for d = S.inputs
                tc.verifyEqual(P.Sources.(d.id), gbd.ui.str('src_default', 'tr'), d.id);
            end
            tc.verifyEmpty(P.Out);
            tc.verifyFalse(P.Stale);
            tc.verifyEqual(P.Headline.Text, gbd.ui.str('page_no_result', 'tr'));
            tc.verifyEmpty(P.ResultsTable.Data);
            tc.verifyEmpty(rows(P.Checks));
            tc.verifyEqual(ctx.Inputs('calc.stub'), gbd.calc.defaults(S));
            tc.verifyEmpty(ctx.Results('calc.stub'));
        end

        function testLanguageSwitchRelabelsEverything(tc)
            ctx = StubContext();
            P = openPage(tc, ctx);
            S = stubcalc.spec();
            setInput(P, 'P_kW', '1.234,5');
            tc.verifyEqual(P.In.P_kW, 1234.5);
            compute(P);
            ctx.Lang = 'en';
            relabel(P);
            heads = findall(P.Root, 'Tag', 'section');
            tc.verifyEqual(sort(arrayfun(@(h) h.Text, heads, 'UniformOutput', false))', ...
                sort(unique({S.inputs.section_en})));
            d = S.inputs(strcmp({S.inputs.id}, 'P_kW'));
            tip = strjoin(cellstr(P.Fields.P_kW.Tooltip), ' | ');
            tc.verifySubstring(tip, d.label_en);
            tc.verifySubstring(tip, d.source_en);
            tc.verifySubstring(tip, gbd.ui.str('src_user', 'en'));
            tc.verifyEqual(P.Fields.P_kW.Value, '1,234.5');
            tc.verifyEqual(P.Fields.P_kW.Value, gbd.ui.fmt(1234.5, 'en'));
            tc.verifyEqual(P.Fields.gear_steel.Items{1}, gbd.ui.str('choice_gear_steel_carb_1500', 'en'));
            tc.verifyEqual(P.Fields.spectrum.ColumnName(:)', {'Time share (%)', 'Power share (%)'});
            tc.verifyEqual(P.ResultsTable.ColumnName(:)', {'Quantity', 'Value', 'Unit', 'Method', 'Source'});
            tc.verifyEqual(P.ResultsTable.Data{1, 2}, gbd.ui.fmt(P.Out.rows(1).value, 'en'));
            tc.verifyEqual(P.ResultsTable.Data{1, 4}, P.Out.rows(1).method_en);
            C = rows(P.Checks);
            tc.verifyEqual(C(1, 1:2), {P.Out.checks(1).label_en, gbd.ui.stateWord('pass', 'en')});
            K = rows(P.Coverage);
            tc.verifyEqual(K{2, 2}, gbd.ui.str('page_coverage_partial', 'en'));
            W = rows(P.Warnings);
            tc.verifyEqual(W{1, 1}, 'Info');
            tc.verifySubstring(P.Headline.Text, [P.Out.headline.label_en ': ' gbd.ui.fmtShort(P.Out.headline.value, 'en')]);
            tc.verifyEqual(P.Summary.Text, P.Out.summary_en);
            tc.verifyEqual(P.Panels.howto.Button.Text(3:end), gbd.ui.str('page_panel_howto', 'en'));
            texts = visibleTexts(P.Root);
            tc.verifyEmpty(regexp(strjoin(texts, ' | '), '[ığşçöüİĞŞÇÖÜ]', 'match'), strjoin(texts, ' | '));
            verifyNoRawIds(tc, P, S);
            % and back
            ctx.Lang = 'tr';
            relabel(P);
            tc.verifyEqual(P.Fields.P_kW.Value, '1.234,5');
            tc.verifyEqual(P.Summary.Text, P.Out.summary_tr);
        end

        function testPanelsCollapseAndShowTheirTexts(tc)
            ctx = StubContext();
            P = openPage(tc, ctx);
            S = stubcalc.spec();
            names = {'howto', 'sources', 'formulas', 'scope'};
            tc.verifyEqual(cellfun(@(n) isPanelOpen(P, n), names), [true false false false]);
            tc.verifyEqual(P.Panels.howto.Button.Text, ['▾ ' gbd.ui.str('page_panel_howto', 'tr')]);
            tc.verifyEqual(P.Panels.sources.Button.Text, ['▸ ' gbd.ui.str('page_panel_sources', 'tr')]);
            tc.verifyEqual(char(P.Panels.sources.Body.Visible), 'off');
            tc.verifySubstring(strjoin(cellstr(P.Panels.howto.Body.Text)), S.panels.howto_tr{1});
            % the formulas as images, one per line, drawn when the panel first opens
            togglePanel(P, 'formulas');
            tc.verifyTrue(isPanelOpen(P, 'formulas'));
            tc.verifyEqual(char(P.Panels.formulas.Body.Visible), 'on');
            html = P.Panels.formulas.Body.HTMLSource;
            tc.verifyNumElements(strfind(html, 'src="data:image/png;base64,'), numel(S.panels.formulas_tr));
            % the sources, each item
            togglePanel(P, 'sources');
            body = strjoin(cellstr(P.Panels.sources.Body.Text), ' ');
            for item = S.panels.sources_tr
                tc.verifySubstring(body, item{1});
            end
            togglePanel(P, 'scope');
            body = strjoin(cellstr(P.Panels.scope.Body.Text), ' ');
            tc.verifySubstring(body, S.panels.scope_tr{2});
            % closed again
            togglePanel(P, 'howto');
            togglePanel(P, 'formulas');
            tc.verifyEqual(cellfun(@(n) isPanelOpen(P, n), names), [false true false true]);
            tc.verifyEqual(char(P.Panels.formulas.Body.Visible), 'off');
            % a click on the heading is the same
            pushButton(P.Panels.howto.Button);
            tc.verifyTrue(isPanelOpen(P, 'howto'));
        end

        function testInputsKeptInTheContext(tc)
            ctx = StubContext();
            P = openPage(tc, ctx);
            setInput(P, 'd_mm', 72);
            setInput(P, 'gear_steel', 'carb_1300');
            tc.verifyEqual(ctx.Inputs('calc.stub').d_mm, 72);
            tc.verifyEqual(ctx.Inputs('calc.stub').gear_steel, 'carb_1300');
            t = P.In.spectrum;
            t.share_pct = [70; 30];
            setInput(P, 'spectrum', t);
            tc.verifyEqual(ctx.Inputs('calc.stub').spectrum.share_pct, [70; 30]);
            tc.verifyEqual(P.Fields.spectrum.Data(:, 1)', {'70', '30'});
            compute(P);
            Q = openPage(tc, ctx);
            tc.verifyEqual(Q.In, P.In);
            tc.verifyEqual(Q.Fields.d_mm.Value, '72');
            tc.verifyEqual(Q.Fields.gear_steel.Value, 'carb_1300');
            tc.verifyEqual(Q.Out.headline, P.Out.headline);
            tc.verifyEqual(Q.Summary.Text, P.Out.summary_tr);
            % inputs other than the context's: set, no result, nothing written to it
            S = gbd.calc.defaults(stubcalc.spec());
            S.d_mm = 80;
            setInputs(Q, S);
            tc.verifyEqual(Q.In.d_mm, 80);
            tc.verifyEqual(Q.Fields.d_mm.Value, '80');
            tc.verifyEmpty(Q.Out);
            tc.verifyEqual(ctx.Inputs('calc.stub').d_mm, 72);
            tc.verifyEqual(Q.Sources.d_mm, gbd.ui.str('src_user', 'tr'));
            tc.verifyEqual(Q.Sources.n_rpm, gbd.ui.str('src_default', 'tr'));
        end

        function testComputeAtTheDefaultsKeepsTheInputs(tc)
            % a calculation at the defaults, no input changed, is kept in the context with
            % its inputs, so the project holds it
            ctx = StubContext();
            P = openPage(tc, ctx);
            tc.assertFalse(isKey(ctx.Inputs, 'calc.stub'));
            compute(P);
            tc.verifyEqual(ctx.Inputs('calc.stub'), gbd.calc.defaults(stubcalc.spec()));
            tc.verifyEqual(ctx.Results('calc.stub'), P.Out);
        end

        function testInputChangeClearsTheContextResult(tc)
            % the context's result is always that of the context's inputs: an input
            % change clears it, while the page keeps showing its own result as stale
            ctx = StubContext();
            P = openPage(tc, ctx);
            compute(P);
            tc.assertNotEmpty(ctx.Results('calc.stub'));
            setInput(P, 'd_mm', 70);
            tc.verifyTrue(P.Stale);
            tc.verifyNotEmpty(P.Out);
            tc.verifyEmpty(ctx.Results('calc.stub'));
            % a page built again from the context shows no result, not the old one as fresh
            Q = openPage(tc, ctx);
            tc.verifyEqual(Q.In.d_mm, 70);
            tc.verifyEmpty(Q.Out);
            tc.verifyFalse(Q.Stale);
            tc.verifyEqual(Q.Headline.Text, gbd.ui.str('page_no_result', 'tr'));
            % values taken from a design clear it too
            compute(P);
            tc.assertNotEmpty(ctx.Results('calc.stub'));
            ctx.Result = stubResult();
            designChanged(P);
            takeFromDesign(P, 1);
            tc.verifyTrue(P.Stale);
            tc.verifyEmpty(ctx.Results('calc.stub'));
        end

        function testProjectInputsTakeTheContextResult(tc)
            % a project opened: the shell writes each tool's inputs and their result to
            % the context, then gives the inputs to the pages already built
            ctx = StubContext();
            P = openPage(tc, ctx);
            S = gbd.calc.defaults(stubcalc.spec());
            S.d_mm = 80;
            out = stubcalc.compute(S);
            setToolInputs(ctx, 'calc.stub', S);
            setToolResult(ctx, 'calc.stub', out);
            setInputs(P, S);
            tc.verifyEqual(P.In.d_mm, 80);
            tc.assertNotEmpty(P.Out);
            tc.verifyEqual(P.Out.headline, out.headline);
            tc.verifyFalse(P.Stale);
            tc.verifySubstring(P.Headline.Text, [gbd.ui.fmtShort(out.headline.value, 'tr') ' MPa']);
            tc.verifyEqual(P.Summary.Text, out.summary_tr);
            tc.verifySize(P.ResultsTable.Data, [numel(out.rows) 5]);
            % a page built afterwards shows the same
            Q = openPage(tc, ctx);
            tc.verifyEqual(Q.Out.headline, P.Out.headline);
            % inputs that are not the context's take no result
            S.d_mm = 90;
            setInputs(P, S);
            tc.verifyEmpty(P.Out);
            tc.verifyEqual(P.Headline.Text, gbd.ui.str('page_no_result', 'tr'));
        end

        function testUnparsableNumberRefusedAtTheField(tc)
            ctx = StubContext();
            P = openPage(tc, ctx);
            setInput(P, 'd_mm', '12,3,4');
            tc.verifyEqual(P.In.d_mm, 60);
            tc.verifyEqual(P.Fields.d_mm.Value, '60');
            tc.verifyTrue(isRed(P.Message.FontColor));
            tc.verifySubstring(P.Message.Text, '12,3,4');
            tc.verifySubstring(P.Message.Text, gbd.ui.fmt(1234.5, 'tr'));
            tc.verifyFalse(isKey(ctx.Inputs, 'calc.stub'));
            % a number read: the message goes
            setInput(P, 'd_mm', '62,5');
            tc.verifyEqual(P.In.d_mm, 62.5);
            tc.verifyEmpty(P.Message.Text);
            % a typed number through the field's callback, blank text as no value
            typeInto(P.Fields.d_mm, '');
            tc.verifyEqual(P.In.d_mm, []);
            tc.verifyEqual(P.Fields.d_mm.Value, '');
            tc.verifyEqual(ctx.Inputs('calc.stub').d_mm, []);
            % an English number refused in Turkish
            setInput(P, 'n_rpm', '1,700.5');
            tc.verifyEqual(P.In.n_rpm, 1700);
            tc.verifyTrue(isRed(P.Message.FontColor));
            % a cell of the table
            edit = struct('Indices', [2 1], 'PreviousData', '40', 'NewData', 'abc', 'EditData', 'abc');
            P.Fields.spectrum.Data{2, 1} = 'abc';
            P.Fields.spectrum.CellEditCallback(P.Fields.spectrum, edit);
            tc.verifyEqual(P.In.spectrum.share_pct, [60; 40]);
            tc.verifyEqual(P.Fields.spectrum.Data{2, 1}, '40');
            tc.verifyTrue(isRed(P.Message.FontColor));
            edit.NewData = '40,5';
            P.Fields.spectrum.Data{2, 1} = '40,5';
            P.Fields.spectrum.CellEditCallback(P.Fields.spectrum, edit);
            tc.verifyEqual(P.In.spectrum.share_pct, [60; 40.5]);
            tc.verifyEqual(P.Fields.spectrum.Data{2, 1}, '40,5');
        end

        function testFiguresInTabs(tc)
            ctx = StubContext();
            P = openPage(tc, ctx);
            tc.verifyEqual(char(P.FigureTabs.Visible), 'off');
            compute(P);
            tc.verifyEqual(char(P.FigureTabs.Visible), 'on');
            tabs = P.FigureTabs.Children;
            tc.assertNumElements(tabs, 1);
            ax = findall(tabs(1), 'Type', 'axes');
            tc.assertNumElements(ax, 1);
            fig = figure('Visible', 'off');
            tc.addTeardown(@close, fig);
            tc.verifyEqual(tabs(1).Title, P.Out.figures{1}(axes(fig), 'tr'));
            tc.verifyNotEmpty(ax.Children);
            % no drawing: no tabs
            setInput(P, 'd_mm', []);
            compute(P);
            tc.verifyEmpty(P.FigureTabs.Children);
            tc.verifyEqual(char(P.FigureTabs.Visible), 'off');
            % the language: the drawing again, its title in the language
            setInput(P, 'd_mm', 60);
            compute(P);
            ctx.Lang = 'en';
            relabel(P);
            tc.verifyEqual(P.FigureTabs.Children(1).Title, 'Stress and diameter');
        end

        function testProgrammingErrorOfComputeShownInRed(tc)
            ctx = StubContext();
            entry = stubcalc.entry();
            entry.compute = @boom;
            P = openPage(tc, ctx, entry);
            compute(P);
            tc.verifyTrue(isRed(P.Message.FontColor));
            tc.verifySubstring(P.Message.Text, 'x');
            tc.verifyNumElements(ctx.Errors, 1);
            tc.verifyEqual(ctx.Errors{1}.identifier, 'stub:boom');
            tc.verifyEmpty(P.Out);
            tc.verifyFalse(isKey(ctx.Results, 'calc.stub'));
            % through the button too: nothing escapes the callback
            pushButton(P.Buttons.compute);
            tc.verifyNumElements(ctx.Errors, 2);
        end
    end
end

function P = openPage(tc, ctx, entry)
% The page of entry (the stand-in calculator by default) in a hidden window, closed
% after the test.
if nargin < 3
    entry = stubcalc.entry();
end
fig = uifigure('Visible', 'off', 'Position', [60 60 1280 860]);
tc.addTeardown(@() delete(fig));
g = uigridlayout(fig, [1 1], 'Padding', [0 0 0 0]);
panel = uipanel(g, 'BorderType', 'none');
P = gbd.tools.CalcPage(panel, ctx, entry);
end

function out = boom(~) %#ok<STOUT>
% A compute with a programming error.
error('stub:boom', 'x');
end

function S = withFromDesign(f)
% The stand-in's definition with another fromDesign.
S = stubcalc.spec();
S.fromDesign = f;
end

function s = firstSet(res)
% The first input set of the stand-in's fromDesign.
S = stubcalc.spec();
s = S.fromDesign(res);
s = s(1);
end

function pushButton(b)
% A press of button b, through its callback.
b.ButtonPushedFcn(b, []);
end

function typeInto(field, text)
% Text typed into an edit field, through its callback.
field.Value = text;
field.ValueChangedFcn(field, struct('Value', text));
end

function tf = isRed(c)
tf = c(1) > 0.5 && c(2) < 0.3 && c(3) < 0.3;
end

function tf = settles(f)
% Whether f() gets true within 100 seconds: the window is drawn beside the program, late on a busy machine.
t = tic;
tf = false;
while ~tf && toc(t) < 100
    drawnow
    pause(0.1);
    tf = f();
end
end

function verifyNoRawIds(tc, P, S)
% No text shown holds an underscore; in Turkish no word of them is an input id either
% (in English one may be a word: spectrum).
shown = strjoin(visibleTexts(P.Root), ' | ');
tc.verifyFalse(contains(shown, '_'), shown);
if strcmp(language(P.Ctx), 'tr')
    tc.verifyEmpty(intersect(regexp(shown, '\w+', 'match'), {S.inputs.id}), shown);
end
end
