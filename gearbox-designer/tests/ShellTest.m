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
%   reach the window by, a calculator page built at its first opening from the menu,
%   the project (saved and opened again with its design and tool results computed
%   again, what a file brings that the window does not know left out with notes, the
%   question on changed work when closing, opening and starting anew), the recovery
%   copy and its offer at the start, the settings the window remembers, a hidden window
%   that touches no user file, and the error report of the About window. Each test
%   opens its own hidden window.

    properties (Constant)
        % the pages of the inputs, the history, the FEA and the outputs
        HOSTED = {'design.engine', 'design.history', 'reports.report', 'reports.script'}
        % the pages that show the design result, built at their first opening or result
        RESULT = {'design.arch', 'design.result', 'design.view', 'design.trace'}
        % the tools whose page shows a result of the design: marked when it is stale
        STALE = {'design.arch', 'design.result', 'design.materials', 'design.view', 'design.trace', 'design.audit', 'design.failure', 'design.goals', ...
            'design.status', 'reports.report', 'reports.excel', 'reports.script'}
    end

    methods (Test)
        function testMenuListsTheCatalogByGroup(tc)
            app = openShell(tc);
            T = gbd.tools.catalog();
            order = {'design', 'calc', 'advanced', 'cad', 'production', 'reports', 'help'};
            groups = app.Menu.Children;
            tc.verifyEqual({groups.NodeData}, order(ismember(order, {T.group})));
            tc.verifyTrue(all(ismember({'cad', 'production'}, {groups.NodeData})));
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

        function testCadAndProductionPagesOpenWithoutADesign(tc)
            % A calculator, the drawing workspace, the numbers and the link to CATIA work without
            % one; every other page says that a design has to be calculated first.
            app = openShell(tc);
            T = gbd.tools.catalog();
            free = [{T(~cellfun(@isempty, {T.calc})).id}, {'cad.sketch', 'cad.numbering', 'cad.link', 'cad.flow'}];
            words = gbd.ui.str('tr');
            says = {words.cadpages_no_design, words.cadedit_no_design, words.prodpage_no_design, words.maintpage_no_design};
            for id = {T(ismember({T.group}, {'cad', 'production'})).id}
                openTool(app, id{1});
                drawnow;
                tc.verifyEqual(currentTool(app), id{1});
                tc.verifyEmpty(app.LastError, id{1});
                if ~any(strcmp(free, id{1}))
                    H = findall(pageRoot(app, id{1}), 'Type', 'uilabel', 'Visible', 'on');
                    H = H(arrayfun(@(h) logical(h.Parent.Visible), H));
                    text = arrayfun(@(h) strjoin(cellstr(h.Text)), H, 'UniformOutput', false);
                    tc.verifyTrue(any(ismember(says, text)), id{1});
                end
            end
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

        function testResultPagesBuiltWhenTheyAreOpened(tc)
            % the four pages that show the design result are built neither with the window nor
            % by a result: a run from the engine's page opens the design result, the only one
            % it builds. Any other shows the result there is when it is opened first, stale when
            % it is; one that cannot show it is not kept, the error in red below, the result stays,
            % and the next opening builds it again
            app = openShell(tc);
            result = tc.RESULT;
            tc.verifyEmpty(intersect(builtTools(app), result));              % not with the window
            app.RunFcn = @(reg) nameless(cachedRun(reg), 2);
            enterStudy(app);
            compute(app);
            tc.assertTrue(~isempty(app.Result) && app.Result.ok, app.StatusLabel.Text);
            tc.verifyEqual(currentTool(app), 'design.result');
            tc.verifyEqual(intersect(builtTools(app), result), {'design.result'});
            n = app.Result.R.best.t.N;
            tc.verifyFalse(isRed(app.StatusBar.FontColor));
            click(app.Menu, menuNode(app, 'design.trace'));                  % a title it cannot write
            tc.verifyTrue(isRed(app.StatusBar.FontColor));
            tc.verifyEqual(currentTool(app), 'design.result');
            tc.verifyEqual(app.Menu.SelectedNodes.NodeData, 'design.result');
            tc.verifyEqual(intersect(builtTools(app), result), {'design.result'});
            tc.verifyNotEmpty(app.Result);
            setLanguage(app, 'en');                                          % in English it has one
            click(app.Menu, menuNode(app, 'design.trace'));
            tc.verifyEqual(currentTool(app), 'design.trace');
            tc.verifyEqual(traceNodeCount(app), numel(app.Result.trace));
            tc.verifySubstring(app.TraceDetail.HTMLSource, 'src="data:image/png;base64,');
            setValue(app, 'SH_min', app.Result.params.SH_min + 0.1);
            tc.verifyTrue(resultsStale(app));
            openTool(app, 'design.view');
            tc.verifyNumElements(findobj(app.ViewAxes, 'Tag', 'planet', 'Type', 'surface'), n);
            P = toolPage(app, 'design.view');
            tc.verifySubstring(P.ViewCaption.Text, gbd.ui.str('ui_stale_mark', 'en'));
            openTool(app, 'design.arch');
            tc.verifyEqual(height(architectureTable(app)), height(gbd.ui.architectureRows(app.Result, 'en')));
        end

        function testFirstResultThatCannotBeShownIsNotTaken(tc)
            % a first result an open page cannot show is not taken, no page of the result
            % shows it, the error is in red under Compute
            app = openShell(tc);
            openTool(app, 'design.trace');
            tc.verifyEqual(intersect(builtTools(app), tc.RESULT), {'design.trace'});
            tc.verifySubstring(app.TraceDetail.HTMLSource, gbd.ui.esc(gbd.ui.str('ui_trace_none', 'tr')));
            enterStudy(app);
            app.RunFcn = @(reg) undrawable(cachedRun(reg));                  % tests/undrawable.m
            compute(app);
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
            tc.verifyEqual(gbd.tools.search(T, 'hesap izi', 'tr'), {'design.trace', 'reports.report'});
            tc.verifyEmpty(gbd.tools.search(T, 'hesap izi', 'en'));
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
            k = find(strcmp(ids, 'design.history'));
            tc.assertGreaterThan(k, 1);
            list.ClickedFcn(list, clickOn([]));                                           % beside the lines
            tc.verifyEqual(currentTool(app), 'design.engine');
            list.ClickedFcn(list, clickOn(k));
            tc.verifyEqual(currentTool(app), 'design.history');
            tc.verifyEqual(char(app.SearchList.Visible), 'off');
            tc.verifyEqual(char(app.Menu.Visible), 'on');
            % a line chosen with the arrow keys, then Enter
            ids = searchTools(app, 'sonuç');
            other = ids(~strcmp(ids, 'design.history'));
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
            tc.verifyEqual(app.StatusBar.Text, 'Son hesap tamamlanamadı');
            tc.verifyTrue(isRed(app.StatusBar.FontColor));
            app.RunFcn = @failingRun;
            app.ClockFcn = @() datetime(2026, 12, 8, 9, 5, 0);
            compute(app);
            tc.verifyEqual(app.StatusBar.Text, 'Son hesap tamamlanamadı');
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
            loadExample(app, 'study_t700');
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

        function testHistoryNotesAnInputOfAnEarlierVersion(tc)
            % a run of an earlier version with the gearbox mass limit: its other inputs are
            % loaded, and the status bar notes the one left out, as for a project file, with
            % the status of the run when it is computed again; a blank one held nothing
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            file = fullfile(folder, 'history.mat');
            app = openShell(tc, 'HistoryFile', file);
            enterStudy(app);
            setValue(app, 'architecture', 'auto');
            app.RunFcn = stubRun(struct('code', 'S1'));
            compute(app);
            compute(app);
            history = load(file).history;
            history(1).inputs.values.m_max_kg = 60;
            history(1).inputs.sources.m_max_kg = 'kullanıcı';
            history(2).inputs.values.m_max_kg = NaN;
            save(file, 'history', '-v7');
            other = openShell(tc, 'HistoryFile', file);
            tc.assertNumElements(other.History, 2);
            note = @(lang) sprintf(gbd.ui.str('ui_hist_note_input', lang), 'm max kg');
            loadHistoryInputs(other, 2);
            tc.verifyFalse(contains(other.StatusBar.Text, 'm max kg'));
            loadHistoryInputs(other, 1);
            tc.verifyEqual(valueIn(other, 'P_TO_kW'), 895);
            tc.verifySubstring(other.StatusBar.Text, note('tr'));
            tc.verifyFalse(isRed(other.StatusBar.FontColor));
            setLanguage(other, 'en');
            tc.verifySubstring(other.StatusBar.Text, note('en'));
            other.RunFcn = stubRun(struct('code', 'S1'));
            showHistoryResult(other, 1);
            tc.assertEqual(other.RunCount, 1);
            tc.verifyTrue(other.Result.ok, other.StatusLabel.Text);
            tc.verifyTrue(startsWith(other.StatusBar.Text, extractBefore(gbd.ui.str('shell_status_last', 'en'), '%s')));
            tc.verifySubstring(other.StatusBar.Text, note('en'));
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
            addStatusSlot(app, 'probe_test', 'Action', @() bump(calls));
            b = app.StatusSlots.probe_test;
            tc.verifyClass(b, 'matlab.ui.control.Button');
            tc.verifyEqual(char(b.Visible), 'on');
            tc.verifyEqual(b.Parent, app.StatusBar.Parent);
            setStatusSlot(app, 'probe_test', 'CATIA bağlı', 'ok', 'CATIA V5 açık');
            tc.verifyEqual(b.Text, 'CATIA bağlı');
            tc.verifyEqual(b.FontColor, gbd.tools.Page.GREEN);
            tc.verifyEqual(char(b.Tooltip), 'CATIA V5 açık');
            setStatusSlot(app, 'probe_test', 'CATIA yok', 'error', 'CATIA açılamadı');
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
            tc.verifyError(@() addStatusSlot(app, 'probe_test'), 'gbd:shell:slot');
            tc.verifyError(@() setStatusSlot(app, 'none', 'x', 'info', ''), 'gbd:shell:slot');
            tc.verifyError(@() removeStatusSlot(app, 'none'), 'gbd:shell:slot');
            removeStatusSlot(app, 'probe_test');
            tc.verifyFalse(isvalid(b));
            tc.verifyEqual(fieldnames(app.StatusSlots), {'catia'; 'units'});     % CATIA's stands since the start
            grid = app.StatusBar.Parent;
            tc.verifyNumElements(grid.ColumnWidth, 3);
            tc.verifyEqual(u.Layout.Column, 3);
            tc.verifyError(@() setStatusSlot(app, 'probe_test', 'x', 'info', ''), 'gbd:shell:slot');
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
            % while it prints the status bar says so, then shows what it showed before,
            % after an error of the printer too
            setStatus(app, 'Önceki durum', 'ok');
            app.PdfFcn = @(html, pdf) statusWhilePrinting(seen, app);
            [ok, why] = printPdf(app, 'a.html', 'a.pdf');
            tc.verifyTrue(ok);
            tc.verifyEmpty(why);
            tc.verifyEqual(seen('printing'), gbd.ui.str('shell_status_printing', 'tr'));
            tc.verifyEqual(app.StatusBar.Text, 'Önceki durum');
            app.PdfFcn = @failingPrinter;
            tc.verifyError(@() printPdf(app, 'a.html', 'a.pdf'), 'test:printer');
            tc.verifyEqual(app.StatusBar.Text, 'Önceki durum');
            % a status set during the print (a callback while the printer waits) stays
            app.PdfFcn = @(html, pdf) statusDuringPrint(app);
            printPdf(app, 'a.html', 'a.pdf');
            tc.verifyEqual(app.StatusBar.Text, 'Yeni durum');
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

        function testSaveOpenRecomputesTheDesign(tc)
            % the study entered and computed (a stand-in run), the project saved; a new
            % window opens it: the inputs with their sources, the design computed again
            % by the real run (the study's mass), the last tool open, nothing changed;
            % the stand-in calculator's inputs kept and its result computed again
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            file = fullfile(folder, 'study');                      % the extension added
            T = gbd.tools.catalog();
            tools = [T(~strcmp({T.group}, 'calc')), stubcalc.entry()];
            app = openShell(tc, 'Tools', tools);
            enterStudy(app);
            setValue(app, 'architecture', 'auto');                  % for the stand-in run
            app.RunFcn = stubRun(struct('code', 'S1'));
            openTool(app, 'calc.stub');
            setInput(toolPage(app, 'calc.stub'), 'd_mm', 72);
            openTool(app, 'design.engine');
            compute(app);
            tc.assertTrue(~isempty(app.Result) && app.Result.ok, app.StatusLabel.Text);
            tc.verifyEqual(currentTool(app), 'design.result');
            setValue(app, 'architecture', 'M1');                    % the study's again
            setValue(app, 'face_width_ratio', 0.8);
            tc.verifyTrue(projectChanged(app));
            tc.verifyEqual(projectFile(app), '');
            saved = saveProject(app, file);
            tc.verifyEqual(saved, [file '.rgbproj.json']);
            tc.verifyEqual(projectFile(app), saved);
            tc.verifyFalse(projectChanged(app));
            tc.verifyEqual(app.StatusBar.Text, sprintf(gbd.ui.str('project_status_saved', 'tr'), 'study.rgbproj.json'));
            page = toolPage(app, 'reports.project');                % the Project tool shows it
            tc.verifyEqual(page.FileText.Text, saved);
            tc.verifyEqual(page.StateText.Text, gbd.ui.str('project_state_saved', 'tr'));
            other = openShell(tc, 'Tools', tools);
            openTool(other, 'calc.stub');                           % a page built before the opening
            openProject(other, saved);
            S = inputState(app);
            R = inputState(other);
            tc.verifyEqual(R.values, S.values);
            tc.verifyEqual(R.sources, S.sources);
            tc.assertTrue(~isempty(other.Result) && other.Result.ok, other.StatusBar.Text);
            tc.verifyEqual(gbd.arch.massOf(other.Result.R.best), studyPins().settled, 'AbsTol', 1e-6);
            tc.verifyFalse(resultsStale(other));
            tc.verifyEqual(currentTool(other), 'design.result');
            tc.verifyFalse(projectChanged(other));
            tc.verifyEqual(projectFile(other), saved);
            tc.verifySubstring(other.StatusBar.Text, sprintf(gbd.ui.str('project_status_opened', 'tr'), ...
                'study.rgbproj.json'));
            in = toolInputs(other, 'calc.stub');
            tc.verifyEqual(in.d_mm, 72);
            tc.verifyNotEmpty(toolResult(other, 'calc.stub'));
            P = toolPage(other, 'calc.stub');
            tc.verifyEqual(P.In.d_mm, 72);                          % the page built has them
            tc.verifyNotEmpty(P.Out);
            tc.verifyEqual(P.In.spectrum.Properties.VariableUnits, {'%', '%'});   % the definition's
            % a file of a newer format is refused and the work stays
            J = jsondecode(fileread(saved));
            J.version = 3;
            newer = fullfile(folder, 'newer.rgbproj.json');
            gbd.io.writeAtomic(newer, jsonencode(J));
            setValue(other, 'D_prop_m', 3.1);
            before = inputState(other);
            other.ChoiceFcn = @(text, options) 2;                  % Kaydetme
            openProject(other, newer);
            tc.verifyEqual(inputState(other), before);
            tc.verifyEqual(projectFile(other), saved);
            tc.verifySubstring(other.StatusBar.Text, sprintf(gbd.ui.str('project_err_version', 'tr'), '3', '2'));
            tc.verifyTrue(isRed(other.StatusBar.FontColor));
        end

        function testOpenNotesWhatItLeavesOut(tc)
            % a tool the catalog lacks, an input the definitions lack and a field the
            % format does not know are left out, each with a note in the status bar in
            % the language of the interface; an input set to a value its definition
            % refuses takes its fresh value with a note. A known input is named by its
            % label, one the app does not know by its name in the file without
            % underscores; an unknown input of a calculator with the calculator's title
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            P = gbd.project.decode(gbd.project.encode(struct()));
            P.design.inputs.D_prop_m = struct('value', 3.2, 'source', 'kullanıcı');
            P.design.inputs.old_input = struct('value', 1, 'source', 'kullanıcı');
            P.design.inputs.m_max_kg = struct('value', 60, 'source', 'kullanıcı');   % of an earlier version
            P.design.inputs.engine_id = struct('value', 'no_such_engine', 'source', 'kullanıcı');
            P.tools('calc.gone') = struct('inputs', struct('x', 1));
            T = gbd.tools.catalog();
            calc = T(~cellfun(@isempty, {T.calc}));
            calc = calc(1);
            P.tools(calc.id) = struct('inputs', struct('old_factor', 2));
            text = strrep(gbd.project.encode(P), '"lastTool"', '"theme": "dark", "lastTool"');
            file = fullfile(folder, 'p.rgbproj.json');
            gbd.io.writeAtomic(file, text);
            app = openShell(tc);
            app.ChoiceFcn = @(varargin) error('test:asked', 'nothing changed, nothing to ask');
            openProject(app, file);
            tc.verifyEqual(valueIn(app, 'D_prop_m'), 3.2);
            text = app.StatusBar.Text;
            tc.verifySubstring(text, sprintf(gbd.ui.str('project_note_unknown', 'tr'), 'ui.theme'));
            tc.verifySubstring(text, sprintf(gbd.ui.str('project_note_input', 'tr'), 'old input'));
            tc.verifySubstring(text, sprintf(gbd.ui.str('project_note_input', 'tr'), 'm max kg'));
            tc.verifySubstring(text, sprintf(gbd.ui.str('project_note_tool_input', 'tr'), calc.title_tr, 'old factor'));
            tc.verifyFalse(contains(text, {'old_', [calc.id '.']}));
            tc.verifySubstring(text, sprintf(gbd.ui.str('project_note_tool', 'tr'), 'calc.gone'));
            defs = gbd.params.definitions();
            label = defs(strcmp({defs.id}, 'engine_id')).label_tr;
            tc.verifySubstring(text, sprintf(gbd.ui.str('project_note_value', 'tr'), label));
            tc.verifyEmpty(toolInputs(app, 'calc.gone'));
            setLanguage(app, 'en');
            tc.verifySubstring(app.StatusBar.Text, sprintf(gbd.ui.str('project_note_tool', 'en'), 'calc.gone'));
            tc.verifySubstring(app.StatusBar.Text, sprintf(gbd.ui.str('project_note_tool_input', 'en'), ...
                calc.title_en, 'old factor'));
        end

        function testProjectOfADesignWithoutPlanets(tc)
            % an arrangement without planets gives the page of the special cases a table of carriers
            % with no rows: the project is written with it, and opened again it has no rows either,
            % not the carriers of the page's example
            sets = gbd.calc.special.designSets(designCase('M0'));
            in = gbd.calc.defaults(gbd.calc.special.spec());
            for f = fieldnames(sets(1).values).'
                in.(f{1}) = sets(1).values.(f{1});
            end
            tc.assertEqual(height(in.carriers), 0);
            P = gbd.project.decode(gbd.project.encode(struct()));
            P.tools('calc.special') = struct('inputs', in);
            file = fullfile(tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder, 'p.rgbproj.json');
            gbd.project.write(file, P);
            tc.verifyEqual(gbd.project.encode(gbd.project.read(file, 'en')), gbd.project.encode(P));
            app = openShell(tc);
            openProject(app, file);
            got = toolInputs(app, 'calc.special');
            tc.verifyEqual(height(got.carriers), 0);
            tc.verifyEqual(got.carriers.Properties.VariableNames, in.carriers.Properties.VariableNames);
            tc.verifyEqual(got.teeth, in.teeth);
            want = gbd.calc.special.compute(in);
            out = toolResult(app, 'calc.special');
            tc.verifyEqual({out.checks.state}, {want.checks.state});
            tc.verifyEqual(out.headline.value, want.headline.value, 'RelTol', 1e-12);
        end

        function testCalculatorAtItsDefaultsHoldsNoWork(tc)
            % a calculator Reset to the defaults it already had leaves the project
            % unchanged; one whose input differs from its default changes it, and a
            % Reset back to the defaults makes it unchanged again
            app = openShell(tc, 'Tools', [gbd.tools.catalog(), stubcalc.entry()]);
            openTool(app, 'calc.stub');
            P = toolPage(app, 'calc.stub');
            app.ConfirmFcn = @(varargin) varargin{5}{1};          % Sıfırla
            reset(P);
            tc.verifyNotEmpty(toolInputs(app, 'calc.stub'));
            tc.verifyFalse(projectChanged(app));
            setInput(P, 'd_mm', 80);
            tc.verifyTrue(projectChanged(app));
            reset(P);
            tc.verifyFalse(projectChanged(app));
        end

        function testCalculatorComputedAtItsDefaultsIsSaved(tc)
            % a calculator computed at its defaults is kept in the project: saved and
            % opened in a new window, it comes back with its inputs and its result
            % computed again; computing at the defaults alone does not change the work
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            tools = [gbd.tools.catalog(), stubcalc.entry()];
            app = openShell(tc, 'Tools', tools);
            openTool(app, 'calc.stub');
            compute(toolPage(app, 'calc.stub'));
            tc.verifyEqual(toolInputs(app, 'calc.stub'), gbd.calc.defaults(stubcalc.spec()));
            tc.verifyNotEmpty(toolResult(app, 'calc.stub'));
            tc.verifyFalse(projectChanged(app));
            saved = saveProject(app, fullfile(folder, 'defaults'));
            other = openShell(tc, 'Tools', tools);
            openProject(other, saved);
            in = toolInputs(other, 'calc.stub');
            tc.assertNotEmpty(in);
            tc.verifyEqual(in.d_mm, gbd.calc.defaults(stubcalc.spec()).d_mm);
            tc.verifyNotEmpty(toolResult(other, 'calc.stub'));
            openTool(other, 'calc.stub');
            P = toolPage(other, 'calc.stub');
            tc.verifyNotEmpty(P.Out);
            tc.verifyFalse(P.Stale);
        end

        function testWordsOfATableInputAreKept(tc)
            % a table input with columns of words (the torsional dynamics tool): the project
            % keeps the short names, a new window shows the words again; a table with a
            % number in a column of words keeps the default
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            app = openShell(tc);
            openTool(app, 'advanced.torsion');
            P = toolPage(app, 'advanced.torsion');
            t = P.In.rotors;
            t.name{12} = 'other';
            t.J_kgm2(12) = 0.5;
            setInput(P, 'rotors', t);
            saved = saveProject(app, fullfile(folder, 'words'));
            other = openShell(tc);
            openProject(other, saved);
            openTool(other, 'advanced.torsion');
            Q = toolPage(other, 'advanced.torsion');
            tc.verifyEqual(Q.In.rotors.name, t.name);
            tc.verifyEqual(Q.In.rotors.J_kgm2, t.J_kgm2, 'RelTol', 1e-12);
            tc.verifyEqual(Q.Fields.rotors.Data(:, 1), P.Fields.rotors.Data(:, 1));
            tc.verifyEqual(Q.Fields.rotors.Data{12, 1}, gbd.ui.str('torsion_part_other', 'tr'));
        end

        function testSaveDialogsStartInTheirFolder(tc)
            % a file to save starts in the output folder, not in the working folder; the
            % project's Save as starts at its own file
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            app = openShell(tc);
            seen = containers.Map();
            app.SaveFileFcn = @(filter, title, name) answerFile(seen, 'save', {filter, title, name}, 0, 0);
            askSaveFile(app, '.csv', 'stub.csv');
            asked = seen('save');
            tc.verifyEqual(asked{3}, 'stub.csv');                  % no output folder yet
            app.FolderFcn = @(start, title) folder;
            chooseOutputFolder(app);
            askSaveFile(app, '.csv', 'stub.csv');
            asked = seen('save');
            tc.verifyEqual(asked{3}, fullfile(folder, 'stub.csv'));
            saveProjectAs(app);                                     % given up
            asked = seen('save');
            tc.verifyEqual(asked{3}, fullfile(folder, gbd.ui.str('project_save_name', 'tr')));
            mine = fullfile(folder, 'mine.rgbproj.json');
            tc.assertNotEmpty(saveProject(app, mine));
            saveProjectAs(app);
            asked = seen('save');
            tc.verifyEqual(asked{3}, mine);
        end

        function testExcelPageHearsTheSharedOutputLine(tc)
            % the Excel page's message goes to the shell's output line and that line
            % comes back to it: in the language of the interface, replaced by a message
            % of another output page and emptied by a new run
            app = openShell(tc);
            openTool(app, 'reports.excel');
            X = toolPage(app, 'reports.excel');
            exportWorkbook(X, '');                                  % nothing to write
            tc.verifyEqual(X.Message.Text, gbd.ui.str('export_wb_nothing', 'tr'));
            tc.verifyEqual(app.OutputStatus.Text, gbd.ui.str('export_wb_nothing', 'tr'));
            setLanguage(app, 'en');
            tc.verifyEqual(X.Message.Text, gbd.ui.str('export_wb_nothing', 'en'));
            tc.verifyEqual(app.OutputStatus.Text, gbd.ui.str('export_wb_nothing', 'en'));
            setLanguage(app, 'tr');
            showOutputMessage(app, 'Yazıldı: a.m', 'ok');
            tc.verifyEqual(X.Message.Text, 'Yazıldı: a.m');
            enterStudy(app);
            app.RunFcn = @(reg, varargin) gbd.run(reg, 'Catalog', stubCatalog(struct('code', 'S1')), varargin{:});
            compute(app);
            tc.verifyEmpty(X.Message.Text);
        end

        function testReportFolderButtonErrorIsShown(tc)
            % an error of the folder dialog of the report's page is the red status bar
            % and LastError, never one of the callback
            app = openShell(tc);
            openTool(app, 'reports.report');
            P = toolPage(app, 'reports.report');
            app.FolderFcn = @failingFolder;
            P.FolderButton.ButtonPushedFcn(P.FolderButton, []);
            tc.verifyEqual(app.LastError.identifier, 'test:folder');
            tc.verifyTrue(isRed(app.StatusBar.FontColor));
        end

        function testToolValuesAProjectCannotHoldAreLeftOut(tc)
            % a file (edited by hand, or of a later version) with values under a tool
            % without a calculator that a project file cannot hold (a matrix, a list of
            % mixed values): left out with one note naming the tool by its title in
            % the language of the interface, the values it can hold kept; the work can
            % then be compared, copied for recovery and saved, and the window closes
            % after the question
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            recovery = fullfile(folder, 'recovery');
            P = gbd.project.decode(gbd.project.encode(struct()));
            P.tools('design.view') = struct('inputs', struct('kept', 5));
            text = gbd.project.encode(P);
            edited = strrep(text, '"kept": 5', '"matrix": [[1,2],[3,4]], "mixed": [1,"a"], "kept": 5');
            tc.assertNotEqual(edited, text);
            file = fullfile(folder, 'p.rgbproj.json');
            gbd.io.writeAtomic(file, edited);
            app = openShell(tc, 'RecoveryFolder', recovery);
            app.ChoiceFcn = @(varargin) error('test:asked', 'nothing changed, nothing to ask');
            openProject(app, file);
            tc.verifyEqual(projectFile(app), file);
            tc.verifyEqual(toolInputs(app, 'design.view'), struct('kept', 5));
            e = entryOf(gbd.tools.catalog(), 'design.view');
            for lang = {'tr', 'en'}
                setLanguage(app, lang{1});
                note = sprintf(gbd.ui.str('project_note_tool_value', lang{1}), e.(['title_' lang{1}]));
                tc.verifyNumElements(strfind(app.StatusBar.Text, note), 1, lang{1});   % one per tool
                tc.verifyFalse(contains(app.StatusBar.Text, {'design.view', 'matrix', 'mixed'}), lang{1});
            end
            setLanguage(app, 'tr');
            tc.verifyFalse(projectChanged(app));
            setValue(app, 'D_prop_m', 3.3);
            tc.verifyTrue(projectChanged(app));
            writeRecoveryNow(app);
            tc.verifyNumElements(copiesIn(recovery), 1);
            tc.verifyNotEmpty(saveProject(app));
            [Q, notes] = gbd.project.read(file);
            tc.verifyEmpty(notes);
            tc.verifyEqual(Q.tools('design.view').inputs, struct('kept', 5));
            setValue(app, 'D_prop_m', 3.4);
            app.ChoiceFcn = @(text, options) 2;                    % Kaydetme
            fig = app.UIFigure;
            requestClose(app);
            tc.verifyFalse(isvalid(fig));
        end

        function testCloseWhenTheWorkCannotBeRead(tc)
            % work a project file cannot hold (a page that kept a matrix): closing asks
            % as on changed work and keeps the error as LastError; Vazgeç keeps the
            % window, a Kaydet that cannot write keeps it too (the status bar says why),
            % Kaydetme closes it
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            app = openShell(tc);
            setToolInputs(app, 'design.view', struct('x', magic(3)));
            tc.assertError(@() projectChanged(app), 'gbd:project:value');
            asked = containers.Map();
            app.ChoiceFcn = @(text, options) answerChoice(asked, text, options, 3);    % Vazgeç
            requestClose(app);
            tc.verifyTrue(isvalid(app) && isvalid(app.UIFigure));
            tc.verifyEqual(asked('text'), gbd.ui.str('project_question', 'tr'));
            tc.verifyEqual(app.LastError.identifier, 'gbd:project:value');
            app.ChoiceFcn = @(text, options) answerChoice(asked, text, options, 1);    % Kaydet
            app.SaveFileFcn = @(varargin) deal('mine.rgbproj.json', folder);
            requestClose(app);
            tc.verifyTrue(isvalid(app) && isvalid(app.UIFigure));
            tc.verifyFalse(isfile(fullfile(folder, 'mine.rgbproj.json')));
            tc.verifyTrue(isRed(app.StatusBar.FontColor));
            app.ChoiceFcn = @(text, options) answerChoice(asked, text, options, 2);    % Kaydetme
            fig = app.UIFigure;
            app.UIFigure.CloseRequestFcn(app.UIFigure, []);         % the close button
            tc.verifyFalse(isvalid(fig));
        end

        function testUnsavedWorkQuestionOnCloseAndOpen(tc)
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            other = fullfile(folder, 'other.rgbproj.json');
            P = gbd.project.decode(gbd.project.encode(struct()));
            P.design.inputs.D_prop_m = struct('value', 3.3, 'source', 'kullanıcı');
            gbd.project.write(other, P);
            % nothing changed: closing asks nothing
            app = openShell(tc);
            asked = containers.Map();
            app.ChoiceFcn = @(text, options) answerChoice(asked, text, options, 3);
            fig = app.UIFigure;
            requestClose(app);
            tc.verifyFalse(isvalid(fig));
            tc.verifyFalse(isKey(asked, 'text'));
            % changed work: the question, three answers
            app = openShell(tc);
            applyLibrary(app, 'study_t700', 'study_pc12');
            tc.assertTrue(projectChanged(app));
            before = inputState(app);
            choices = {gbd.ui.str('project_choice_save', 'tr'), gbd.ui.str('project_choice_discard', 'tr'), ...
                gbd.ui.str('project_choice_cancel', 'tr')};
            app.ChoiceFcn = @(text, options) answerChoice(asked, text, options, 3);    % Vazgeç
            requestClose(app);
            tc.verifyTrue(isvalid(app) && isvalid(app.UIFigure));
            tc.verifyEqual(asked('text'), gbd.ui.str('project_question', 'tr'));
            tc.verifyEqual(asked('options'), choices);
            tc.verifyEqual(inputState(app), before);
            openProject(app, other);                                % Aç: Vazgeç
            tc.verifyEqual(inputState(app), before);
            tc.verifyEqual(projectFile(app), '');
            newProject(app);                                        % Yeni: Vazgeç
            tc.verifyEqual(inputState(app), before);
            % Kaydet with the file dialog given up: the action stops
            app.ChoiceFcn = @(text, options) answerChoice(asked, text, options, 1);
            app.SaveFileFcn = @(varargin) deal(0, 0);
            requestClose(app);
            tc.verifyTrue(isvalid(app));
            openProject(app, other);
            tc.verifyEqual(inputState(app), before);
            tc.verifyEqual(projectFile(app), '');
            % Kaydet with a file: saved, then opened
            app.SaveFileFcn = @(varargin) deal('mine.rgbproj.json', folder);
            openProject(app, other);
            tc.verifyTrue(isfile(fullfile(folder, 'mine.rgbproj.json')));
            tc.verifyEqual(projectFile(app), other);
            tc.verifyEqual(valueIn(app, 'D_prop_m'), 3.3);
            % Kaydetme: the work goes, the window closes
            setValue(app, 'D_prop_m', 3.4);
            app.ChoiceFcn = @(text, options) answerChoice(asked, text, options, 2);
            newProject(app);
            tc.verifyFalse(projectChanged(app));
            tc.verifyEqual(projectFile(app), '');
            tc.verifyEqual(inputState(app), inputState(openShell(tc)));
            applyLibrary(app, 'study_t700', 'study_pc12');
            fig = app.UIFigure;
            requestClose(app);
            tc.verifyFalse(isvalid(fig));
            % the close button of the window asks the same way
            app = openShell(tc);
            applyLibrary(app, 'study_t700', 'study_pc12');
            app.ChoiceFcn = @(text, options) answerChoice(asked, text, options, 3);
            app.UIFigure.CloseRequestFcn(app.UIFigure, []);
            tc.verifyTrue(isvalid(app));
        end

        function testRecoveryWrittenWhenChangedAndOfferedAtStart(tc)
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            app = openShell(tc, 'RecoveryFolder', folder);
            own = app.RecoveryFile;                                 % the window's own copy
            [where, name, ext] = fileparts(own);
            tc.verifyEqual(where, folder);
            tc.verifyMatches([name ext], sprintf('^recovery-%d-\\d+\\.rgbproj\\.json$', feature('getpid')));
            t = app.RecoveryTimer;
            tc.assertNotEmpty(t);
            tc.verifyEqual(t.Period, 60);
            tc.verifyEqual(char(t.Running), 'on');
            writeRecoveryNow(app);                                  % nothing changed
            tc.verifyEmpty(copiesIn(folder));
            setValue(app, 'D_prop_m', 3.3);                         % an incomplete design: no run
            writeRecoveryNow(app);
            tc.verifyEqual(copiesIn(folder), {[name ext]});
            [P, notes] = gbd.project.read(own);
            tc.verifyEmpty(notes);
            tc.verifyEqual(P.design.inputs.D_prop_m.value, valueIn(app, 'D_prop_m'));
            % a window that ended without closing (its process no longer runs): its copy
            % offered at the next start; Kurtar, the work back, unsaved and changed, and
            % the copy taken over by the new window
            dead = endedWindowCopy(own, 1);
            asked = containers.Map();
            choices = {gbd.ui.str('project_choice_recover', 'tr'), gbd.ui.str('project_choice_delete', 'tr'), ...
                gbd.ui.str('project_choice_later', 'tr')};
            recovered = openShell(tc, 'RecoveryFolder', folder, ...
                'ChoiceFcn', @(text, options) answerChoice(asked, text, options, 1));
            tc.verifySubstring(asked('text'), gbd.ui.str('project_recovery_question', 'tr'));
            tc.verifyEqual(asked('options'), choices);
            tc.verifyEqual(inputState(recovered), inputState(app));
            tc.verifyTrue(projectChanged(recovered));
            tc.verifyEqual(projectFile(recovered), '');
            tc.verifyFalse(isfile(dead));
            tc.verifyTrue(isfile(recovered.RecoveryFile));
            tc.verifyEqual(gbd.project.read(recovered.RecoveryFile).design.inputs.D_prop_m.value, 3.3);
            taken = recovered.RecoveryFile;
            delete(recovered);                                      % ends without closing
            % Sonra leaves the copy as it is: the window then keeps its own copy and
            % never deletes or writes over the one it left, not even at a clean close
            dead = endedWindowCopy(taken, 2);
            kept = fileread(dead);
            later = openShell(tc, 'RecoveryFolder', folder, ...
                'ChoiceFcn', @(text, options) answerChoice(asked, text, options, 3));
            tc.verifyFalse(projectChanged(later));
            setValue(later, 'D_prop_m', 2.8);
            writeRecoveryNow(later);
            tc.verifyTrue(isfile(later.RecoveryFile));
            tc.verifyEqual(fileread(dead), kept);
            later.ChoiceFcn = @(text, options) 2;                  % Kaydetme
            requestClose(later);
            tc.verifyTrue(isfile(dead));
            tc.verifyEqual(fileread(dead), kept);
            [~, n, e] = fileparts(dead);
            tc.verifyEqual(copiesIn(folder), {[n e]});              % that copy alone
            % Sil deletes it
            fresh = openShell(tc, 'RecoveryFolder', folder, ...
                'ChoiceFcn', @(text, options) answerChoice(asked, text, options, 2));
            tc.verifyFalse(isfile(dead));
            tc.verifyFalse(projectChanged(fresh));
            delete(fresh);
            % saving deletes the window's own copy, and so does a clean close
            app.SaveFileFcn = @(varargin) deal('p.rgbproj.json', folder);
            setValue(app, 'D_prop_m', 3.1);
            writeRecoveryNow(app);
            tc.verifyTrue(isfile(own));
            saveProjectAs(app);
            tc.verifyFalse(isfile(own));
            writeRecoveryNow(app);                                  % saved: nothing to keep
            tc.verifyFalse(isfile(own));
            setValue(app, 'D_prop_m', 3.2);
            writeRecoveryNow(app);
            tc.verifyTrue(isfile(own));
            app.ChoiceFcn = @(text, options) answerChoice(asked, text, options, 2);
            requestClose(app);
            tc.verifyFalse(isfile(own));
            tc.verifyFalse(isvalid(t));                             % the timer went with it
        end

        function testRecoveryCopiesOfOpenWindowsStayTheirs(tc)
            % two windows on one recovery folder keep two copies; the copy of a window
            % whose process still runs is not offered; a clean close deletes its own only
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            first = openShell(tc, 'RecoveryFolder', folder);
            setValue(first, 'D_prop_m', 3.3);
            writeRecoveryNow(first);
            asked = containers.Map();
            second = openShell(tc, 'RecoveryFolder', folder, ...
                'ChoiceFcn', @(text, options) answerChoice(asked, text, options, 1));
            tc.verifyFalse(isKey(asked, 'text'), 'the copy of an open window was offered');
            tc.verifyFalse(projectChanged(second));
            tc.verifyNotEqual(second.RecoveryFile, first.RecoveryFile);
            setValue(second, 'D_prop_m', 2.9);
            writeRecoveryNow(second);
            writeRecoveryNow(first);
            [~, a, e] = fileparts(first.RecoveryFile);
            [~, b] = fileparts(second.RecoveryFile);
            tc.verifyEqual(copiesIn(folder), sort({[a e], [b e]}));
            tc.verifyEqual(gbd.project.read(first.RecoveryFile).design.inputs.D_prop_m.value, 3.3);
            tc.verifyEqual(gbd.project.read(second.RecoveryFile).design.inputs.D_prop_m.value, 2.9);
            mine = second.RecoveryFile;
            first.ChoiceFcn = @(text, options) 2;                  % Kaydetme
            requestClose(first);
            tc.verifyEqual(copiesIn(folder), {[b e]});
            tc.verifyEqual(gbd.project.read(mine).design.inputs.D_prop_m.value, 2.9);
            second.ChoiceFcn = @(text, options) 2;
            requestClose(second);
            tc.verifyEmpty(copiesIn(folder));
        end

        function testSaveAsksBeforeReplacingAnotherFile(tc)
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            other = fullfile(folder, 'other.rgbproj.json');
            gbd.io.writeAtomic(other, 'an earlier project');
            app = openShell(tc);
            setValue(app, 'D_prop_m', 3.3);
            % the name the file dialog confirmed, and the project's own file: no question
            app.ChoiceFcn = @(varargin) error('test:asked', 'a confirmed name was asked about');
            app.SaveFileFcn = @(varargin) deal('mine.rgbproj.json', folder);
            mine = fullfile(folder, 'mine.rgbproj.json');
            gbd.io.writeAtomic(mine, 'replaced as the dialog confirmed');
            tc.verifyEqual(saveProjectAs(app), mine);
            tc.verifyEqual(projectFile(app), mine);
            setValue(app, 'D_prop_m', 3.2);
            tc.verifyEqual(saveProject(app), mine);
            % a name completed to another file that exists: the question; Vazgeç
            % writes nothing, Üzerine yaz replaces it
            asked = containers.Map();
            app.SaveFileFcn = @(varargin) deal('other.json', folder);
            app.ChoiceFcn = @(text, options) answerChoice(asked, text, options, 2);
            tc.verifyEqual(saveProjectAs(app), '');
            tc.verifyEqual(asked('text'), sprintf(gbd.ui.str('project_replace_question', 'tr'), 'other.rgbproj.json'));
            tc.verifyEqual(asked('options'), {gbd.ui.str('project_choice_replace', 'tr'), ...
                gbd.ui.str('project_choice_cancel', 'tr')});
            tc.verifyEqual(fileread(other), 'an earlier project');
            tc.verifyEqual(projectFile(app), mine);
            app.ChoiceFcn = @(text, options) answerChoice(asked, text, options, 1);
            tc.verifyEqual(saveProjectAs(app), other);
            tc.verifyEqual(gbd.project.read(other).design.inputs.D_prop_m.value, 3.2);
            tc.verifyEqual(projectFile(app), other);
            % a file named in the call that is not the project's own: asked as well; a
            % hidden window, which cannot ask, does not replace it
            app.ChoiceFcn = [];
            before = fileread(mine);
            tc.verifyEqual(saveProject(app, fullfile(folder, 'mine')), '');
            tc.verifyEqual(fileread(mine), before);
            tc.verifyEqual(projectFile(app), other);
            % a place that takes no file: the reason from the dictionary, in the language
            app.SaveFileFcn = @(varargin) deal('x.rgbproj.json', fullfile(folder, 'none'));
            tc.verifyEqual(saveProjectAs(app), '');
            place = fullfile(folder, 'none', 'x.rgbproj.json');
            tc.verifyEqual(app.StatusBar.Text, sprintf(gbd.ui.str('project_status_save_failed', 'tr'), ...
                sprintf(gbd.ui.str('project_err_write', 'tr'), place)));
            tc.verifyTrue(isRed(app.StatusBar.FontColor));
            setLanguage(app, 'en');
            tc.verifyEqual(app.StatusBar.Text, sprintf(gbd.ui.str('project_status_save_failed', 'en'), ...
                sprintf(gbd.ui.str('project_err_write', 'en'), place)));
        end

        function testSettingsRememberToolMenuAndPosition(tc)
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            file = fullfile(folder, 'settings.json');
            app = openShell(tc, 'SettingsFile', file);
            openTool(app, 'design.trace');
            shortcut(app, 'ctrl+b');
            tc.assertTrue(isMenuCollapsed(app));
            reports = menuNode(app, 'reports');
            app.Menu.NodeCollapsedFcn(app.Menu, struct('Node', reports));    % the user collapses a group
            M = get(groot, 'MonitorPositions');
            position = [M(1, 1) + 30, M(1, 2) + 40, 1000, 640];
            app.UIFigure.Position = position;
            requestClose(app);
            tc.assertTrue(isfile(file));
            other = openShell(tc, 'SettingsFile', file);
            tc.verifyEqual(currentTool(other), 'design.trace');
            tc.verifyTrue(isMenuCollapsed(other));
            tc.verifyEqual(other.UIFigure.Position, position);
            tc.verifyFalse(ismember('design.engine', builtTools(other)));
            setValue(other, 'D_prop_m', 2.5);                       % its page not built
            tc.verifyEmpty(getConflicts(other));
            tc.verifyFalse(ismember('design.engine', builtTools(other)));
            openTool(other, 'design.engine');
            tc.verifyEqual(other.Fields.D_prop_m.Value, '2,5');
            % the collapsed group carried on: written again by the second window
            other.Menu.NodeExpandedFcn(other.Menu, struct('Node', menuNode(other, 'design')));
            other.ChoiceFcn = @(text, options) 2;                  % Kaydetme
            requestClose(other);
            S = gbd.io.readSettings(file);
            tc.verifyEqual(S.collapsedGroups, {'reports'});
            tc.verifyEqual(S.lastTool, 'design.engine');
            % a damaged file: renamed .bad, the defaults, said once in the status bar
            fid = fopen(file, 'w');
            fprintf(fid, '{');
            fclose(fid);
            damaged = openShell(tc, 'SettingsFile', file);
            tc.verifyTrue(isfile([file '.bad']));
            tc.verifyEqual(currentTool(damaged), 'design.engine');
            tc.verifyFalse(isMenuCollapsed(damaged));
            tc.verifyEqual(damaged.StatusBar.Text, sprintf(gbd.ui.str('project_status_settings_bad', 'tr'), ...
                [file '.bad']));
        end

        function testMaximisedWindowRemembered(tc)
            % a window closed maximised opens maximised, its normal position kept; one
            % closed normal opens normal
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            file = fullfile(folder, 'settings.json');
            M = get(groot, 'MonitorPositions');
            position = [M(1, 1) + 30, M(1, 2) + 40, 1000, 640];
            gbd.io.writeSettings(file, struct('windowPosition', position, 'windowMaximized', true));
            app = openShell(tc, 'SettingsFile', file);
            tc.verifyEqual(char(app.UIFigure.WindowState), 'maximized');
            tc.verifyEqual(char(app.UIFigure.Visible), 'off');
            requestClose(app);
            S = gbd.io.readSettings(file);
            tc.verifyTrue(S.windowMaximized);
            tc.verifyEqual(S.windowPosition, position);
            app = openShell(tc, 'SettingsFile', file);
            app.UIFigure.WindowState = 'normal';
            requestClose(app);
            tc.verifyFalse(gbd.io.readSettings(file).windowMaximized);
        end

        function testHiddenWindowTouchesNoUserFile(tc)
            user = fullfile(getenv('LOCALAPPDATA'), 'GearboxDesigner');
            files = {fullfile(user, 'settings.json'), fullfile(user, 'recovery')};
            before = cellfun(@fileState, files, 'UniformOutput', false);
            app = openShell(tc);
            fig = app.UIFigure;
            tc.verifyEqual(app.SettingsFile, '');
            tc.verifyEqual(app.RecoveryFolder, '');
            tc.verifyEmpty(app.RecoveryTimer);
            enterStudy(app);
            writeRecoveryNow(app);
            app.ChoiceFcn = @(text, options) 2;                    % Kaydetme
            requestClose(app);
            tc.verifyFalse(isvalid(fig));
            tc.verifyEqual(cellfun(@fileState, files, 'UniformOutput', false), before);
        end

        function testErrorReportFromTheWindow(tc)
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            app = openShell(tc);
            tc.verifyEmpty(app.LastError);
            enterStudy(app);
            app.RunFcn = @failingRun;
            compute(app);
            tc.assertNotEmpty(app.LastError);
            tc.verifyEqual(app.LastError.identifier, 'stub:boom');
            D = aboutDialog(app);
            tc.addTeardown(@delete, D);
            tc.verifyEqual(char(D.Figure.Visible), 'off');          % hidden as the window is
            app.SaveFileFcn = @(varargin) deal('report.zip', folder);
            file = writeReport(D);
            tc.verifyEqual(file, fullfile(folder, 'report.zip'));
            names = unzip(file, fullfile(folder, 'unzipped'));
            [~, n, e] = cellfun(@fileparts, names, 'UniformOutput', false);
            tc.verifyEqual(strcat(n, e), {'report.json'});           % no settings file in a hidden window
            R = jsondecode(fileread(names{1}));
            tc.verifyEqual(R.error.identifier, 'stub:boom');
            % the title bar's button opens it too, in place of the one open
            tc.verifyEqual(app.AboutButton.Text, gbd.ui.str('project_about_button', 'tr'));
            press(app.AboutButton);
            tc.verifyFalse(isvalid(D));
            title = gbd.ui.str('project_about_title', 'tr');
            tc.verifyNumElements(findall(groot, 'Type', 'figure', 'Name', title), 1);
            delete(app);
            tc.verifyEmpty(findall(groot, 'Type', 'figure', 'Name', title));      % gone with the window
        end
    end
end

% ---------------------------------------------------------------- helpers

function res = nameless(res, k)
% A result whose trace entry k has no title in Turkish that can be written.
res.trace(k).title_tr = struct();
end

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

function folder = failingFolder(~, ~) %#ok<STOUT>
% A folder dialog that fails.
error('test:folder', 'the dialog failed');
end

function tf = isRed(c)
tf = c(1) > 0.5 && c(2) < 0.35 && c(3) < 0.35;
end

function [ok, why] = statusWhilePrinting(seen, app)
% Stands in for Microsoft Edge: notes the text of the status bar while it prints.
seen('printing') = app.StatusBar.Text; %#ok<NASGU> a handle: the test reads it
[ok, why] = deal(true, '');
end

function [ok, why] = statusDuringPrint(app)
% Stands in for Microsoft Edge while a callback sets a status during the print.
setStatus(app, 'Yeni durum', 'ok');
[ok, why] = deal(true, '');
end

function [ok, why] = failingPrinter(~, ~) %#ok<STOUT>
% Stands in for Microsoft Edge that fails with an error.
error('test:printer', 'the printer failed');
end

function k = answerChoice(asked, text, options, k)
% A question of the window (ChoiceFcn) that notes its text and options and answers k.
asked('text') = text;
asked('options') = options; %#ok<NASGU> a handle: the test reads it
end

function v = valueIn(app, id)
% The value of input id in the window app.
S = inputState(app);
v = S.values.(id);
end

function s = fileState(file)
% Whether file (or a folder) is there, and the names, times and sizes in it.
d = dir(file);
s = struct('there', isfile(file) || isfolder(file), 'names', {sort({d.name})}, ...
    'date', {sort([d.datenum])}, 'bytes', {sort([d.bytes])});
end

function names = copiesIn(folder)
% The names of the recovery copies in folder, sorted.
d = dir(fullfile(folder, 'recovery-*.rgbproj.json'));
names = sort({d.name});
if isempty(names)
    names = {};
end
end

function dead = endedWindowCopy(file, k)
% The recovery copy file made the copy of a window whose process no longer runs (a
% window that ended without closing): renamed with a process id no process has (not
% a multiple of 4, as Windows gives them); k tells such copies apart.
dead = fullfile(fileparts(file), sprintf('recovery-999999999-2000010100000000%d.rgbproj.json', k));
movefile(file, dead);
end
