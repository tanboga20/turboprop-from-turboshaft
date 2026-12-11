classdef DesignResultTest < matlab.unittest.TestCase
%DESIGNRESULTTEST The warnings and the coverage under the card of the Design result page.
%   One hidden window with the study entered, shared by the tests, shows a result through
%   its RunFcn: the study (designCase('M1')), the study with MTOW above the 8,618 kg of
%   CS 23 (its params changed, the window's field too) and the forced M4 case
%   (designCase('M4')), an experimental architecture. The page is reached with
%   toolPage(app, 'design.result'). The warnings come from gbd.report.designWarnings,
%   the coverage from data/design_coverage.csv (gbd.report.designCoverage).

    properties
        App         % the hidden window, shared by the tests
        Study       % the study's result
        M4          % the forced M4 case
        Mtow        % the study's MTOW_kg
    end

    methods (TestClassSetup)
        function openWindow(tc)
            tc.Study = designCase('M1');
            tc.M4 = designCase('M4');
            tc.Mtow = tc.Study.params.MTOW_kg;
            tc.App = GearboxDesigner('Visible', 'off');
            tc.addTeardown(@delete, tc.App);
            enterStudy(tc.App);
        end
    end

    methods (TestMethodSetup)
        function backToTheStudy(tc)
            setLanguage(tc.App, 'tr');
            setValue(tc.App, 'MTOW_kg', tc.Mtow);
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
            tc.verifyEqual(c(k, :), {gbd.ui.str('page_severity_info', 'tr'), ...
                gbd.ui.str('design_warn_study_fixed_study', 'tr'), W(k).action_tr, '—'});
            tc.verifySubstring(c{k, 3}, gbd.ui.str('tool_design_trace_title', 'tr'));
            % the bearings: NU 208 ECP 11,000 rpm and QJ208 17,500 rpm against
            % 22,000 rpm with the overspeed factor 1.1; DN 968,000 within 2,000,000
            b = find(strcmp(codes, 'bearing_speed'));
            tc.assertNumElements(b, 2);
            tc.verifyEqual(c(b, 1), repmat({gbd.ui.str('page_severity_warning', 'tr')}, 2, 1));
            tc.verifySubstring(c{b(1), 2}, 'NU 208 ECP');
            tc.verifySubstring(c{b(2), 2}, 'QJ208');
            tc.verifySubstring(c{b(1), 2}, '24.200');
            tc.verifySubstring(c{b(1), 2}, '11.000');
            tc.verifySubstring(c{b(2), 2}, '17.500');
            tc.verifySubstring(c{b(1), 2}, '968.000');
            tc.verifySubstring(c{b(1), 3}, 'Lynwander');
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
                "partial" "unsupported" "unsupported" "partial" "partial" "partial" "partial"]);
            tc.verifyFalse(any(contains([c(:); r(:)], '_')), 'no underscore on the page');
        end

        function testMtowAboveCs23WarnsOnItsField(tc)
            % MTOW_kg = 9000: the CS 23 warning on MTOW_kg, named by its label, with the
            % direction and the limit; a click on its row opens Engine and mission with
            % the field highlighted, a click on a row without a field does nothing
            app = tc.App;
            setValue(app, 'MTOW_kg', 9000);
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
            tc.verifySubstring(c{k, 3}, 'indirin');
            tc.verifyEqual(c{k, 4}, 'Azami kalkış kütlesi');
            j = find(strcmp({W.code}, 'study_fixed'));
            click(P.WarningTable, j);
            tc.verifyEqual(currentTool(app), 'design.result');
            tc.verifyEqual(app.Highlighted, '');
            click(P.WarningTable, k);
            tc.verifyEqual(currentTool(app), 'design.engine');
            tc.verifyEqual(app.Highlighted, 'MTOW_kg');
        end

        function testExperimentalArchitectureNamed(tc)
            % a forced architecture whose label is experimental: the warning on the
            % field architecture names it and the basis of its label; a click shows the
            % field; the case leaves the study, so the fixed assumptions say so
            tc.assertEqual(gbd.arch.label('M4').label, 'experimental');
            app = tc.App;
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
            tc.verifyEqual(c{k, 4}, 'Mimari');
            j = find(strcmp({W.code}, 'study_fixed'));
            tc.verifyEqual(c{j, 2}, gbd.ui.str('design_warn_study_fixed_differs', 'tr'));
            click(P.WarningTable, k);
            tc.verifyEqual(currentTool(app), 'design.engine');
            tc.verifyEqual(app.Highlighted, 'architecture');
        end

        function testWarningsFollowTheLanguage(tc)
            % in English: the English message and action, the numbers in the English
            % format, the English field label, coverage words and table headings
            app = tc.App;
            setValue(app, 'MTOW_kg', 9000);
            res = tc.Study;
            res.params.MTOW_kg = 9000;
            P = show(tc, res);
            setLanguage(app, 'en');
            W = gbd.report.designWarnings(res);
            k = find(strcmp({W.code}, 'cs23_mtow'));
            c = warningRows(P);
            tc.verifyEqual(c{k, 1}, gbd.ui.str('page_severity_warning', 'en'));
            tc.verifyEqual(c{k, 2}, sprintf(gbd.ui.str('note_study_mtow', 'en'), '9,000'));
            tc.verifySubstring(c{k, 3}, '8,618');
            tc.verifySubstring(c{k, 3}, 'Decrease');
            tc.verifyEqual(c{k, 4}, 'Maximum take-off mass');
            b = find(strcmp({W.code}, 'bearing_speed'), 1);
            tc.verifySubstring(c{b, 2}, '24,200');
            tc.verifyEqual(P.WarningTable.Table.ColumnName{3}, gbd.ui.str('page_col_action', 'en'));
            r = coverageRows(P);
            K = gbd.report.designCoverage();
            tc.verifyEqual(r(:, 1), {K.item_en}');
            tc.verifyEqual(r(:, 3), {K.reason_en}');
            tc.verifyEqual(r{1, 2}, gbd.ui.str('page_coverage_supported', 'en'));
            tc.verifyEqual(P.CoverageTable.Table.ColumnName{1}, gbd.ui.str('page_col_item', 'en'));
        end

        function testNoResultAndAFailedRun(tc)
            % before a run no warning; a run without a design: its message as an error
            % without a field
            tc.verifyEmpty(gbd.report.designWarnings([]));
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
    end
end

% ---------------------------------------------------------------- helpers

function P = show(tc, res)
% res shown in the window (a run that returns it), the Design result page open.
app = tc.App;
app.RunFcn = @(~) res;
openTool(app, 'design.result');
compute(app);
P = toolPage(app, 'design.result');
end
