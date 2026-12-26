classdef UnopenedPagesTest < matlab.unittest.TestCase
%UNOPENEDPAGESTEST What the window writes and finds does not wait for a page.
%   A page of the design result is built when it is opened (GearboxDesigner, RESULT_PAGES).
%   These tests calculate the study engine in a window, let it write its report, its other
%   files and its workbook and search in it while only the design result is open, then open
%   every page of the result and do the same again: nothing may be new.

    properties
        App             % the window, the study engine calculated, only the design result opened
        Before          % what it wrote before any other page of the result was opened (written)
    end

    properties (Constant)
        OTHERS = {'design.arch', 'design.view', 'design.trace'}
    end

    methods (TestClassSetup)
        function calculate(tc)
            app = GearboxDesigner('Visible', 'off');
            tc.addTeardown(@delete, app);
            app.RunFcn = @cachedRun;
            enterStudy(app);
            compute(app);
            tc.assertTrue(~isempty(app.Result) && app.Result.ok, app.StatusLabel.Text);
            tc.App = app;
            tc.Before = written(tc, app);
            tc.assertEmpty(intersect(builtTools(app), tc.OTHERS), 'a page was built that nobody opened');
        end
    end

    methods (Test)
        function testReport(tc)
            % the report holds every step of the trace and the row of every arrangement
            res = tc.App.Result;
            html = tc.Before.report;
            for e = reshape(res.trace, 1, [])
                tc.verifySubstring(html, gbd.ui.prose(e.title_tr, 'html'), e.id);
            end
            t = gbd.ui.architectureRows(res, 'tr');
            for k = 1:height(t)
                tc.verifySubstring(html, char(t.code(k)));
            end
            tc.verifyEqual(afterAll(tc).report, html);
        end

        function testOtherFiles(tc)
            % the script, the figures and every sheet of the workbook
            a = tc.Before;
            tc.verifyNotEmpty(a.script);
            tc.verifyNotEmpty(a.figures);
            tc.verifyNotEmpty(a.sheets);
            b = afterAll(tc);
            tc.verifyEqual(b.script, a.script);
            tc.verifyEqual(b.figures, a.figures);
            tc.verifyEqual(b.sheets, a.sheets);
            for k = 1:numel(a.cells)
                tc.verifyTrue(isequaln(b.cells{k}, a.cells{k}), a.sheets{k});
            end
        end

        function testSearch(tc)
            % the search finds each page of the result by its title and its other words
            % before it was opened, and the page chosen shows the result
            app = GearboxDesigner('Visible', 'off');
            tc.addTeardown(@delete, app);
            app.RunFcn = @cachedRun;
            enterStudy(app);
            compute(app);
            T = gbd.tools.catalog();
            found = hits(app, T);
            for id = tc.OTHERS
                e = T(strcmp({T.id}, id{1}));
                for lang = {'tr', 'en'}
                    setLanguage(app, lang{1});
                    tc.verifyTrue(ismember(id{1}, searchTools(app, e.(['title_' lang{1}]))), id{1});
                    for word = reshape(cellstr(e.(['keywords_' lang{1}])), 1, [])
                        tc.verifyTrue(ismember(id{1}, searchTools(app, word{1})), [id{1} ': ' word{1}]);
                    end
                end
            end
            tc.verifyEmpty(intersect(builtTools(app), tc.OTHERS));
            cellfun(@(id) openTool(app, id), tc.OTHERS);
            tc.verifyEqual(height(architectureTable(app)), height(gbd.ui.architectureRows(app.Result, 'en')));
            tc.verifyNotEmpty(findobj(app.ViewAxes, 'Type', 'surface'));
            tc.verifyEqual(traceNodeCount(app), numel(app.Result.trace));
            tc.verifyEmpty(app.LastError);
            tc.verifyEqual(hits(app, T), found);
        end
    end

    methods
        function b = afterAll(tc)
            % What the window writes once every page of the result was opened.
            cellfun(@(id) openTool(tc.App, id), tc.OTHERS);
            tc.assertEmpty(setdiff(tc.OTHERS, builtTools(tc.App)));
            b = written(tc, tc.App);
        end
    end
end

function w = written(tc, app)
% What the window writes: the text of the report and of the script, the names of the figures,
% the sheets of the workbook and their cells. The time of day a file names is taken out.
f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
timeless = @(s) regexprep(s, '\d\d[:.]\d\d([:.]\d\d)?(?!\d)', '');
w.report = timeless(fileread(exportReport(app, f.Folder)));
w.script = timeless(fileread(exportScript(app, f.Folder)));
[~, names, ends] = cellfun(@fileparts, cellstr(exportFigures(app, f.Folder)), 'UniformOutput', false);
w.figures = strcat(names, ends);
book = gbd.report.writeWorkbook(fullfile(f.Folder, 'book.xlsx'), designResult(app), [], 'tr');
w.sheets = cellstr(sheetnames(book));
w.cells = cellfun(@(s) readcell(book, 'Sheet', s), w.sheets, 'UniformOutput', false);
end

function h = hits(app, T)
% What the search finds for the title of every tool, in both languages.
h = {};
for lang = {'tr', 'en'}
    setLanguage(app, lang{1});
    h = [h, cellfun(@(t) searchTools(app, t), {T.(['title_' lang{1}])}, 'UniformOutput', false)]; %#ok<AGROW>
end
end
