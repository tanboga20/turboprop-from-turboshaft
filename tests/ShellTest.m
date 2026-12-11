classdef ShellTest < matlab.unittest.TestCase
%SHELLTEST The shell of the app window (GearboxDesigner): the tools of the catalog in a
%   menu grouped as the catalog groups them, one page shown at a time under its title
%   and summary, the engine page first and the design result after a run started
%   there, the menu collapsed with Ctrl+B or its button, the Ctrl+K search over the
%   titles, summaries and keywords in the language of the interface (case and the
%   dotted and dotless i of Turkish folded; only a click on a line, or Enter on a line
%   chosen while the search shows, opens a tool; Esc, Ctrl+K or the search button again
%   closes it, the line chosen cleared, and changes nothing else), the pages told when
%   they are shown, relabelled or the design changes, the pages of the design result
%   built at their first opening or at the first result, the mouse of the 3-D view
%   reaching its page only while its tool is open, the status bar with the state of the
%   job (a result shown from the history with its own time) and the slots other tools
%   fill, the stale marks on the menu and the page title, the context API the pages
%   reach the window by, and a calculator page built at its first opening from the
%   menu. Each test opens its own hidden window.

    properties (Constant)
        % the pages of the inputs, the history, the FEA and the outputs
        HOSTED = {'design.engine', 'design.history', 'design.fea', 'reports.report', 'reports.script'}
        % the pages that show the design result, built at their first opening or result
        RESULT = {'design.arch', 'design.result', 'design.view', 'design.trace'}
        % the tools whose page shows a result of the design: marked when it is stale
        STALE = {'design.arch', 'design.result', 'design.view', 'design.trace', 'reports.report', ...
            'reports.excel', 'reports.script'}
    end

    methods (Test)
        function testMenuListsTheCatalogByGroup(tc)
            app = openShell(tc);
            T = gbd.tools.catalog();
            order = {'design', 'calc', 'cad', 'production', 'reports'};
            groups = app.Menu.Children;
            tc.verifyEqual({groups.NodeData}, order(ismember(order, {T.group})));
            tc.verifyFalse(any(ismember({'cad', 'production'}, {groups.NodeData})));
            tc.verifyTrue(all(ismember({'design', 'reports'}, {groups.NodeData})));
            for lang = {'tr', 'en'}
                setLanguage(app, lang{1});
                for g = reshape(groups, 1, [])
                    tc.verifyEqual(g.Text, gbd.ui.str(['group_' g.NodeData], lang{1}));
                    tools = g.Children;
                    mine = T(strcmp({T.group}, g.NodeData));
                    tc.verifyEqual({tools.NodeData}, toolIds(app, g.NodeData));
                    tc.verifyEqual(toolIds(app, g.NodeData), {mine.id});
                    tc.verifyEqual({tools.Text}, {mine.(['title_' lang{1}])}, lang{1});
                end
            end
        end

        function testOpeningAToolShowsOnlyItsPage(tc)
            app = openShell(tc);
            openTool(app, 'design.trace');
            tc.verifyEqual(currentTool(app), 'design.trace');
            for id = builtTools(app)
                tc.verifyEqual(char(pageRoot(app, id{1}).Visible), onOff(strcmp(id{1}, 'design.trace')), id{1});
            end
            tc.verifyEqual(app.Menu.SelectedNodes.NodeData, 'design.trace');
            e = entryOf(gbd.tools.catalog(), 'design.trace');
            tc.verifySubstring(app.PageTitle.Text, gbd.ui.esc(e.title_tr));
            tc.verifySubstring(app.PageTitle.Text, gbd.ui.esc(e.summary_tr));
            tc.verifyEqual(toolTitle(app, 'design.trace'), e.title_tr);
            % an unknown tool: an error, the open tool stays
            tc.verifyError(@() openTool(app, 'design.none'), 'gbd:shell:tool');
            tc.verifyError(@() toolTitle(app, 'design.none'), 'gbd:shell:tool');
            tc.verifyEqual(currentTool(app), 'design.trace');
            % a click on a tool of the menu opens it; a click on a group keeps the tool
            click(app.Menu, menuNode(app, 'design.fea'));
            tc.verifyEqual(currentTool(app), 'design.fea');
            tc.verifyEqual(char(pageRoot(app, 'design.trace').Visible), 'off');
            tc.verifyEqual(char(pageRoot(app, 'design.fea').Visible), 'on');
            click(app.Menu, menuNode(app, 'design'));
            tc.verifyEqual(currentTool(app), 'design.fea');
            tc.verifyEqual(app.Menu.SelectedNodes.NodeData, 'design.fea');
            % the page title follows the language
            setLanguage(app, 'en');
            e = entryOf(gbd.tools.catalog(), 'design.fea');
            tc.verifySubstring(app.PageTitle.Text, gbd.ui.esc(e.title_en));
            tc.verifySubstring(app.PageTitle.Text, gbd.ui.esc(e.summary_en));
        end

        function testDefaultToolIsTheEngine(tc)
            app = openShell(tc);
            tc.verifyEqual(currentTool(app), 'design.engine');
            tc.verifyEqual(char(pageRoot(app, 'design.engine').Visible), 'on');
            tc.verifyEqual(app.Menu.SelectedNodes.NodeData, 'design.engine');
            % the page of the start tool alone is built with the window; the pages of the
            % inputs, the history, the FEA and the outputs each stand in its own
            % borderless panel in the one cell of the content area
            tc.verifyEqual(builtTools(app), {'design.engine'});
            cells = cellfun(@(id) pageRoot(app, id).Layout, tc.HOSTED, 'UniformOutput', false);
            tc.verifyTrue(all(cellfun(@(L) isequal([L.Row, L.Column], [1 1]), cells)));
            area = pageRoot(app, 'design.engine').Parent;
            tc.verifyEqual(area.RowHeight, {'1x'});
            tc.verifyEqual(area.ColumnWidth, {'1x'});
            for id = tc.HOSTED
                P = toolPage(app, id{1});
                tc.verifyTrue(isa(P, 'gbd.tools.Page'), id{1});
                tc.verifyEqual(P.Id, id{1});
                tc.verifyEqual(char(P.Root.BorderType), 'none', id{1});
            end
        end

        function testResultPagesBuiltAtTheFirstResultOrOpen(tc)
            % the four pages that show the design result are not built with the window:
            % one at its first opening, every one of them at the first result the window
            % shows; a first result that cannot be shown is not taken, and no result page
            % shows it, the error in red under Compute
            app = openShell(tc);
            result = tc.RESULT;
            tc.verifyEmpty(intersect(builtTools(app), result));               % not with the window
            openTool(app, 'design.trace');
            tc.verifyEqual(intersect(builtTools(app), result), {'design.trace'});
            tc.verifySubstring(app.TraceDetail.HTMLSource, gbd.ui.esc(gbd.ui.str('ui_trace_none', 'tr')));
            enterStudy(app);
            app.RunFcn = @(reg) undrawable(gbd.run(reg));                    % tests/undrawable.m
            compute(app);                                                    % the first result cannot be shown
            tc.verifyEqual(sort(intersect(builtTools(app), result)), sort(result));
            tc.verifyEmpty(app.Result);
            tc.verifyEmpty(app.TraceTree.Children);                          % no result page shows it
            tc.verifyEqual(height(summaryTable(app)), 0);
            tc.verifyEqual(height(architectureTable(app)), 0);
            tc.verifyEmpty(findobj(app.ViewAxes, 'Type', 'surface'));
            tc.verifySubstring(app.ResultCard.HTMLSource, gbd.ui.esc(gbd.ui.str('ui_card_none_title', 'tr')));
            tc.verifySubstring(app.StatusLabel.Text, 'notacommand');
            tc.verifyTrue(isRed(app.StatusLabel.FontColor));
        end

        function testViewHandlersIgnoreEventsOfAnotherTool(tc)
            % the window's mouse handlers reach the page of the 3-D view only: before it
            % is built they do nothing and build nothing; with a drawing shown and the
            % design result open, a press, a drag, a release, the wheel and a
            % double-click over the place of the axes leave its camera as it is; with the
            % 3-D view open, the same drag turns it
            app = openShell(tc);
            at = [600 400];
            for kind = {'normal', 'alt', 'open'}
                viewPress(app, at, kind{1});
                viewMove(app, at + [60 20]);
                viewRelease(app, at + [60 20]);
            end
            viewScroll(app, at, -1);
            resetView(app);
            tc.verifyFalse(ismember('design.view', builtTools(app)));
            tc.verifyEmpty(app.UIFigure.WindowButtonMotionFcn);
            enterStudy(app);
            setValue(app, 'architecture', 'auto');
            app.RunFcn = stubRun(struct('code', 'S1'));
            openTool(app, 'design.view');
            compute(app);
            tc.assertTrue(~isempty(app.Result) && app.Result.ok, app.StatusLabel.Text);
            drawnow;
            ax = app.ViewAxes;
            tc.assertNotEmpty(findobj(ax, 'Type', 'surface'));
            p = getpixelposition(ax, true);
            c = p(1:2) + p(3:4) / 2;
            before = cameraOf(ax);
            openTool(app, 'design.result');
            viewPress(app, c, 'normal');
            viewMove(app, c + [60 20]);
            viewRelease(app, c + [60 20]);
            viewPress(app, c, 'alt');
            viewMove(app, c + [30 30]);
            viewRelease(app, c + [30 30]);
            viewScroll(app, c, -1);
            viewPress(app, c, 'open');
            tc.verifyEqual(cameraOf(ax), before);
            tc.verifyEmpty(app.UIFigure.WindowButtonMotionFcn);
            openTool(app, 'design.view');
            viewPress(app, c, 'normal');
            viewMove(app, c + [60 20]);
            viewRelease(app, c + [60 20]);
            tc.verifyNotEqual(cameraOf(ax).position, before.position);
        end

        function testComparisonReasonHasRoom(tc)
            % the comparison of the architectures fills its page: in a window of 1440 x
            % 800 pixels (the default size on a large screen), whatever the screen, its
            % reason column keeps what its fixed columns leave, room for a reason to be
            % read
            app = openShell(tc);
            app.UIFigure.Position(3:4) = [1440 800];
            openTool(app, 'design.arch');
            t = app.ArchitectureTable;
            widths = t.ColumnWidth;
            tc.assertEqual(widths{end}, 'auto');                                       % the reason
            fixed = sum([widths{cellfun(@isnumeric, widths)}]);
            room = @() getpixelposition(t, true) * [0; 0; 1; 0] - fixed;
            wait = tic;                                 % the layout of a hidden window
            while room() <= 240 && toc(wait) < 30       % comes late
                drawnow;
                pause(0.2);
            end
            tc.verifyGreaterThan(room(), 240);
        end

        function testRunFromTheEngineOpensTheResult(tc)
            app = openShell(tc);
            enterStudy(app);
            setValue(app, 'architecture', 'auto');
            app.RunFcn = stubRun(struct('code', 'S1'));
            compute(app);
            tc.assertTrue(~isempty(app.Result) && app.Result.ok, app.StatusLabel.Text);
            tc.verifyEqual(currentTool(app), 'design.result');
            tc.verifyEqual(char(pageRoot(app, 'design.result').Visible), 'on');
            % started from another tool: that tool stays open
            openTool(app, 'design.view');
            compute(app);
            tc.verifyEqual(app.RunCount, 2);
            tc.verifyEqual(currentTool(app), 'design.view');
            % a failed run from the engine: the engine stays open
            openTool(app, 'design.engine');
            app.RunFcn = stubRun(struct('code', 'S1', 'fail', 'noset'));
            compute(app);
            tc.assertFalse(app.Result.ok);
            tc.verifyEqual(currentTool(app), 'design.engine');
            app.RunFcn = @failingRun;                                  % so does an unexpected error
            compute(app);
            tc.verifyEqual(app.RunCount, 4);
            tc.verifyEqual(currentTool(app), 'design.engine');
        end

        function testCtrlBCollapsesAndExpandsTheMenu(tc)
            app = openShell(tc);
            body = app.Menu.Parent.Parent;
            tc.verifyEqual(body.ColumnWidth{1}, 260);
            tc.verifyFalse(isMenuCollapsed(app));
            shortcut(app, 'ctrl+b');
            tc.verifyEqual(body.ColumnWidth{1}, 0);
            tc.verifyTrue(isMenuCollapsed(app));
            shortcut(app, 'ctrl+b');
            tc.verifyEqual(body.ColumnWidth{1}, 260);
            tc.verifyFalse(isMenuCollapsed(app));
            % the menu button of the title bar does the same
            press(app.MenuButton);
            tc.verifyEqual(body.ColumnWidth{1}, 0);
            tc.verifyTrue(isMenuCollapsed(app));
            press(app.MenuButton);
            tc.verifyEqual(body.ColumnWidth{1}, 260);
            % the keys reach the shortcuts through the window's key handler
            fig = app.UIFigure;
            fig.WindowKeyPressFcn(fig, struct('Character', char(2), 'Modifier', {{'control'}}, 'Key', 'b'));
            tc.verifyTrue(isMenuCollapsed(app));
            fig.WindowKeyPressFcn(fig, struct('Character', 'b', 'Modifier', {{}}, 'Key', 'b'));
            tc.verifyTrue(isMenuCollapsed(app));                    % b alone is no shortcut
            fig.WindowKeyPressFcn(fig, struct('Character', char(2), 'Modifier', {{'control'}}, 'Key', 'b'));
            tc.verifyFalse(isMenuCollapsed(app));
            tc.verifyEqual(currentTool(app), 'design.engine');
        end

        function testSearchKeyFoldsTurkishI(tc)
            tc.verifyEqual(gbd.tools.searchKey('İZ Iı iİ'), 'iz ii ii');
            tc.verifyEqual(gbd.tools.searchKey(['i' char(775)]), 'i');                   % the combining dot dropped
            tc.verifyEqual(gbd.tools.searchKey("Geçmiş"), 'geçmiş');
            T = gbd.tools.catalog();
            tc.verifyEqual(gbd.tools.search(T, '', 'tr'), {T.id});                        % no text: every tool, in catalog order
            tc.verifyEqual(gbd.tools.search(T, '   ', 'en'), {T.id});
            ids = gbd.tools.search(T, 'hesap', 'tr');
            tc.verifyEqual(ids{1}, 'design.trace');                                       % a title's start first
            % the order: the start of a title, inside a title, then a summary or a
            % keyword, each in catalog order; a tool that matches nothing is left out
            S = struct('id', {'a', 'b', 'c', 'd', 'e', 'f'}, ...
                'title_tr', {'Mil yatakları', 'Kaymalı yatak', 'Dişli', 'Yatak', 'Cıvata', 'Rulman'}, ...
                'summary_tr', {'', '', 'Yatak yükü', '', 'Somun', ''}, ...
                'keywords_tr', {{'mil'}, {'burç'}, {'çark'}, {'ömür'}, {'tork'}, {'YATAK SEÇİCİ'}});
            tc.verifyEqual(gbd.tools.search(S, 'YATAK', 'tr'), {'d', 'a', 'b', 'c', 'f'});
            tc.verifyEqual(gbd.tools.search(S, 'seçici', 'tr'), {'f'});
            tc.verifyEqual(gbd.tools.search(S, 'kanat', 'tr'), cell(1, 0));
            % the English texts in English
            ids = gbd.tools.search(T, 'Trace', 'en');
            tc.verifyEqual(ids(1:2), {'design.trace', 'reports.report'});                % its title, the report's summary
            tc.verifyEmpty(gbd.tools.search(T, 'izi', 'en'));
        end

        function testCtrlKSearchFindsToolsInTheLanguage(tc)
            app = openShell(tc);
            for q = {'İZ', 'iz', 'IZ'}
                tc.verifyTrue(any(strcmp(searchTools(app, q{1}), 'design.trace')), q{1});
            end
            % the search shows in place of the menu, one line per tool found
            tc.verifyEqual(char(app.SearchField.Visible), 'on');
            tc.verifyEqual(char(app.SearchList.Visible), 'on');
            tc.verifyEqual(char(app.Menu.Visible), 'off');
            tc.verifyEqual(app.SearchField.Value, 'IZ');
            ids = searchTools(app, 'IZ');
            tc.verifyEqual(app.SearchList.ItemsData, ids);
            e = entryOf(gbd.tools.catalog(), 'design.trace');
            tc.verifyTrue(any(startsWith(app.SearchList.Items, e.title_tr)));
            shortcut(app, 'escape');
            tc.verifyEqual(currentTool(app), 'design.engine');                            % Esc changes nothing
            tc.verifyEqual(char(app.SearchField.Visible), 'off');
            tc.verifyEqual(char(app.Menu.Visible), 'on');
            setLanguage(app, 'en');
            ids = searchTools(app, 'trace');
            openSearchResult(app, find(strcmp(ids, 'design.trace')));
            tc.verifyEqual(currentTool(app), 'design.trace');
            tc.verifyEqual(char(app.SearchField.Visible), 'off');
            tc.verifyEqual(char(app.Menu.Visible), 'on');
            shortcut(app, 'ctrl+b');                                                      % a collapsed menu opens for the search, then collapses
            searchTools(app, 'geç'); tc.verifyFalse(isMenuCollapsed(app));
            shortcut(app, 'escape'); tc.verifyTrue(isMenuCollapsed(app));
            searchTools(app, 'geç'); shortcut(app, 'ctrl+k'); tc.verifyTrue(isMenuCollapsed(app));
            shortcut(app, 'ctrl+b');
            % Ctrl+K and the search button open an empty search and, pressed again, close
            % it changing nothing; nothing found says so
            setLanguage(app, 'tr');
            shortcut(app, 'ctrl+k');
            tc.verifyEqual(char(app.SearchField.Visible), 'on');
            tc.verifyEqual(app.SearchField.Value, '');
            tc.verifyEqual(app.SearchList.ItemsData, toolIdsOf(app));
            searchTools(app, 'geçmiş');
            shortcut(app, 'ctrl+k');
            tc.verifyEqual(currentTool(app), 'design.trace');
            tc.verifyEqual(char(app.SearchField.Visible), 'off');
            tc.verifyEqual(char(app.Menu.Visible), 'on');
            press(app.SearchButton);
            tc.verifyEqual(char(app.SearchField.Visible), 'on');
            tc.verifyEmpty(searchTools(app, 'kanat'));
            tc.verifyEqual(app.SearchList.Items, {gbd.ui.str('shell_search_none', 'tr')});
            tc.verifyEqual(char(app.SearchList.Enable), 'off');
            openSearchResult(app, 1);                                                     % nothing to open
            tc.verifyEqual(currentTool(app), 'design.trace');
            press(app.SearchButton);
            tc.verifyEqual(char(app.SearchField.Visible), 'off');
            tc.verifyEqual(char(app.Menu.Visible), 'on');
            tc.verifyEqual(currentTool(app), 'design.trace');
        end

        function testSearchOpensAToolOnlyWhenAsked(tc)
            % typing and a change of the field (Enter, or the focus leaving it) only fill
            % the list; a click on a line opens its tool, a click beside the lines
            % nothing; Enter opens the line chosen in the list, nothing when none is
            app = openShell(tc);
            T = gbd.tools.catalog();
            searchTools(app, 'geç');
            f = app.SearchField;
            f.ValueChangingFcn(f, struct('Value', 'geçmiş'));                             % a key typed
            tc.verifyEqual(app.SearchList.ItemsData, gbd.tools.search(T, 'geçmiş', 'tr'));
            f.ValueChangedFcn(f, struct('Value', 'sonuç'));                               % Enter, or the focus gone
            ids = gbd.tools.search(T, 'sonuç', 'tr');
            tc.verifyEqual(app.SearchList.ItemsData, ids);
            tc.verifyEqual(currentTool(app), 'design.engine');
            tc.verifyEqual(char(app.SearchList.Visible), 'on');                           % still searching
            shortcut(app, 'return');                                                      % no line chosen
            tc.verifyEqual(currentTool(app), 'design.engine');
            tc.verifyEqual(char(app.SearchList.Visible), 'on');
            list = app.SearchList;
            k = find(strcmp(ids, 'design.fea'));
            tc.assertGreaterThan(k, 1);
            list.ClickedFcn(list, clickOn([]));                                           % beside the lines
            tc.verifyEqual(currentTool(app), 'design.engine');
            list.ClickedFcn(list, clickOn(k));
            tc.verifyEqual(currentTool(app), 'design.fea');
            tc.verifyEqual(char(app.SearchList.Visible), 'off');
            tc.verifyEqual(char(app.Menu.Visible), 'on');
            % a line chosen with the arrow keys, then Enter
            ids = searchTools(app, 'sonuç');
            other = ids(~strcmp(ids, 'design.fea'));
            tc.assertNotEmpty(other);
            list.Value = other{end};
            shortcut(app, 'return');
            tc.verifyEqual(currentTool(app), other{end});
            tc.verifyEqual(char(app.SearchList.Visible), 'off');
            shortcut(app, 'return');                                                      % no search: nothing
            tc.verifyEqual(currentTool(app), other{end});
        end

        function testEnterOpensTheChosenLineOnlyWhileSearching(tc)
            % the window cannot tell where an Enter was typed: through its key handler
            % Enter opens the line chosen in the search's list only while the search
            % shows, and closing the search (Esc, Ctrl+K, its button, a tool opened)
            % clears the line chosen, so an Enter typed later in another field (an
            % engine input) opens nothing
            app = openShell(tc);
            fig = app.UIFigure;
            key = @(k, mods) fig.WindowKeyPressFcn(fig, struct('Character', '', 'Modifier', {mods}, 'Key', k));
            ids = searchTools(app, 'iz');
            tc.assertTrue(ismember('design.trace', ids));
            app.SearchList.Value = 'design.trace';                                       % chosen with the arrow keys
            key('escape', {});
            tc.verifyEmpty(app.SearchList.Value);
            key('return', {});                                                            % Enter in an engine field
            tc.verifyEqual(currentTool(app), 'design.engine');
            closers = {@() key('k', {'control'}), @() press(app.SearchButton), ...
                @() click(app.Menu, menuNode(app, 'design.history'))};
            for k = 1:numel(closers)
                searchTools(app, 'iz');
                app.SearchList.Value = 'design.trace';
                closers{k}();
                tc.verifyEqual(char(app.SearchList.Visible), 'off', sprintf('closer %d', k));
                tc.verifyEmpty(app.SearchList.Value, sprintf('closer %d', k));
                key('return', {});
                tc.verifyNotEqual(currentTool(app), 'design.trace', sprintf('closer %d', k));
            end
            % while the search shows, Enter through the key handler opens the line chosen
            searchTools(app, 'iz');
            app.SearchList.Value = 'design.trace';
            key('return', {});
            tc.verifyEqual(currentTool(app), 'design.trace');
            tc.verifyEqual(char(app.SearchList.Visible), 'off');
            tc.verifyEmpty(app.SearchList.Value);
        end

        function testStatusBarFollowsTheJob(tc)
            app = openShell(tc);
            tc.verifyEqual(app.StatusBar.Text, 'Hazır');
            enterStudy(app);
            setValue(app, 'architecture', 'auto');
            seen = containers.Map();
            C = stubCatalog(struct('code', 'S1'));
            app.RunFcn = @(reg, name, f) noteStatus(app, seen, f, @() gbd.run(reg, 'Catalog', C));
            app.ClockFcn = @() datetime(2026, 12, 8, 14, 32, 5);
            compute(app);
            tc.assertTrue(app.Result.ok, app.StatusLabel.Text);
            tc.verifySubstring(seen('text'), 'Hesaplanıyor');
            tc.verifySubstring(seen('text'), 'M2');
            tc.verifySubstring(seen('text'), '(2/3)');
            tc.verifyEqual(app.StatusBar.Text, 'Son sonuç: 14:32');
            tc.verifyFalse(isRed(app.StatusBar.FontColor));
            setLanguage(app, 'en');
            tc.verifyEqual(app.StatusBar.Text, 'Last result: 14:32');
            setLanguage(app, 'tr');
            % a failed run: red
            app.RunFcn = stubRun(struct('code', 'S1', 'fail', 'noset'));
            compute(app);
            tc.verifyEqual(app.StatusBar.Text, 'Son hesap başarısız');
            tc.verifyTrue(isRed(app.StatusBar.FontColor));
            app.RunFcn = @failingRun;
            app.ClockFcn = @() datetime(2026, 12, 8, 9, 5, 0);
            compute(app);
            tc.verifyEqual(app.StatusBar.Text, 'Son hesap başarısız');
            % a page's text holds until the next event of the job
            setStatus(app, 'Kopyalandı', 'ok');
            tc.verifyEqual(app.StatusBar.Text, 'Kopyalandı');
            tc.verifyEqual(app.StatusBar.FontColor, gbd.tools.Page.GREEN);
            setStatus(app, 'Bilgi', 'info');
            tc.verifyFalse(isRed(app.StatusBar.FontColor));
            app.RunFcn = stubRun(struct('code', 'S1'));
            compute(app);
            tc.verifyEqual(app.StatusBar.Text, 'Son sonuç: 09:05');
            % a reset that drops the result: ready again
            app.ConfirmFcn = @(varargin) varargin{5}{1};                                 % yes
            clearAll(app);
            tc.verifyEmpty(app.Result);
            tc.verifyEqual(app.StatusBar.Text, 'Hazır');
            tc.verifyFalse(isRed(app.StatusBar.FontColor));
            setStatus(app, 'Bilgi', 'info');
            loadInitialValues(app);
            tc.verifyEqual(app.StatusBar.Text, 'Hazır');
            setLanguage(app, 'en');
            tc.verifyEqual(app.StatusBar.Text, 'Ready');
            setLanguage(app, 'tr');
            % an unexpected error of a page: red, kept for the error report
            err = MException('stub:page', 'sayfa çizilemedi');
            reportError(app, err);
            tc.verifyEqual(app.LastError, err);
            tc.verifySubstring(app.StatusBar.Text, 'sayfa çizilemedi');
            tc.verifyTrue(isRed(app.StatusBar.FontColor));
        end

        function testOnlyTheStartToolIsBuiltAtStart(tc)
            % a hidden window builds the page of its start tool alone and opens within
            % 3 s (a window opened and closed first loads the classes); the other pages
            % are built at their first use and show what the window holds by then
            delete(GearboxDesigner('Visible', 'off'));
            t = tic;
            app = openShell(tc);
            seconds = toc(t);
            tc.verifyEqual(builtTools(app), {'design.engine'});
            tc.verifyLessThanOrEqual(seconds, 3, sprintf('the window opened in %.2f s', seconds));
            app.FolderFcn = @(start, title) 'C:\out';
            chooseOutputFolder(app);
            showOutputMessage(app, 'Yazıldı: a.xlsx', 'ok');
            tc.verifyEqual(builtTools(app), {'design.engine'});
            tc.verifyEqual(app.OutputFolderField.Value, 'C:\out');           % built now
            tc.verifyEqual(app.ScriptFolderField.Value, 'C:\out');
            tc.verifyEqual(app.OutputStatus.Text, 'Yazıldı: a.xlsx');
            tc.verifyEqual(app.OutputStatus.FontColor, gbd.tools.Page.GREEN);
            enterStudy(app);
            app.RunFcn = stubRun(struct('code', 'S1'));
            compute(app);
            tc.verifyFalse(ismember('design.history', builtTools(app)));
            tc.verifyEqual(height(historyTable(app)), 1);                    % built now
            tc.verifyEqual(char(app.HistoryClearButton.Enable), 'on');
            tc.verifyFalse(ismember('design.fea', builtTools(app)));
            tc.verifyEqual(feaNodeCount(app), height(gbd.fea.load().items) + 1);    % the study's engine
        end

        function testHistoryWrittenAtomically(tc)
            % the history file is written whole through a temporary file of its folder,
            % which goes: two runs leave the file with both and no temporary file
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            file = fullfile(folder, 'history.mat');
            app = openShell(tc, 'HistoryFile', file);
            enterStudy(app);
            app.RunFcn = stubRun(struct('code', 'S1'));
            compute(app);
            compute(app);
            tc.assertEqual(app.RunCount, 2);
            tc.verifyEmpty(dir(fullfile(folder, '*.tmp-*')));
            listed = dir(folder);
            tc.verifyEqual(setdiff({listed.name}, {'.', '..'}), {'history.mat'});
            [H, state] = gbd.history.read(file, Inf);
            tc.verifyEqual(state, 'read');
            tc.verifyNumElements(H, 2);
            tc.verifyEqual([H.no], [2 1]);
        end

        function testStatusBarGivesTheTimeOfAHistoryResult(tc)
            % a result shown from the history (a run of this session, not computed again)
            % gives the time of its own run in the status bar, not that of the last run,
            % in both languages; a run without a design shown from it gives the failure,
            % without a time
            app = openShell(tc);
            enterStudy(app);
            setValue(app, 'architecture', 'auto');
            later = datetime('now') + hours(5);                     % another hour than the runs'
            app.ClockFcn = @() later;
            app.RunFcn = stubRun(struct('code', 'S1'));
            compute(app);
            app.RunFcn = stubRun(struct('code', 'S1', 'fail', 'noset'));
            compute(app);
            app.RunFcn = stubRun(struct('code', 'S1'));
            compute(app);
            tc.assertNumElements(app.History, 3);
            tc.assertEqual(app.StatusBar.Text, sprintf(gbd.ui.str('shell_status_last', 'tr'), char(later, 'HH:mm')));
            showHistoryResult(app, 3);                              % the first run
            tc.assertTrue(~isempty(app.Result) && app.Result.ok, app.StatusLabel.Text);
            tc.verifyEqual(app.RunCount, 3);                        % shown, not computed again
            time = char(datetime(app.History(3).time, 'ConvertFrom', 'datenum'), 'HH:mm');
            tc.verifyEqual(app.StatusBar.Text, sprintf(gbd.ui.str('shell_status_last', 'tr'), time));
            tc.verifyFalse(isRed(app.StatusBar.FontColor));
            setLanguage(app, 'en');
            tc.verifyEqual(app.StatusBar.Text, sprintf(gbd.ui.str('shell_status_last', 'en'), time));
            setLanguage(app, 'tr');
            showHistoryResult(app, 2);                              % the run without a design
            tc.assertFalse(app.Result.ok);
            tc.verifyEqual(app.StatusBar.Text, gbd.ui.str('shell_status_failed', 'tr'));
            tc.verifyTrue(isRed(app.StatusBar.FontColor));
        end

        function testStatusSlots(tc)
            app = openShell(tc);
            calls = containers.Map({'n'}, {0});
            addStatusSlot(app, 'catia', 'Action', @() bump(calls));
            b = app.StatusSlots.catia;
            tc.verifyClass(b, 'matlab.ui.control.Button');
            tc.verifyEqual(char(b.Visible), 'on');
            tc.verifyEqual(b.Parent, app.StatusBar.Parent);
            setStatusSlot(app, 'catia', 'CATIA bağlı', 'ok', 'CATIA V5 açık');
            tc.verifyEqual(b.Text, 'CATIA bağlı');
            tc.verifyEqual(b.FontColor, gbd.tools.Page.GREEN);
            tc.verifyEqual(char(b.Tooltip), 'CATIA V5 açık');
            setStatusSlot(app, 'catia', 'CATIA yok', 'error', 'CATIA açılamadı');
            tc.verifyTrue(isRed(b.FontColor));
            press(b);
            tc.verifyEqual(calls('n'), 1);
            % a slot without an action is a label, after the first
            addStatusSlot(app, 'units');
            u = app.StatusSlots.units;
            tc.verifyClass(u, 'matlab.ui.control.Label');
            setStatusSlot(app, 'units', 'SI-mm', 'info', '');
            tc.verifyEqual(u.Text, 'SI-mm');
            tc.verifyGreaterThan(u.Layout.Column, b.Layout.Column);
            tc.verifyGreaterThan(b.Layout.Column, app.StatusBar.Layout.Column);
            % the same key twice, an unknown key
            tc.verifyError(@() addStatusSlot(app, 'catia'), 'gbd:shell:slot');
            tc.verifyError(@() setStatusSlot(app, 'none', 'x', 'info', ''), 'gbd:shell:slot');
            tc.verifyError(@() removeStatusSlot(app, 'none'), 'gbd:shell:slot');
            removeStatusSlot(app, 'catia');
            tc.verifyFalse(isvalid(b));
            tc.verifyEqual(fieldnames(app.StatusSlots), {'units'});
            grid = app.StatusBar.Parent;
            tc.verifyNumElements(grid.ColumnWidth, 2);
            tc.verifyEqual(u.Layout.Column, 2);
            tc.verifyError(@() setStatusSlot(app, 'catia', 'x', 'info', ''), 'gbd:shell:slot');
        end

        function testStaleMarksOnMenuAndPageTitle(tc)
            app = openShell(tc);
            enterStudy(app);
            setValue(app, 'architecture', 'auto');
            app.RunFcn = stubRun(struct('code', 'S1'));
            compute(app);
            tc.assertTrue(app.Result.ok, app.StatusLabel.Text);
            mark = gbd.ui.str('ui_stale_mark', 'tr');
            T = gbd.tools.catalog();
            ids = {T.id};
            tc.verifyFalse(any(contains(cellfun(@(id) toolTitle(app, id), ids, 'UniformOutput', false), mark)));
            tc.verifyFalse(contains(app.PageTitle.Text, mark));
            setValue(app, 'D_prop_m', 3.0);
            tc.assertTrue(resultsStale(app));
            for id = ids
                e = entryOf(T, id{1});
                if ismember(id{1}, tc.STALE)
                    tc.verifyEqual(toolTitle(app, id{1}), [e.title_tr ' ' mark], id{1});
                else
                    tc.verifyEqual(toolTitle(app, id{1}), e.title_tr, id{1});
                end
            end
            tc.verifyTrue(all(ismember({'design.engine', 'design.history', 'design.fea'}, ids)));
            tc.verifySubstring(app.PageTitle.Text, gbd.ui.esc(mark));                    % the result is open
            openTool(app, 'design.history');
            tc.verifyFalse(contains(app.PageTitle.Text, gbd.ui.esc(mark)));
            openTool(app, 'design.trace');
            tc.verifySubstring(app.PageTitle.Text, gbd.ui.esc(mark));
            setLanguage(app, 'en');
            tc.verifyEqual(toolTitle(app, 'design.view'), ...
                [entryOf(T, 'design.view').title_en ' ' gbd.ui.str('ui_stale_mark', 'en')]);
            tc.verifySubstring(app.PageTitle.Text, gbd.ui.esc(gbd.ui.str('ui_stale_mark', 'en')));
            setLanguage(app, 'tr');
            % back to the value of the run: stale until the next run, which clears it
            setValue(app, 'D_prop_m', 2.67);
            tc.verifySubstring(toolTitle(app, 'design.result'), mark);
            compute(app);
            tc.verifyFalse(any(contains(cellfun(@(id) toolTitle(app, id), ids, 'UniformOutput', false), mark)));
            tc.verifyFalse(contains(app.PageTitle.Text, gbd.ui.esc(mark)));
        end

        function testContextApiOfTheWindowMatchesTheStub(tc)
            M = ?GearboxDesigner;
            M = M.MethodList;
            for name = StubContext.API
                m = M(strcmp({M.Name}, name{1}));
                tc.verifyNotEmpty(m, name{1});
                if ~isempty(m)
                    tc.verifyEqual(m(1).Access, 'public', name{1});
                    tc.verifyFalse(m(1).Hidden, name{1});
                end
            end
        end

        function testContextApiActsThroughTheHooks(tc)
            app = openShell(tc);
            tc.verifyEqual(language(app), 'tr');
            tc.verifyEmpty(designResult(app));
            tc.verifyFalse(designStale(app));
            % a tool's inputs and result, [] before any
            tc.verifyEmpty(toolInputs(app, 'calc.any'));
            tc.verifyEmpty(toolResult(app, 'calc.any'));
            setToolInputs(app, 'calc.any', struct('d_mm', 60));
            setToolResult(app, 'calc.any', struct('summary_tr', 'x'));
            tc.verifyEqual(toolInputs(app, 'calc.any'), struct('d_mm', 60));
            tc.verifyEqual(toolResult(app, 'calc.any'), struct('summary_tr', 'x'));
            % the clipboard, the file dialogs, the confirmation and the PDF through the hooks
            seen = containers.Map();
            app.ClipboardFcn = @(text) note(seen, 'clip', text);
            copyText(app, 'a;b');
            tc.verifyEqual(seen('clip'), 'a;b');
            app.SaveFileFcn = @(filter, title, name) answerFile(seen, 'save', {filter, title, name}, 'stub.csv', 'C:\out');
            tc.verifyEqual(askSaveFile(app, '.csv', 'stub.csv'), fullfile('C:\out', 'stub.csv'));
            asked = seen('save');
            tc.verifyEqual(asked{1}, {'*.csv'});
            tc.verifyEqual(asked{3}, 'stub.csv');
            tc.verifyEqual(asked{2}, gbd.ui.str('shell_save_title', 'tr'));
            app.SaveFileFcn = @(varargin) deal(0, 0);                 % given up
            tc.verifyEqual(askSaveFile(app, '.csv', 'stub.csv'), '');
            app.OpenFileFcn = @(filter, title) answerFile(seen, 'open', {filter, title}, 'p.rgbproj.json', 'C:\in');
            tc.verifyEqual(askOpenFile(app, '.rgbproj.json'), fullfile('C:\in', 'p.rgbproj.json'));
            asked = seen('open');
            tc.verifyEqual(asked{1}, {'*.rgbproj.json'});
            tc.verifyEqual(asked{2}, gbd.ui.str('shell_open_title', 'tr'));
            app.OpenFileFcn = @(varargin) deal(0, 0);
            tc.verifyEqual(askOpenFile(app, '.csv'), '');
            app.ConfirmFcn = @(fig, text, title, varargin) confirmWith(seen, text, varargin);
            tc.verifyTrue(confirmAction(app, 'Sıfırlansın mı?', 'Sıfırla'));
            tc.verifyEqual(seen('confirm'), 'Sıfırlansın mı?');
            app.ConfirmFcn = @(varargin) gbd.ui.str('ui_cancel', 'tr');
            tc.verifyFalse(confirmAction(app, 'Sıfırlansın mı?', 'Sıfırla'));
            app.PdfFcn = @(html, pdf) deal(false, 'no_edge');
            [ok, why] = printPdf(app, 'a.html', 'a.pdf');
            tc.verifyFalse(ok);
            tc.verifyEqual(why, 'no_edge');
            % the shared output folder and message of the output pages
            tc.verifyEqual(outputFolder(app), '');
            app.FolderFcn = @(start, title) 'C:\out';
            tc.verifyEqual(chooseOutputFolder(app), 'C:\out');
            tc.verifyEqual(outputFolder(app), 'C:\out');
            tc.verifyEqual(app.OutputFolderField.Value, 'C:\out');
            tc.verifyEqual(app.ScriptFolderField.Value, 'C:\out');                     % the script's page too
            app.FolderFcn = @(start, title) 0;                        % given up: the folder stays
            tc.verifyEqual(chooseOutputFolder(app), '');
            tc.verifyEqual(outputFolder(app), 'C:\out');
            tc.verifyEqual(app.ScriptFolderField.Value, 'C:\out');
            showOutputMessage(app, 'Yazıldı: a.xlsx', 'ok');
            tc.verifyEqual(app.OutputStatus.Text, 'Yazıldı: a.xlsx');
            tc.verifyEqual(app.OutputStatus.FontColor, gbd.tools.Page.GREEN);
            showOutputMessage(app, 'Yazılamadı', 'error');
            tc.verifyTrue(isRed(app.OutputStatus.FontColor));
            % a tool opened, an input shown on the engine's page
            openTool(app, 'design.view');
            goToInput(app, 'D_prop_m');
            tc.verifyEqual(currentTool(app), 'design.engine');
            tc.verifyEqual(app.Highlighted, 'D_prop_m');
            setLanguage(app, 'en');
            tc.verifyEqual(language(app), 'en');
        end

        function testPagesHearTheShell(tc)
            % a page built from its catalog entry hears the shell: shown(P, true) when its
            % tool opens, shown(P, false) when another opens in its place, nothing when
            % its own opens again; relabel at a language switch; designChanged once when
            % a result arrives and once when it goes stale, not at a change that keeps it
            % stale nor before any result
            app = openShell(tc, 'Tools', [gbd.tools.catalog(), recordingEntry()]);
            openTool(app, 'calc.rec');
            P = toolPage(app, 'calc.rec');
            tc.assertClass(P, 'RecordingPage');
            tc.verifyEqual(P.Calls, {'shown:1'});
            P.Calls = {};
            openTool(app, 'calc.rec');
            tc.verifyEmpty(P.Calls);
            openTool(app, 'design.trace');
            tc.verifyEqual(P.Calls, {'shown:0'});
            P.Calls = {};
            setLanguage(app, 'en');
            tc.verifyEqual(P.Calls, {'relabel'});
            setLanguage(app, 'tr');
            P.Calls = {};
            enterStudy(app);
            setValue(app, 'architecture', 'auto');
            tc.verifyEmpty(P.Calls);                                                      % no result yet
            app.RunFcn = stubRun(struct('code', 'S1'));
            compute(app);
            tc.assertTrue(~isempty(app.Result) && app.Result.ok, app.StatusLabel.Text);
            tc.verifyEqual(P.Calls, {'designChanged'});
            P.Calls = {};
            setValue(app, 'D_prop_m', 3.0);                                               % stale
            tc.verifyEqual(P.Calls, {'designChanged'});
            P.Calls = {};
            setValue(app, 'D_prop_m', 3.1);                                               % stale still
            tc.verifyEmpty(P.Calls);
        end

        function testCalcPageOpensFromTheMenu(tc)
            T = gbd.tools.catalog();
            T = T(~strcmp({T.group}, 'calc'));                           % the stub alone in its group
            app = openShell(tc, 'Tools', [T, stubcalc.entry()]);
            groups = app.Menu.Children;
            calc = groups(strcmp({groups.NodeData}, 'calc'));
            tc.assertNumElements(calc, 1);
            tc.verifyEqual(calc.Text, 'Hesaplar');
            tc.verifyEqual({calc.Children.NodeData}, {'calc.stub'});
            tc.verifyEqual(toolIds(app, 'calc'), {'calc.stub'});
            tc.verifyLessThan(find(strcmp({groups.NodeData}, 'design')), find(strcmp({groups.NodeData}, 'calc')));
            tc.verifyLessThan(find(strcmp({groups.NodeData}, 'calc')), find(strcmp({groups.NodeData}, 'reports')));
            tc.verifyFalse(ismember('calc.stub', builtTools(app)));            % built at its first opening
            openTool(app, 'calc.stub');
            P = toolPage(app, 'calc.stub');
            tc.verifyClass(P, 'gbd.tools.CalcPage');
            tc.verifyEqual(P.Root, pageRoot(app, 'calc.stub'));
            tc.verifyEqual(char(P.Root.Visible), 'on');
            tc.verifySubstring(app.PageTitle.Text, 'Taslak mil');
            setInput(P, 'd_mm', 80);
            S = toolInputs(app, 'calc.stub');
            tc.verifyEqual(S.d_mm, 80);
            compute(P);
            tc.verifyNotEmpty(toolResult(app, 'calc.stub'));
            openTool(app, 'design.engine');
            tc.verifyEqual(char(P.Root.Visible), 'off');
            openTool(app, 'calc.stub');
            tc.verifySameHandle(toolPage(app, 'calc.stub'), P);
            tc.verifyEqual(nnz(strcmp(builtTools(app), 'calc.stub')), 1);
            tc.verifyNumElements(P.Root.Parent.Children, numel(builtTools(app)));
            % the page follows the language of the window
            setLanguage(app, 'en');
            tc.verifyEqual(P.Buttons.compute.Text, gbd.ui.str('page_compute', 'en'));
        end
    end
end

% ---------------------------------------------------------------- helpers

function app = openShell(tc, varargin)
% A hidden window, varargin as GearboxDesigner takes it, deleted after the test.
app = GearboxDesigner('Visible', 'off', varargin{:});
tc.addTeardown(@delete, app);
end

function e = entryOf(T, id)
e = T(strcmp({T.id}, id));
end

function n = menuNode(app, id)
% The node of the menu whose NodeData is id (a group or a tool).
nodes = findall(app.Menu, 'Type', 'uitreenode');
n = nodes(strcmp({nodes.NodeData}, id));
end

function click(tree, node)
% A click on node of tree, as a user does (its callback).
tree.SelectedNodes = node;
tree.SelectionChangedFcn(tree, struct('SelectedNodes', node));
end

function press(h)
h.ButtonPushedFcn(h, []);
end

function ids = toolIdsOf(app)
% The tools of the window in menu order, group by group.
ids = {};
for g = reshape(app.Menu.Children, 1, [])
    ids = [ids, toolIds(app, g.NodeData)]; %#ok<AGROW>
end
end

function f = stubRun(spec)
% A run over stand-in architectures (stubCatalog), with the window's progress function.
C = stubCatalog(spec);
f = @(reg, varargin) gbd.run(reg, 'Catalog', C, varargin{:});
end

function res = failingRun(~) %#ok<STOUT> it raises before any output
error('stub:boom', 'boom');
end

function res = noteStatus(app, seen, f, run)
% The window's progress function f called as for a third candidate of three, the
% status bar noted, then the run.
f('M2', 2, 3);
seen('text') = app.StatusBar.Text; %#ok<NASGU> a handle: the test reads it
res = run();
end

function bump(calls)
calls('n') = calls('n') + 1; %#ok<NASGU> a handle: the test reads it
end

function note(seen, key, value)
seen(key) = value; %#ok<NASGU> a handle: the test reads it
end

function [file, folder] = answerFile(seen, key, asked, file, folder)
% A file dialog that notes what it was asked and answers file in folder.
seen(key) = asked; %#ok<NASGU> a handle: the test reads it
end

function answer = confirmWith(seen, text, options)
% A confirmation that notes its text and answers its first option.
seen('confirm') = text; %#ok<NASGU> a handle: the test reads it
answer = options{find(strcmp(options, 'Options'), 1) + 1}{1};
end

function e = recordingEntry()
% A catalog entry whose page notes the calls of the shell (RecordingPage): the stand-in
% calculator's entry with a page of its own.
e = stubcalc.entry();
e.id = 'calc.rec';
e.title_tr = 'Kayıt sayfası';
e.title_en = 'Recording page';
e.build = @(parent, ctx) RecordingPage(parent, ctx, 'calc.rec');
end

function event = clickOn(k)
% The event of a click on the list of the search: on line k, [] beside the lines.
event = struct('InteractionInformation', struct('Item', k));
end

function s = cameraOf(ax)
% The camera of the axes ax.
s = struct('position', ax.CameraPosition, 'target', ax.CameraTarget, 'angle', ax.CameraViewAngle, ...
    'up', ax.CameraUpVector);
end

function s = onOff(tf)
if tf
    s = 'on';
else
    s = 'off';
end
end

function tf = isRed(c)
tf = c(1) > 0.5 && c(2) < 0.35 && c(3) < 0.35;
end
