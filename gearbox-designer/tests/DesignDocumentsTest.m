classdef DesignDocumentsTest < matlab.unittest.TestCase
%DESIGNDOCUMENTSTEST The report and the data of every page of the design group.
%   Each page is built in a hidden window with the design case of M4 (designCase) and asked
%   for its document and its data sets, as the buttons of the window do. The sensitivity and
%   the history are made here, the validation and the stored T700 results are the app's own.

    properties
        Ctx
    end

    methods (TestMethodSetup)
        function design(tc)
            tc.Ctx = EngineStubContext();
            tc.Ctx.Result = designCase('M4');
        end
    end

    methods (Test)
        function testEveryDesignPageGivesADocument(tc)
            for P = pages(tc)
                what = P{1}.Id;
                tc.assertEqual(exportWhy(P{1}), '', what);
                B = document(P{1});
                tc.verifyWarningFree(@() gbd.report.doc.validate(B), what);
                for lang = {'tr', 'en'}
                    html = gbd.report.doc.html(B, lang{1});
                    hit = regexp(html, '<p class="error">(.*?)</p>', 'tokens', 'once');
                    tc.verifyEmpty(hit, [what ' ' lang{1}]);
                    html = regexprep(html, 'data:image[^"]*', '');      % a picture may spell anything
                    tc.verifyFalse(contains(html, 'NaN'), [what ' ' lang{1}]);
                    tc.verifyMatches(B.lead{1}.(['text_' lang{1}]), '[.:]$', [what ': the answer is a sentence']);
                end
            end
        end

        function testDatasetsOfEveryPage(tc)
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            for P = pages(tc)
                D = datasets(P{1});
                tc.assertNotEmpty(D, P{1}.Id);
                tc.verifyWarningFree(@() gbd.report.validateDataset(D), P{1}.Id);
                r = gbd.report.writeData(folder, D, 'tr', 'Name', strrep(P{1}.Id, '.', '-'), 'Csv', false);
                [~, differ] = gbd.report.readData(r.file, 'tr', D);
                tc.verifyEmpty(differ, P{1}.Id);
            end
        end

        function testTraceGuideIsNotLost(tc)
            % every part of the guide of every step stands in the report
            res = tc.Ctx.Result;
            B = gbd.report.pages.trace(res);
            method = B.sections(strcmp({B.sections.id}, 'method')).blocks;
            ids = strjoin(regexptranslate('escape', {res.trace.id}), '|');
            for lang = {'tr', 'en'}
                said = {};
                for b = method
                    for f = intersect(fieldnames(b{1}), {['text_' lang{1}], ['items_' lang{1}]}).'
                        said = [said, cellstr(b{1}.(f{1}))]; %#ok<AGROW>
                    end
                end
                said = regexprep(strjoin(said, ' '), '\s+', '');
                for e = reshape(res.trace, 1, [])
                    G = e.(['guide_' lang{1}]);
                    for f = fieldnames(G).'
                        for t = G.(f{1})
                            if strcmp(f{1}, 'next')              % steps by their titles, without ids
                                t = regexprep(t, ['(?<![\w.])(?:' ids ')(?:(?:, | ve | and )(?:' ids '))* \(([^()]*)\)'], '$1'); %#ok<FXSET>
                            end
                            tc.verifySubstring(said, regexprep(t{1}, '\s+', ''), [e.id ' ' f{1}]);
                        end
                    end
                end
            end
        end

        function testStaleResultIsRefused(tc)
            P = gbd.tools.design.ResultPage(panelOf(tc), tc.Ctx);
            tc.Ctx.Stale = true;
            tc.verifyEqual(exportWhy(P), 'page_export_stale');
            tc.verifyEmpty(document(P));
            tc.verifyEmpty(datasets(P));
            r = gbd.tools.writePage(P, tc.Ctx, 'pdf', 'never.pdf');
            tc.verifyFalse(r.ok);
            tc.verifyEqual(r.text('tr'), gbd.ui.str('page_export_stale', 'tr'));
            tc.Ctx.Result = [];
            tc.verifyEqual(exportWhy(P), 'page_export_no_design');
        end
    end

    methods
        function L = pages(tc)
            % A page of each tool of the group, with something to show.
            ctx = tc.Ctx;
            res = ctx.Result;
            ctx.setToolResult('design.sensitivity', gbd.sens.run(res, {'SH_min', 'thrust_N'}, ...
                struct('RunFcn', @(r) heavier(res, r))));
            t = gbd.tools.design.HistoryPage(panelOf(tc), ctx);
            H = struct('no', 1, 'time', 740000, 'id', 'a', 'inputs', struct('values', res.params, 'sources', res.sources), ...
                'summary', struct('ok', true, 'arch', 'M4', 'mode', 'forced', 'mass', gbd.arch.massOf(res.R.best)), 'result', {[]});
            show(t, H, false, false);
            f = gbd.tools.design.FeaPage(panelOf(tc), ctx);
            chooseEngine(f, f.EngineList.ItemsData{2});         % a gearbox with results
            L = {gbd.tools.design.EnginePage(panelOf(tc), ctx), gbd.tools.design.ArchPage(panelOf(tc), ctx), ...
                gbd.tools.design.ResultPage(panelOf(tc), ctx), gbd.tools.design.ViewPage(panelOf(tc), ctx), ...
                gbd.tools.design.TracePage(panelOf(tc), ctx), gbd.tools.design.ValidationPage(panelOf(tc), ctx), ...
                gbd.tools.design.SensitivityPage(panelOf(tc), ctx), t, f};
        end
    end
end

function res = heavier(res, reg)
% The design again with a mass that follows the two inputs changed.
v = toStruct(reg);
res.R.best.mass.drawn = gbd.arch.massOf(res.R.best) * (v.SH_min / res.params.SH_min) ^ 2 * (v.thrust_N / res.params.thrust_N);
res.R.best.key.mass = gbd.arch.massOf(res.R.best);
res.params = v;
end

function p = panelOf(tc)
f = uifigure('Visible', 'off', 'Position', [50 50 1200 760]);
tc.addTeardown(@() delete(f));
p = uipanel(uigridlayout(f, [1 1], 'Padding', [0 0 0 0]), 'BorderType', 'none');
end
