classdef DesignResultTest < matlab.unittest.TestCase
%DESIGNRESULTTEST The warnings and the coverage under the card of the Design result page.
%   The page is built in a hidden figure with a StubContext and shows a result through
%   render: the study (designCase('M1')), the study with MTOW above the 8,618 kg of
%   CS 23 (its params changed) and the forced M4 case (designCase('M4')), an
%   experimental architecture. A click on a warning goes to the context's goToInput.
%   One test shows a result on the page of the window and clicks its warnings, to see
%   the field on the Engine and mission page. The warnings come from
%   gbd.report.designWarnings, the coverage from data/design_coverage.csv
%   (gbd.report.designCoverage).

    properties
        Study       % the study's result
        M4          % the forced M4 case
        Ctx         % StubContext of the page
        Page        % the page, in a hidden figure
    end

    methods (TestClassSetup)
        function buildThePage(tc)
            tc.Study = designCase('M1');
            tc.M4 = designCase('M4');
            fig = uifigure('Visible', 'off');
            tc.addTeardown(@delete, fig);
            tc.Ctx = StubContext();
            tc.Page = gbd.tools.design.ResultPage(uipanel(fig), tc.Ctx);
        end
    end

    methods (TestMethodSetup)
        function inTurkish(tc)
            tc.Ctx.Lang = 'tr';
            tc.Ctx.GoneTo = '';
        end
    end

    methods (Test)
        function testStudyWarningsAndCoverage(tc)
            % the study: the fixed assumptions of the study and no CS 23 warning; the
            % input-shaft bearings above the limiting speed of the fastest catalogue
            % bearing of their type and bore while their DN passes; the coverage rows in
            % the order of design_coverage.csv with their state words
            P = show(tc, tc.Study);
            W = gbd.report.designWarnings(tc.Study);
            codes = {W.code};
            tc.verifyTrue(any(strcmp(codes, 'study_fixed')));
            tc.verifyFalse(any(strcmp(codes, 'cs23_mtow')));
            tc.verifyFalse(any(strcmp(codes, 'run_failed')));
            c = warningRows(P);
            tc.assertSize(c, [numel(W), 4]);
            k = find(strcmp(codes, 'study_fixed'));
            tc.verifyEqual(c(k, [1 2 4]), {gbd.ui.str('page_severity_info', 'tr'), ...
                gbd.ui.str('design_warn_study_fixed_study', 'tr'), '—'});
            tc.verifySubstring(c{k, 3}, gbd.ui.str('tool_design_trace_title', 'tr'));
            tc.verifySubstring(c{k, 3}, gbd.ui.str('tool_calc_shaft_title', 'tr'));
            tc.verifySubstring(c{k, 3}, gbd.ui.str('tool_calc_bearing_title', 'tr'));
            % the study's card has no notice: the assumptions are on the page once
            tc.verifyEqual(onPage(P, gbd.ui.str('design_warn_study_fixed_study', 'tr')), 1);
            % the bearings of the input shaft at 22,000 rpm with the overspeed factor 1.1:
            % an aircraft roller to order, and a four-point bearing to ask a maker for
            b = find(strcmp(codes, 'bearing_speed'));
            tc.assertNumElements(b, 2);
            tc.verifyEqual(c(b, 1), repmat({gbd.ui.str('page_severity_warning', 'tr')}, 2, 1));
            tc.verifySubstring(c{b(1), 2}, 'RUB 308');
            tc.verifySubstring(c{b(2), 2}, 'QJ208');
            tc.verifySubstring(c{b(1), 2}, '24.200');
            tc.verifySubstring(c{b(2), 2}, 'onayı gerekir');
            tc.verifySubstring(c{b(1), 3}, 'pirinç');
            tc.verifySubstring(c{b(2), 3}, 'pirinç');
            tc.verifyEqual([W(b).field], '');
            % errors first, then warnings, then information
            order = cellfun(@(s) find(strcmp(s, {'error', 'warning', 'info'})), {W.severity});
            tc.verifyTrue(issorted(order));
            % the coverage
            K = gbd.lib.readLibrary(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'data', ...
                'design_coverage.csv'), {});
            r = coverageRows(P);
            tc.assertSize(r, [12, 3]);
            tc.verifyEqual(r(:, 1), cellstr(K.item_tr));
            tc.verifyEqual(r(:, 2), arrayfun(@(s) gbd.ui.str(['page_coverage_' char(s)], 'tr'), ...
                K.state, 'UniformOutput', false));
            tc.verifyEqual(K.state', ["supported" "supported" "partial" "supported" "partial" ...
                "partial" "partial" "partial" "partial" "partial" "partial" "partial"]);
            tc.verifyFalse(any(contains([c(:); r(:)], '_')), 'no underscore on the page');
        end

        function testInstalledMassOnItsOwnLine(tc)
            % the card keeps the total mass of the design and adds the estimate as a line of
            % its own, named rough and not checked, with what it rests on; none without a
            % design
            for lang = {'tr', 'en'}
                tc.Ctx.Lang = lang{1};
                card = show(tc, tc.Study).ResultCard.HTMLSource;
                M = gbd.report.massText(tc.Study, lang{1});
                tc.verifySubstring(card, [gbd.ui.fmt(78.711783, lang{1}, 'Decimals', 2) ' kg']);
                tc.verifySubstring(card, M.row{1});
                tc.verifySubstring(card, M.row{2});
                tc.verifySubstring(card, extractBefore(M.note, '.'));
            end
            verifySays(tc, M.row{1}, {'installed', 'mass', 'estimate'});
            verifySays(tc, M.row{2}, {110, 'kg', 61, 111, 'between'});
            tc.Ctx.Lang = 'tr';
            tc.verifyFalse(contains(show(tc, []).ResultCard.HTMLSource, gbd.ui.str('mass_label_rough', 'tr')));
        end

        function testMtowAboveCs23WarnsOnItsField(tc)
            % MTOW_kg = 9000: the CS 23 warning on MTOW_kg, named by its label: the
            % information on the certification basis, the moment to enter in the Shaft tool
            % and the limit as its reason, never to lower MTOW; a click on its row goes to
            % that input, a click on a row without a field goes nowhere
            res = tc.Study;
            res.params.MTOW_kg = 9000;
            P = show(tc, res);
            W = gbd.report.designWarnings(res);
            k = find(strcmp({W.code}, 'cs23_mtow'));
            tc.assertNumElements(k, 1);
            tc.verifyEqual(W(k).field, 'MTOW_kg');
            tc.verifyEqual(W(k).severity, 'warning');
            c = warningRows(P);
            tc.verifyEqual(c{k, 1}, gbd.ui.str('page_severity_warning', 'tr'));
            tc.verifyEqual(c{k, 2}, sprintf(gbd.ui.str('note_study_mtow', 'tr'), '9.000'));
            tc.verifySubstring(c{k, 3}, '8.618');
            tc.verifySubstring(c{k, 3}, gbd.ui.str('tool_calc_shaft_title', 'tr'));
            tc.verifySubstring(c{k, 3}, 'uçağın kendi yönetmeliği');
            tc.verifySubstring(c{k, 3}, gbd.ui.str('shaft_in_Mlim_Nm', 'tr'));   % what the tool takes
            tc.verifyFalse(contains(c{k, 3}, 'indirin'));
            tc.verifyEqual(c{k, 4}, 'Azami kalkış kütlesi');
            % the CS 23 sentence once on the page: in its warning row, not in the card
            tc.verifyEqual(onPage(P, sprintf(gbd.ui.str('note_study_mtow', 'tr'), '9.000')), 1);
            click(P.WarningTable, find(strcmp({W.code}, 'study_fixed')));
            tc.verifyEqual(tc.Ctx.GoneTo, '');
            click(P.WarningTable, k);
            tc.verifyEqual(tc.Ctx.GoneTo, 'MTOW_kg');
        end

        function testExperimentalArchitectureNamed(tc)
            % a forced architecture whose label is experimental: the warning on the
            % field architecture names it and the basis of its label; a click goes to
            % that input. The case leaves the example: the card's notice says what the app
            % uses for a value that is not given, and the page says it once
            tc.assertEqual(gbd.arch.label('M4').label, 'experimental');
            P = show(tc, tc.M4);
            W = gbd.report.designWarnings(tc.M4);
            k = find(strcmp({W.code}, 'experimental'));
            tc.assertNumElements(k, 1);
            tc.verifyEqual(W(k).field, 'architecture');
            tc.verifyEqual(W(k).severity, 'info');
            c = warningRows(P);
            tc.verifySubstring(c{k, 2}, sprintf('M4 (%s)', gbd.ui.str('arch_M4_short', 'tr')));
            tc.verifySubstring(c{k, 2}, gbd.arch.label('M4').basis_tr);
            tc.verifySubstring(c{k, 3}, gbd.ui.str('tool_design_validation_title', 'tr'));
            tc.verifyEqual(c{k, 4}, 'Dişli düzeni');
            j = find(strcmp({W.code}, 'study_fixed'));
            tc.verifyEqual(c{j, 2}, gbd.ui.str('design_warn_study_fixed_differs', 'tr'));
            card = P.ResultCard.HTMLSource;
            tc.verifyEqual(onPage(P, gbd.ui.str('note_study_fixed', 'tr')), 1);
            tc.verifyFalse(contains(card, 'n_z') || contains(card, 'thrust_N'));
            click(P.WarningTable, k);
            tc.verifyEqual(tc.Ctx.GoneTo, 'architecture');
        end

        function testWarningsFollowTheLanguage(tc)
            % in English: the English message and action, the numbers in the English
            % format, the English field label, coverage words and table headings
            res = tc.Study;
            res.params.MTOW_kg = 9000;
            P = show(tc, res);
            tc.Ctx.Lang = 'en';
            relabel(P);
            W = gbd.report.designWarnings(res);
            k = find(strcmp({W.code}, 'cs23_mtow'));
            c = warningRows(P);
            tc.verifyEqual(c{k, 1}, gbd.ui.str('page_severity_warning', 'en'));
            tc.verifyEqual(c{k, 2}, sprintf(gbd.ui.str('note_study_mtow', 'en'), '9,000'));
            tc.verifySubstring(c{k, 3}, '8,618');
            tc.verifySubstring(c{k, 3}, 'the regulation of this aircraft');
            tc.verifyFalse(contains(c{k, 3}, 'Decrease'));
            verifySays(tc, c{k, 4}, {'take-off', 'mass'});
            b = find(strcmp({W.code}, 'bearing_speed'), 1);
            tc.verifySubstring(c{b, 2}, '24,200');
            tc.verifySubstring(P.WarningTable.Table.HTMLSource, gbd.ui.str('page_col_action', 'en'));
            r = coverageRows(P);
            K = gbd.report.designCoverage();
            tc.verifyEqual(r(:, 1), {K.item_en}');
            tc.verifyEqual(r(:, 3), {K.reason_en}');
            tc.verifyEqual(r{1, 2}, gbd.ui.str('page_coverage_supported', 'en'));
            heads = columns(P.CoverageTable);
            tc.verifyEqual(heads{1}, gbd.ui.str('page_col_item', 'en'));
        end

        function testNoResultAndAFailedRun(tc)
            % before a run no warning; a run without a design: its message as an error
            % without a field
            tc.verifyEmpty(gbd.report.designWarnings([]));
            P = show(tc, []);
            tc.verifyEmpty(warningRows(P));
            res = tc.Study;
            res.ok = false;
            res.R = [];
            res.message = 'Çalışmadı';
            res.message_en = 'Did not run';
            W = gbd.report.designWarnings(res);
            tc.verifyEqual({W.code}, {'run_failed'});
            tc.verifyEqual({W.severity, W.field, W.msg_tr, W.msg_en}, {'error', '', 'Çalışmadı', 'Did not run'});
            tc.verifySubstring(W.action_tr, gbd.ui.str('tool_design_arch_title', 'tr'));
            P = show(tc, res);
            c = warningRows(P);
            tc.verifyEqual(c(1, 1:2), {gbd.ui.str('page_severity_error', 'tr'), 'Çalışmadı'});
        end

        function testWindowClickShowsTheField(tc)
            % on the page of the window: a click on the CS 23 warning opens Engine and
            % mission with MTOW_kg highlighted; a click on a row without a field does
            % nothing
            app = GearboxDesigner('Visible', 'off');
            tc.addTeardown(@delete, app);
            openTool(app, 'design.result');
            P = toolPage(app, 'design.result');
            res = tc.Study;
            res.params.MTOW_kg = 9000;
            render(P, res, false);
            W = gbd.report.designWarnings(res);
            click(P.WarningTable, find(strcmp({W.code}, 'study_fixed')));
            tc.verifyEqual(currentTool(app), 'design.result');
            tc.verifyEqual(app.Highlighted, '');
            click(P.WarningTable, find(strcmp({W.code}, 'cs23_mtow')));
            tc.verifyEqual(currentTool(app), 'design.engine');
            tc.verifyEqual(app.Highlighted, 'MTOW_kg');
        end
    end
end

% ---------------------------------------------------------------- helpers

function P = show(tc, res)
% res shown on the page, as current.
P = tc.Page;
render(P, res, false);
end

function n = onPage(P, s)
% How many times the text s appears on the page: in its card and in its warnings.
c = warningRows(P);
n = numel(strfind(P.ResultCard.HTMLSource, s)) + sum(cellfun(@(t) numel(strfind(t, s)), c(:)));
end
