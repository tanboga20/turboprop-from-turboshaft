classdef WorkshopDocumentsTest < matlab.unittest.TestCase
%WORKSHOPDOCUMENTSTEST The report and the data of the pages of the CAD group.
%   The pages of the part plan and the part editor in a hidden window, with the design case
%   of M4 (designCase) and without a design.

    methods (Test)
        function testEveryPageGivesADocument(tc)
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            ctx = StubContext();
            ctx.Result = designCase('M4');
            for P = pages(tc, ctx, folder)
                what = P{1}.Id;
                tc.assertEqual(exportWhy(P{1}), '', what);
                B = document(P{1});
                tc.verifyWarningFree(@() gbd.report.doc.validate(B), what);
                tc.verifyEqual(B.title_tr, titleOf(what), what);
                for lang = {'tr', 'en'}
                    html = gbd.report.doc.html(B, lang{1});
                    tc.verifyEmpty(regexp(html, '<p class="error">(.*?)</p>', 'tokens', 'once'), [what ' ' lang{1}]);
                    html = regexprep(html, 'data:image[^"]*', '');      % a picture may spell anything
                    tc.verifyFalse(contains(html, 'NaN'), [what ' ' lang{1}]);
                end
                D = datasets(P{1});
                tc.verifyWarningFree(@() gbd.report.validateDataset(D), what);
                r = gbd.report.writeData(folder, D, 'en', 'Name', strrep(what, '.', '-'), 'Csv', false);
                [~, differ] = gbd.report.readData(r.file, 'en', D);
                tc.verifyEmpty(differ, what);
            end
            tc.verifyEmpty(ctx.Errors);
        end

        function testUnrunCatiaIsSaid(tc)
            % a parts list nothing was built for says so and holds no mass read back
            plan = gbd.cad.partPlan(designCase('M4'));
            [B, D] = gbd.report.pages.partsList(plan, [], 'cad.bom');
            checks = B.sections(strcmp({B.sections.id}, 'checks')).blocks;
            tc.verifyEqual(checks{1}.text_tr, gbd.ui.str('pagedoc_parts_not_built', 'tr'));
            T = D(1).T;
            tc.verifyEqual(height(T), numel(plan.parts) + numel(plan.layout.hardware));    % and the small parts
            [~, S] = gbd.cad.bom(plan, [], 'tr');
            tc.verifyEqual(sum(T.c7), S.cad_kg, 'RelTol', 1e-12);
        end

        function testChangedPartSaysWhatChanged(tc)
            plan = gbd.cad.partPlan(designCase('M4'));
            part = plan.parts(strcmp({plan.parts.id}, 'planet_pin'));
            E = gbd.cad.edit.fromPart(part);
            [B, D] = gbd.report.pages.partEdit(E, part, gbd.cad.edit.check(E, part));
            tc.verifySubstring(B.lead{1}.text_en, 'as designed');
            tc.verifyFalse(any(strcmp({D.id}, 'part_differences')));
            step = E.items(1);
            E.items(1).L = step.L + 2;
            [B, D] = gbd.report.pages.partEdit(E, part, gbd.cad.edit.check(E, part));
            tc.verifyFalse(contains(B.lead{1}.text_en, 'as designed'));
            T = D(strcmp({D.id}, 'part_differences')).T;
            tc.verifyEqual([T.c3(1), T.c4(1)], [step.L, step.L + 2], 'AbsTol', 1e-9);
        end

        function testWithoutADesignThePagesSayWhy(tc)
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            for P = pages(tc, StubContext(), folder)
                tc.verifyEqual(exportWhy(P{1}), 'page_export_no_design', P{1}.Id);
                tc.verifyEmpty(document(P{1}), P{1}.Id);
                tc.verifyEmpty(datasets(P{1}), P{1}.Id);
            end
        end
    end
end

function L = pages(tc, ctx, folder)
O = struct('probe', @(o) struct('state', 'not_running', 'version', '', 'msg_tr', '-', 'msg_en', '-', ...
    'action_tr', '', 'action_en', ''), 'staging', fullfile(folder, 'ara'));
L = {gbd.tools.cad.PartsPage(panelOf(tc), ctx, O), gbd.tools.cad.BomPage(panelOf(tc), ctx), ...
    gbd.tools.cad.NumberingPage(panelOf(tc), ctx), gbd.tools.cad.EditPage(panelOf(tc), ctx)};
end

function t = titleOf(id)
C = gbd.tools.catalog('All');
t = C(strcmp({C.id}, id)).title_tr;
end

function p = panelOf(tc)
f = uifigure('Visible', 'off', 'Position', [50 50 1200 760]);
tc.addTeardown(@() delete(f));
p = uipanel(uigridlayout(f, [1 1], 'Padding', [0 0 0 0]), 'BorderType', 'none');
end
