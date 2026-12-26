classdef LongSessionTest < matlab.unittest.TestCase
%LONGSESSIONTEST The window after hours of work: every page opened, and what the user does then.
%   A window of MATLAB draws slower with every component in it, those of hidden pages too:
%   with every page of the app in it a drawnow never came back, and Hesapla waited for ever.
%   The window therefore holds the pages opened last and takes the others out
%   (GearboxDesigner, trimPages). testEveryPageThenTheWorkGoesOn is a user's long session
%   in a visible window, each step within its time and the number of components in the
%   window within its bound: a window that fills up again fails here at the page that
%   passes the bound, before it is so full that nothing comes back. It writes the memory of
%   MATLAB's browser processes. testPageOutOfTheWindowKeepsItsWork: what a page holds
%   comes back with it.

    properties (Constant)
        PARTS = 1500            % components in the window: the shell (about 110), the pages kept
                                % (800) and one large page; the fault began to show at 1200
        PAGE_S = 600            % seconds a page may take to open: only one that hangs needs them (6 to 80 s measured)
        STEP_S = 1200           % seconds of a run shown, a project opened, a language switch
    end

    methods (TestMethodSetup)
        function closeWindows(tc)
            tc.addTeardown(@() delete(findall(groot, 'Type', 'figure')));
        end
    end

    methods (Test)
        function testEveryPageThenTheWorkGoesOn(tc)
            app = openStudy(tc, 'on');
            fprintf('\nMATLAB''s browser at the start: %s\n', browserMemory());
            for e = gbd.tools.catalog()
                step(e.id, @() openTool(app, e.id), tc.PAGE_S);
                tc.assertLessThan(numel(findall(app.UIFigure)), tc.PARTS, e.id);
            end
            tc.verifyEqual(builtTools(app), {gbd.tools.catalog().id});
            fprintf('MATLAB''s browser with every page opened: %s\n', browserMemory());
            step('compute 2', @() compute(app), tc.STEP_S);
            step('compute 3', @() compute(app), tc.STEP_S);
            folder = tempname;
            mkdir(folder);
            tc.addTeardown(@() rmdir(folder, 's'));
            saved = saveProject(app, fullfile(folder, 'session'));
            step('project', @() openProject(app, saved), tc.STEP_S);
            step('language', @() setLanguage(app, 'en'), tc.STEP_S);
            step('compute 4', @() compute(app), tc.STEP_S);
            step('design.engine again', @() openTool(app, 'design.engine'), tc.PAGE_S);
            fprintf('MATLAB''s browser at the end: %s\n', browserMemory());
            tc.verifyTrue(~isempty(app.Result) && app.Result.ok);
            tc.verifyEmpty(app.LastError);

            function step(name, act, limit)
                % one step with everything drawn after it; a step that waits names itself
                slow = timer('StartDelay', limit, 'TimerFcn', @(~, ~) ...
                    fprintf('LongSessionTest: "%s" waits longer than %d s\n', name, limit));
                stopIt = onCleanup(@() endTimer(slow));
                start(slow);
                t = tic;
                act();
                drawnow;
                tc.assertLessThan(toc(t), limit, name);
            end
        end

        function testPageOutOfTheWindowKeepsItsWork(tc)
            % an input typed, a result and the drawing chosen in its tabs; other pages opened
            % until the panel is out of the window; the language switched while it is out
            app = openStudy(tc, 'off');
            openTool(app, 'calc.lube');
            P = toolPage(app, 'calc.lube');
            setInput(P, 'dT_K', 25);
            compute(P);
            out = toolResult(app, 'calc.lube');
            tc.assertNotEmpty(out);
            in = toolInputs(app, 'calc.lube');
            tc.verifyEqual(in.dT_K, 25);
            tabs = findall(P.Root, 'Type', 'uitabgroup');
            tc.assertGreaterThan(numel(tabs.Children), 1);
            tab = tabs.Children(2);
            tabs.SelectedTab = tab;
            for lang = {'tr', 'en'}
                for id = {'calc.gearpair', 'calc.planetary', 'calc.bearing', 'calc.shafthub', 'calc.stack'}
                    openTool(app, id{1});
                end
                last = toolPage(app, id{1});
                tc.assertEmpty(P.Root.Parent);                  % out of the window
                tc.verifyNotEmpty(last.Root.Parent);
                if strcmp(lang{1}, 'tr')
                    tc.verifySameHandle(tabs.SelectedTab, tab);
                else
                    setLanguage(app, 'en');                     % draws the tabs again
                end
                tc.verifyEqual(P.Buttons.compute.Text, gbd.ui.str('page_compute', lang{1}));
                openTool(app, 'calc.lube');
                tc.verifySameHandle(toolPage(app, 'calc.lube'), P);
                tc.verifySameHandle(P.Root.Parent, last.Root.Parent);
                tc.verifyEqual([P.Root.Layout.Row, P.Root.Layout.Column], [1 1]);
                tc.verifyEqual(P.Root.Parent.RowHeight, {'1x'});
                tc.verifyEqual(char(P.Root.Visible), 'on');
                tc.verifyEqual(toolInputs(app, 'calc.lube'), in);
                tc.verifyEqual(toolResult(app, 'calc.lube').headline, out.headline);
            end
            % the pages outside go with the window
            openTool(app, 'design.engine');
            pages = cellfun(@(id) toolPage(app, id), builtTools(app), 'UniformOutput', false);
            tc.assertTrue(any(cellfun(@(Q) isempty(Q.Root.Parent), pages)));
            delete(app.UIFigure);
            tc.verifyFalse(any(cellfun(@isvalid, pages)));
            delete(app);
        end
    end
end

function app = openStudy(tc, visible)
% A window with the study entered and its result shown; a run gives the kept result.
res = designCase('M1');
app = GearboxDesigner('Visible', visible);
tc.addTeardown(@delete, app);
app.RunFcn = @(varargin) res;
enterStudy(app);
compute(app);
drawnow;
end

function endTimer(t)
stop(t);
delete(t);
end

function text = browserMemory()
% The memory of each process of MATLAB's browser, the largest first.
[~, out] = system('tasklist /FI "IMAGENAME eq MATLABWindow.exe" /FO CSV /NH');
rows = regexp(out, '"([^"]*)"\s*(?:\r?\n|$)', 'tokens');
MB = cellfun(@(r) str2double(regexprep(r{1}, '\D', '')) / 1024, rows);
text = sprintf('%.0f MB ', sort(MB(~isnan(MB)), 'descend'));
end
