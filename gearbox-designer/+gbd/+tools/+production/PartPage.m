classdef (Abstract) PartPage < gbd.tools.Page
%PARTPAGE A page of the production group: the parts at the left, one part at the right.
%   P@gbd.tools.production.PartPage(parent, ctx, id) in the constructor of a page draws what all
%   of them have in common; the page then fills Tabs and calls readPlan(P). The page gives
%     showPart(P, it, lang)   shows the part it (an item of gbd.prod.plan), or for it = [] what
%                             its entry "all parts" stands for, in the language lang
%     [state, head, text] = resultOf(P, it, lang)
%                             the result in one line, its state (pass, finding, not_evaluated)
%                             and one or two sentences on it
%   and sets, before readPlan, TableName, the table of gbd.prod.columns Copy takes, OWN,
%   the settings it may reset (gbd.tools.production.ProdState), and HasAll, whether its list
%   starts with "all parts".
%
%   Left: the parts of the design and those entered by hand, each with its quantity, material,
%   blank and what is not right with it; the form for a part by hand; Reset. Right: the name of
%   the part and the result, the exports and the tabs. Every page ends with the tabs Sources and
%   estimates, What is not calculated and How to use it (commonTabs).
%
%   The plan is that of the window's ProdState, the part chosen too: it stays chosen from page
%   to page. A stale design is shown with a line that says so, and nothing is written from it.
%   While the page is hidden it waits; it is brought up to date when it opens.
%
%   Methods, besides those of gbd.tools.Page:
%     choose(P, id)            the part shown; '' for all parts where the page has that entry
%     openForm(P), closeForm(P)
%     id = addPart(P)          the part of the form
%     removePart(P)            the part shown, when it was entered by hand
%     resetPage(P)             the settings of this page as at the start, after a question
%     text = copyTable(P)      the table of this page for the part shown, to the clipboard
%     file = exportExcel(P)    the production workbook (gbd.report.prodWorkbook)
%     file = exportPdf(P)      the production sheet of the part shown (gbd.report.prodSheetHtml)
%   The report and the tables of the page itself are written by the window (document,
%   datasets, exportWhy; gbd.report.pages.production).
%
%     goTo(P, field)           what a warning leads to, '<tool>|<part>|<rule>'

    properties (SetAccess = protected)
        TableName = 'route'     % the table Copy takes
        OWN = {}                % the settings of this page
        HasAll = false
        All = false             % "all parts" is chosen
        Work                    % the grid of the list and the part
        StateLabel              % no design, or inputs changed since
        DesignButton
        List                    % gbd.tools.HtmlPart of the parts
        ListRows = cell(0, 4)   % id, name, facts and note of each part listed
        Title, Headline, Summary
        Buttons = struct()      % copy, excel, pdf, form, add, cancel, remove, reset
        Tabs
        Message
        Form = struct()         % kind, name, qty and Sizes, the fields of a part by hand
        Sources, Coverage       % gbd.tools.TextTable and CoverageTable of the common tabs
    end

    properties (Dependent)
        FormVisible             % the form of a part by hand is open
    end

    properties (Access = protected)
        MessageFcn = []
        IsShown = true
        Rows                    % the grid of the page
        LeftGrid
        FormGrid
        SourceLine
        Flexible = cell(0, 4)   % rows that need a least height (roomFor)
        CoveragePrefix = ''
        Covered = {}            % supported, partial or unsupported, an element per item
    end

    properties (Constant, Access = protected)
        BG = [0.957 0.965 0.976]    % the background of the window (#f4f6f9)
        KINDS = {'gear', 'ring', 'shaft', 'pin', 'carrier', 'housing'}
    end

    methods (Abstract, Access = protected)
        showPart(P, it, lang)
        [state, head, text] = resultOf(P, it, lang)
    end

    methods
        function P = PartPage(parent, ctx, id)
            P@gbd.tools.Page(parent, ctx, id);
            buildFrame(P);
        end

        function tf = get.FormVisible(P)
            tf = P.FormGrid.Visible;
        end

        function relabel(P)
            relabel@gbd.tools.Page(P);
            showForm(P);
            showPlan(P);
            showMessage(P);
        end

        function designChanged(P)
            if P.IsShown
                readPlan(P);
            end
        end

        function shown(P, isShown)
            P.IsShown = isShown;
            if isShown
                P.MessageFcn = [];
                showMessage(P);
                readPlan(P);
            end
        end

        function setInputs(P, ~)
            P.MessageFcn = [];
            P.All = false;
            readPlan(P);
            showMessage(P);
        end

        function S = state(P)
            S = gbd.tools.production.ProdState.of(P.Ctx);
        end

        function it = shownItem(P)
            % The item shown, [] for all parts and without a plan.
            it = [];
            if ~P.All
                it = item(state(P));
            end
        end

        function choose(P, id)
            S = state(P);
            P.MessageFcn = [];                      % it was about what was shown before
            showMessage(P);
            P.All = isempty(id) && P.HasAll;
            if ~isempty(item(S, id))
                select(S, id);
            end
            showPlan(P);
        end

        % ------------------------------------------------------------ a part by hand

        function openForm(P)
            % The form takes the place of the list until the part is added or given up.
            P.LeftGrid.RowHeight([2 4]) = {'0.01x', '3x'};
            P.List.Component.Visible = 'off';
            P.FormGrid.Visible = 'on';
            P.Buttons.form.Enable = 'off';
        end

        function closeForm(P)
            P.LeftGrid.RowHeight([2 4]) = {'3x', 0};
            P.List.Component.Visible = 'on';
            P.FormGrid.Visible = 'off';
            P.Buttons.form.Enable = 'on';
        end

        function id = addPart(P)
            % The part of the form into the plan; '' and the reason when it cannot be made.
            id = '';
            kind = P.Form.kind.Value;
            lang = language(P.Ctx);
            v = struct('name', strtrim(P.Form.name.Value), 'qty', 1);
            fields = [{'qty'}, reshape(fieldnames(P.Form.Sizes), 1, [])];
            handles = [{P.Form.qty}, reshape(struct2cell(P.Form.Sizes), 1, [])];
            T = gbd.prod.manualPart();
            for k = 1:numel(fields)
                h = handles{k};
                h.BackgroundColor = P.WHITE;
                x = gbd.ui.parseNum(h.Value, lang);
                required = k == 1 || T.required(strcmp(T.kind, kind) & strcmp(T.field, fields{k}));
                whole = any(strcmp(fields{k}, {'qty', 'z'}));
                bad = isempty(x) && (required || ~isempty(strtrim(h.Value))) || ~isempty(x) && (~isscalar(x) ...
                    || ~isfinite(x) || whole && (x < 1 || x ~= round(x)) || x < 0 && ~any(strcmp(fields{k}, {'x'})) ...
                    || x == 0 && required && ~strcmp(fields{k}, 'bore'));
                if bad
                    h.BackgroundColor = P.HIGHLIGHT_COLOR;
                    say(P, 'error', 'prodpage_form_bad', sizeName(fields{k}));
                    return
                end
                v.(fields{k}) = x;
            end
            try
                id = addManual(state(P), P.Ctx, kind, v);
            catch err
                if ~startsWith(err.identifier, 'gbd:')
                    rethrow(err);
                end
                say(P, 'error', 'prodpage_form_failed', err.message);
                return
            end
            P.All = false;
            closeForm(P);
            say(P, 'ok', 'prodpage_form_added');
            showPlan(P);
        end

        function removePart(P)
            S = state(P);
            it = shownItem(P);
            if isempty(it) || ~isManual(S, it.part.id)
                return
            end
            removeManual(S, P.Ctx, it.part.id);
            say(P, 'ok', 'prodpage_form_removed');
            showPlan(P);
        end

        function resetPage(P)
            lang = language(P.Ctx);
            if confirmAction(P.Ctx, gbd.ui.str('prodpage_reset_confirm', lang), gbd.ui.str('page_reset', lang))
                reset(state(P), P.Ctx, P.OWN);
                say(P, 'ok', 'prodpage_reset_done');
                showPlan(P);
            end
        end

        % ------------------------------------------------------------ the exports

        function text = copyTable(P)
            text = '';
            if refused(P)
                return
            end
            lang = language(P.Ctx);
            Q = state(P).Q;
            it = shownItem(P);
            if ~isempty(it)
                Q.items = it;
                Q.total.missing = Q.total.missing(strcmp({Q.total.missing.part}, it.part.id));
            end
            lines = cellsOf(Q, P.TableName, lang);
            tab = char(9);
            rows = arrayfun(@(r) strjoin(cellfun(@(c) plain(c, lang), lines(r, :), 'UniformOutput', false), tab), ...
                1:size(lines, 1), 'UniformOutput', false);
            text = strjoin(rows, newline);
            try
                copyText(P.Ctx, text);
            catch err
                say(P, 'error', 'prodpage_copy_failed', err.message);
                text = '';
                return
            end
            say(P, 'ok', 'prodpage_copied', numel(rows) - 1);
        end

        function B = document(P)
            % The report of the part shown (gbd.report.pages.production).
            B = [];
            if isempty(exportWhy(P))
                B = report(P);
            end
        end

        function D = datasets(P)
            % The tables of the page for every part of the plan.
            D = [];
            if isempty(exportWhy(P))
                [~, D] = report(P);
            end
        end

        function id = exportWhy(P)
            % Nothing leaves the page from a stale design or without a plan.
            S = state(P);
            id = '';
            if isempty(S.Q) || isempty(S.Q.items)
                id = 'page_export_no_design';
            elseif ~isempty(S.Parts) && designStale(P.Ctx)
                id = 'page_export_stale';
            end
        end

        function file = exportExcel(P)
            file = write(P, 'prodpage_file_workbook', '.xlsx', ...
                @(f) gbd.report.prodWorkbook(f, state(P).Q, language(P.Ctx)));
        end

        function file = exportPdf(P)
            % The production sheet of the part shown, its HTML in its place when Edge cannot
            % print it.
            file = '';
            it = shownItem(P);
            if refused(P)
                return
            elseif isempty(it)
                say(P, 'error', 'prodpage_pdf_which');
                return
            end
            S = state(P);
            lang = language(P.Ctx);
            k = find(arrayfun(@(i) strcmp(i.part.id, it.part.id), S.Q.items), 1);
            name = [gbd.tools.production.PartPage.sheetName(it.part, lang) '.pdf'];
            asked = char(askSaveFile(P.Ctx, '.pdf', name));
            if isempty(asked)
                return
            end
            try
                [file, ok] = gbd.tools.production.PartPage.printSheet(P.Ctx, S.Q, k, lang, asked);
            catch err
                failedWrite(P, asked, err);
                return
            end
            if ok
                say(P, 'ok', 'prodpage_written', file);
            else
                say(P, 'warning', 'prodpage_no_edge', file);
            end
        end

        function goTo(P, field)
            % The part, on the page, a warning is about.
            t = strsplit(field, '|');
            select(state(P), t{2});
            if strcmp(t{1}, P.Id)
                P.All = false;
                showPlan(P);
            else
                openTool(P.Ctx, t{1});
            end
        end
    end

    methods (Static)
        function s = sheetName(part, lang)
            % The file name of the production sheet of a part, without extension.
            s = part.file;
            if isempty(s)
                s = gbd.cad.asciiName([part.partNo '_' part.(['name_' lang])]);
            end
            s = [s '-' gbd.ui.str('prodpage_file_sheet', lang)];
        end

        function s = keepInView(what)
            % The end of an HTML part that scrolls the element what (a CSS selector) into sight.
            s = ['<script>(function(){var e=document.querySelector("' what '");' ...
                'if(e){setTimeout(function(){e.scrollIntoView({block:"nearest"});},60);}})();</script>'];
        end

        function s = duration(minutes, lang)
            % 16 dakika, 3,5 saat: a rough time in the unit a reader expects.
            if minutes < 90
                s = sprintf(gbd.ui.str('prodpage_minutes', lang), gbd.ui.fmt(max(round(minutes), 1), lang));
            else
                s = sprintf(gbd.ui.str('prodpage_hours', lang), gbd.ui.fmt(minutes / 60, lang, 'Significant', 2));
            end
        end

        function [file, ok] = printSheet(ctx, Q, k, lang, file)
            % The sheet of the part k of Q as file (.pdf); ok false when Edge did not print it,
            % then file is the HTML page written in its place.
            html = gbd.report.prodSheetHtml(Q, k, lang);
            page = [tempname '.html'];
            cleaner = onCleanup(@() deleteIfThere(page));
            gbd.io.writeAtomic(page, html);
            ok = printPdf(ctx, page, file);
            if ~ok
                [folder, name] = fileparts(file);
                file = fullfile(folder, [name '.html']);
                gbd.io.writeAtomic(file, html);
            end
        end
    end

    methods (Access = protected)
        function readPlan(P)
            S = state(P);
            designChanged(S, P.Ctx);
            if ~isempty(S.Failure)
                reportError(P.Ctx, S.Failure);
            end
            showPlan(P);
        end

        function change(P, fcn)
            % A change of the plan by fcn(state), then the page again.
            fcn(state(P));
            showPlan(P);
        end

        function [B, D] = report(P)
            S = state(P);
            it = shownItem(P);
            id = '';
            if ~isempty(it)
                id = it.part.id;
            end
            answer = struct('state', '', 'head', {{'', ''}}, 'text', {{'', ''}});
            langs = {'tr', 'en'};
            for j = 1:2
                [answer.state, answer.head{j}, answer.text{j}] = resultOf(P, it, langs{j});
            end
            Q = S.Q;
            if ~isempty(it)                         % the bolts and nuts belong to no single part
                Q.uncovered = Q.uncovered(ismember({Q.uncovered.part}, {'', id}));
            end
            [B, D] = gbd.report.pages.production(P.Id, S.Q, id, answer, coverageOf(P.CoveragePrefix, P.Covered, Q));
        end

        function showPlan(P)
            notify(P, 'ExportsChanged');
            S = state(P);
            lang = language(P.Ctx);
            has = ~isempty(S.Q) && ~isempty(S.Q.items);
            text = '';
            if isempty(S.Parts)
                text = gbd.ui.str('prodpage_no_design', lang);
                if ~strcmp(S.Why{1}, gbd.ui.str('cadpages_no_design', 'tr'))
                    text = S.Why{1 + strcmp(lang, 'en')};
                end
            elseif designStale(P.Ctx)
                text = gbd.ui.str('cadpages_stale', lang);
            end
            P.StateLabel.Text = text;
            on = matlab.lang.OnOffSwitchState(~isempty(text));
            P.StateLabel.Parent.Visible = on;
            heights = {0, 'fit'};
            P.Rows.RowHeight{2} = heights{1 + ~isempty(text)};
            showList(P, S, lang);
            it = shownItem(P);
            P.Tabs.Visible = matlab.lang.OnOffSwitchState(has);
            for b = {'copy', 'excel', 'pdf'}
                P.Buttons.(b{1}).Enable = P.Tabs.Visible;
            end
            byHand = ~isempty(it) && isManual(S, it.part.id);
            P.Buttons.remove.Visible = matlab.lang.OnOffSwitchState(byHand);
            P.LeftGrid.RowHeight{5} = heights{1 + byHand};
            changed = any(cellfun(@(n) isSet(S, n), P.OWN));
            P.Buttons.reset.Enable = matlab.lang.OnOffSwitchState(changed);
            P.Buttons.reset.Visible = matlab.lang.OnOffSwitchState(~isempty(P.OWN));
            P.LeftGrid.RowHeight{6} = heights{1 + ~isempty(P.OWN)};
            if ~has
                [P.Title.Text, P.Summary.Text] = deal('');
                P.Headline.Text = gbd.ui.str('prodpage_nothing', lang);
                P.Headline.FontColor = P.MUTED;
                return
            end
            P.Title.Text = gbd.ui.str('prodpage_all', lang);
            if ~isempty(it)
                P.Title.Text = headOf(it, lang);
            end
            [result, head, more] = resultOf(P, it, lang);
            colors = struct('pass', P.GREEN, 'finding', P.RED, 'not_evaluated', P.AMBER);
            P.Headline.Text = head;
            P.Headline.FontColor = colors.(result);
            P.Summary.Text = more;
            showPart(P, it, lang);
            showSources(P, S, it, lang);
            fitRows(P);
        end

        % ------------------------------------------------------------ building

        function g = row(P, parent, widths)
            g = uigridlayout(parent, [1 numel(widths)], 'ColumnWidth', widths, 'RowHeight', {'fit'}, ...
                'Padding', [0 0 0 0], 'ColumnSpacing', 8, 'BackgroundColor', P.BG);
        end

        function b = button(P, parent, key, tip, fcn)
            b = uibutton(parent, 'ButtonPushedFcn', @(~, ~) safely(P, fcn));
            bindText(P, b, 'Text', key);
            if ~isempty(tip)
                bindText(P, b, 'Tooltip', tip);
            end
        end

        function h = label(P, parent, key)
            h = uilabel(parent, 'WordWrap', 'on', 'FontColor', P.INK, 'Text', '');
            if nargin > 2
                bindText(P, h, 'Text', key);
            end
        end

        function [g, t] = tab(P, key, rows)
            % A tab with a grid of these row heights.
            t = uitab(P.Tabs, 'BackgroundColor', P.BG);
            bindText(P, t, 'Title', key);
            g = uigridlayout(t, [numel(rows) 1], 'RowHeight', rows, 'Padding', [10 10 10 10], ...
                'RowSpacing', 8, 'BackgroundColor', P.BG);
        end

        function roomFor(P, g, k, least, others)
            % Row k of the grid g of a tab fills it, but is never lower than least pixels: where
            % the tab has less than that beside the others pixels of its other rows, the grid
            % scrolls.
            P.Flexible = [P.Flexible; {g, k, least, others}];
        end

        function fitRows(P)
            % The rows for the height of the tabs. In a low window the sentences on top of the
            % page make room for the part (the title of the window has the same in short).
            % At its first opening the page still has the height of an empty panel, far less than
            % that of the window. Nothing is judged by it: the tabs tell when they have theirs.
            % A page taken out of the window has no height to judge by either.
            window = ancestor(P.Root, 'figure');
            if isempty(window) || P.Root.Position(4) < window.Position(4) / 2
                return
            end
            if P.Tabs.Position(4) > 60 && P.Tabs.Position(4) < 330
                P.Rows.RowHeight{1} = 0;
            elseif P.Tabs.Position(4) > 400
                P.Rows.RowHeight{1} = 'fit';
            end
            for q = P.Flexible.'
                [g, k, least, others] = q{:};
                if ~isvalid(g)
                    continue
                end
                height = '1x';
                if P.Tabs.Position(4) > 60 && P.Tabs.Position(4) - 50 < least + others
                    height = least;
                end
                if ~isequal(g.RowHeight{k}, height)
                    g.Scrollable = matlab.lang.OnOffSwitchState(isnumeric(height));
                    g.RowHeight{k} = height;
                end
            end
        end

        function commonTabs(P, prefix, covered)
            % The last tabs of every page; the texts of the page are the rows <prefix>_guide_k,
            % <prefix>_cov_k_item and _reason; covered has the state of each of its items.
            P.CoveragePrefix = [prefix '_cov_'];
            P.Covered = covered;
            g = tab(P, 'prodpage_tab_sources', {'fit', '1x'});
            P.SourceLine = label(P, g);
            P.Sources = gbd.tools.TextTable(g, {'main', 'state', 'text'});
            g = tab(P, 'prodpage_tab_coverage', {'1x'});
            P.Coverage = gbd.tools.CoverageTable(g);
            t = uitab(P.Tabs, 'BackgroundColor', P.WHITE);
            bindText(P, t, 'Title', 'cadpages_tab_guide');
            g = uigridlayout(t, [1 1], 'RowHeight', {'fit'}, 'Scrollable', 'on', 'BackgroundColor', P.WHITE);
            h = uilabel(g, 'WordWrap', 'on', 'FontColor', P.INK, 'VerticalAlignment', 'top');
            bind(P, h, 'Text', @(lang) guideLines([prefix '_guide_'], lang));
        end

        % ------------------------------------------------------------ messages

        function say(P, tone, key, varargin)
            % The line below the page and the status bar of the window.
            text = gbd.calc.shared.say(key, varargin{:});
            colors = struct('ok', P.GREEN, 'info', P.INK, 'warning', P.AMBER, 'error', P.RED);
            P.MessageFcn = @(lang) text{1 + strcmp(lang, 'en')};
            P.Message.FontColor = colors.(tone);
            showMessage(P);
            if strcmp(tone, 'warning')
                tone = 'info';
            end
            setStatus(P.Ctx, P.Message.Text, tone);
        end

        function showMessage(P)
            heights = {0, 'fit'};
            P.Rows.RowHeight{4} = heights{1 + ~isempty(P.MessageFcn)};
            if ~isempty(P.MessageFcn)
                P.Message.Text = P.MessageFcn(language(P.Ctx));
            end
        end

        function tf = refused(P)
            % Nothing leaves the page from a stale design or without a plan.
            S = state(P);
            tf = true;
            if isempty(S.Q)
                say(P, 'error', 'prodpage_refused_none');
            elseif ~isempty(S.Parts) && designStale(P.Ctx)
                say(P, 'error', 'prodpage_refused_stale');
            else
                tf = false;
            end
        end

        function file = write(P, nameKey, ext, fcn)
            % fcn(file) for the file the user names; '' when refused, given up or failed.
            file = '';
            if refused(P)
                return
            end
            name = [gbd.cad.asciiName([projectOf(state(P)) ' ' gbd.ui.str(nameKey, language(P.Ctx))]) ext];
            asked = char(askSaveFile(P.Ctx, ext, name));
            if isempty(asked)
                return
            end
            try
                fcn(asked);
            catch err
                failedWrite(P, asked, err);
                return
            end
            file = asked;
            say(P, 'ok', 'prodpage_written', file);
        end

        function failedWrite(P, file, err)
            if ~strcmp(err.identifier, 'gbd:io:write')
                rethrow(err);
            end
            say(P, 'error', 'prodpage_write_failed', file);
        end

        function safely(P, fcn)
            try
                fcn();
            catch err
                if isvalid(P)
                    reportError(P.Ctx, err);
                end
            end
        end
    end

    methods (Access = private)
        function buildFrame(P)
            g = uigridlayout(P.Root, [4 1], 'RowHeight', {'fit', 'fit', '1x', 0}, 'Padding', [14 10 14 10], ...
                'RowSpacing', 8, 'BackgroundColor', P.BG);
            P.Rows = g;
            h = uilabel(g, 'WordWrap', 'on', 'FontSize', 12.5, 'FontColor', P.MUTED);
            bindText(P, h, 'Text', ['prodpage_intro_' char(extractAfter(P.Id, 'production.'))]);
            top = row(P, g, {'1x', 'fit'});
            P.StateLabel = uilabel(top, 'WordWrap', 'on', 'FontColor', P.AMBER, 'Text', '');
            P.DesignButton = button(P, top, 'cadpages_go_design', '', @() openTool(P.Ctx, 'design.engine'));
            P.Work = uigridlayout(g, [1 2], 'ColumnWidth', {'1x', '2.8x'}, 'RowHeight', {'1x'}, ...
                'Padding', [0 0 0 0], 'ColumnSpacing', 14, 'BackgroundColor', P.BG);
            P.Message = label(P, g);

            % ---- left: the parts
            L = uigridlayout(P.Work, [6 1], 'RowHeight', {'fit', '3x', 'fit', 0, 'fit', 'fit'}, ...
                'Padding', [0 0 0 0], 'RowSpacing', 6, 'BackgroundColor', P.BG);
            P.LeftGrid = L;
            h = label(P, L, 'prodpage_parts');
            set(h, 'FontWeight', 'bold', 'FontSize', 13);
            P.List = gbd.tools.HtmlPart(L, @(id) safely(P, @() picked(P, id)));
            P.Buttons.form = button(P, L, 'prodpage_form_open', 'prodpage_form_open_tip', @() openForm(P));
            buildForm(P, L);
            P.Buttons.remove = button(P, L, 'prodpage_form_remove', 'prodpage_form_remove_tip', @() removePart(P));
            P.Buttons.reset = button(P, L, 'prodpage_reset', 'prodpage_reset_tip', @() resetPage(P));

            % ---- right: the part
            R = uigridlayout(P.Work, [5 1], 'RowHeight', {'fit', 'fit', 'fit', 'fit', '1x'}, 'Padding', [0 0 0 0], ...
                'RowSpacing', 5, 'BackgroundColor', P.BG);
            P.Title = uilabel(R, 'Text', '', 'WordWrap', 'on', 'FontColor', P.MUTED);
            P.Headline = uilabel(R, 'Text', '', 'WordWrap', 'on', 'FontSize', 18, 'FontWeight', 'bold');
            P.Summary = label(P, R);
            r = row(P, R, {'fit', 'fit', 'fit', '1x'});
            P.Buttons.copy = button(P, r, 'prodpage_copy', 'prodpage_copy_tip', @() copyTable(P));
            P.Buttons.excel = button(P, r, 'prodpage_excel', 'prodpage_excel_tip', @() exportExcel(P));
            P.Buttons.pdf = button(P, r, 'prodpage_pdf', 'prodpage_pdf_tip', @() exportPdf(P));
            P.Tabs = uitabgroup(R, 'AutoResizeChildren', 'off', 'SizeChangedFcn', @(~, ~) fitRows(P));
        end

        function buildForm(P, parent)
            % The form of a part by hand: what it is, how many, and the sizes of its kind.
            g = uigridlayout(parent, [2 1], 'RowHeight', {'1x', 'fit'}, 'Padding', [6 6 6 6], ...
                'RowSpacing', 6, 'BackgroundColor', P.WHITE, 'Visible', 'off');
            P.FormGrid = g;
            top = uigridlayout(g, [7 1], 'RowHeight', repmat({'fit'}, 1, 7), 'Padding', [0 0 4 0], ...
                'RowSpacing', 2, 'Scrollable', 'on', 'BackgroundColor', P.WHITE);
            label(P, top, 'prodpage_form_kind');
            P.Form.kind = uidropdown(top, 'ItemsData', P.KINDS, 'Items', P.KINDS, ...
                'ValueChangedFcn', @(~, ~) safely(P, @() showForm(P)));
            label(P, top, 'prodpage_form_name');
            P.Form.name = uieditfield(top, 'text');
            label(P, top, 'prodpage_form_qty');
            P.Form.qty = uieditfield(top, 'text', 'Value', '1');
            P.Form.SizeGrid = uigridlayout(top, [1 1], 'RowHeight', {'fit'}, 'Padding', [0 0 0 0], 'RowSpacing', 2, ...
                'BackgroundColor', P.WHITE);
            P.Form.Sizes = struct();
            r = uigridlayout(g, [1 2], 'ColumnWidth', {'1x', '1x'}, 'RowHeight', {'fit'}, 'Padding', [0 0 0 0], ...
                'BackgroundColor', P.WHITE);
            P.Buttons.add = button(P, r, 'prodpage_form_add', '', @() addPart(P));
            set(P.Buttons.add, 'BackgroundColor', P.BLUE, 'FontColor', P.WHITE, 'FontWeight', 'bold');
            P.Buttons.cancel = button(P, r, 'ui_cancel', '', @() closeForm(P));
            showForm(P);
        end

        function showForm(P)
            % The kinds in words, and the sizes of the kind chosen with what they are.
            lang = language(P.Ctx);
            kind = P.Form.kind.Value;
            P.Form.kind.Items = cellfun(@(k) gbd.ui.str(['production_kind_' k], lang), P.KINDS, 'UniformOutput', false);
            T = gbd.prod.manualPart();
            T = T(strcmp(T.kind, kind), :);
            old = P.Form.Sizes;
            values = struct();
            for f = reshape(fieldnames(old), 1, [])
                values.(f{1}) = old.(f{1}).Value;
            end
            g = P.Form.SizeGrid;
            delete(g.Children);
            g.RowHeight = repmat({'fit'}, 1, 2 * height(T));
            g.ColumnWidth = {'1x'};
            P.Form.Sizes = struct();
            for k = 1:height(T)
                name = sizeName(T.field{k});
                text = name{1 + strcmp(lang, 'en')};
                if ~strcmp(T.unit{k}, '–')
                    text = [text ' (' T.unit{k} ')']; %#ok<AGROW>
                end
                if ~T.required(k)
                    text = [text ', ' gbd.ui.str('prodpage_form_optional', lang)]; %#ok<AGROW>
                end
                uilabel(g, 'Text', text, 'WordWrap', 'on', 'FontColor', P.INK);
                f = uieditfield(g, 'text', 'HorizontalAlignment', 'right');
                if isfield(values, T.field{k})
                    f.Value = values.(T.field{k});
                end
                P.Form.Sizes.(T.field{k}) = f;
            end
        end

        function picked(P, id)
            if strcmp(id, 'all')
                id = '';
            end
            choose(P, id);
        end

        function showList(P, S, lang)
            % The parts as lines to click: name, quantity, material, blank and what is wrong.
            P.ListRows = cell(0, 4);
            cards = {};
            if ~isempty(S.Q)
                if P.HasAll && ~isempty(S.Q.items)
                    cards{1} = card('all', gbd.ui.str('prodpage_all', lang), '', '', '', P.All);
                end
                for it = S.Q.items
                    n = numel(warningsOf(S, it.part.id));
                    [note, class] = deal('', '');
                    if isempty(it.route.ops)
                        note = gbd.ui.str('production_state_not_evaluated', lang);
                        class = 'not_evaluated';
                    elseif n > 0
                        note = sprintf(gbd.ui.str('prodpage_list_problems', lang), gbd.ui.fmt(n, lang));
                        class = 'finding';
                    end
                    facts = factsOf(it, lang);
                    name = it.part.(['name_' lang]);
                    P.ListRows(end + 1, :) = {it.part.id, name, facts, note};
                    on = ~P.All && strcmp(it.part.id, S.Selected);
                    cards{end + 1} = card(it.part.id, name, facts, note, class, on); %#ok<AGROW>
                end
            end
            if isempty(cards)
                cards = {['<p class="none">' gbd.ui.esc(gbd.ui.str('prodpage_list_none', lang)) '</p>']};
            end
            show(P.List, [cards{:}, gbd.tools.production.PartPage.keepInView('.line.on')], listCss(), ...
                @(~) 40 * numel(cards));
        end

        function showSources(P, S, it, lang)
            % What the numbers of the part rest on, and what the plan leaves out.
            if isempty(P.Sources)
                return
            end
            Q = S.Q;
            if ~isempty(it)
                Q.items = it;
            end
            C = gbd.prod.rows(Q, 'sources', lang);
            C = C(~cellfun(@isempty, C(:, 5)), 3:5);
            [~, k] = unique(strcat(C(:, 1), '|', C(:, 2)), 'stable');
            C = C(k, :);
            classes = repmat({'pass'}, 1, size(C, 1));
            words = {'assumption', 'not_evaluated'; 'missing', 'finding'};
            for w = words.'
                classes(strcmp(C(:, 3), gbd.ui.str(['production_basis_' w{1}], lang))) = w(2);
            end
            [~, order] = sort(strcmp(classes, 'pass'));      % the estimates first
            heads = cellfun(@(id) gbd.ui.str(['production_col_' id], lang), {'group', 'basis', 'source'}, ...
                'UniformOutput', false);
            n = nnz(strcmp(classes, 'not_evaluated'));
            P.SourceLine.Text = sprintf(gbd.ui.str('prodpage_sources_line', lang), gbd.ui.fmt(size(C, 1), lang), ...
                gbd.ui.fmt(n, lang), gbd.ui.fmt(nnz(strcmp(classes, 'finding')), lang));
            show(P.Sources, heads, C(order, [1 3 2]), classes(order));
            update(P.Coverage, coverageOf(P.CoveragePrefix, P.Covered, S.Q), lang);
        end
    end
end

% ================================================================ local functions

function s = card(id, name, facts, note, class, on)
% One line of the list.
s = sprintf(['<div class="line%s" data-click="%s" tabindex="0"><p class="name">%s</p><p class="muted">%s</p>' ...
    '%s</div>'], repmat(' on', 1, on), id, gbd.ui.esc(name), gbd.ui.esc(facts), pill(note, class));
end

function s = pill(note, class)
s = '';
if ~isempty(note)
    s = sprintf('<p><span class="pill %s">%s</span></p>', class, gbd.ui.esc(note));
end
end

function s = listCss()
s = ['p{margin:0}.none{color:#5b6675;padding:6px}#all{background:#fff;border:1px solid #dfe4ea;border-radius:8px;overflow:hidden}' ...
    '.line{padding:6px 10px;border-bottom:1px solid #eef0f3;cursor:pointer;border-left:4px solid transparent}' ...
    '.line:hover,.line:focus{background:#f2f6fb;outline:none}.line.on{background:#e6effa;border-left-color:#1b5ca8}' ...
    '.name{font-weight:600}.muted{font-size:12px}.pill{font-size:11.5px;font-weight:600;border-radius:9px;padding:0 8px}'];
end

function s = headOf(it, lang)
% The part shown: number, name and what it is.
t = {it.part.(['name_' lang]), it.part.partNo, factsOf(it, lang)};
s = strjoin(t(~cellfun(@isempty, t)), '  ·  ');
end

function s = factsOf(it, lang)
% 4 adet, Pyrowear 53, çubuk
t = {sprintf(gbd.ui.str('prodpage_pieces', lang), gbd.ui.fmt(it.part.qty, lang))};
if ~isempty(it.grade)
    t{end + 1} = it.grade.name;
elseif ~isempty(it.part.bearing) && ~isempty(it.part.bearing.designation)
    t{end + 1} = it.part.bearing.designation;
end
t{end + 1} = gbd.ui.str(gbd.prod.blankKey(it), lang);
s = strjoin(t, ', ');
end

function C = cellsOf(Q, name, lang)
% A table of the plan with its headings; states in words, unknown numbers empty.
W = gbd.prod.columns(name);
C = gbd.prod.rows(Q, name, lang);
for k = find(strcmp({W.type}, 'state'))
    C(:, k) = cellfun(@(s) gbd.ui.str(['production_state_' s], lang), C(:, k), 'UniformOutput', false);
end
C(cellfun(@(c) isnumeric(c) && isscalar(c) && isnan(c), C)) = {''};
C = [{W.(['label_' lang])}; C];
end

function s = plain(c, lang)
if isnumeric(c)
    s = gbd.ui.fmt(c, lang);
else
    s = regexprep(char(c), '\s+', ' ');
end
end

function name = projectOf(S)
name = S.Q.project;
if isempty(name)
    name = 'RGB';
end
end

function t = sizeName(field)
t = gbd.calc.shared.say(['prodpage_size_' field]);
end

function K = coverageOf(prefix, states, Q)
% What a page does and does not do, then what the plan leaves out.
K = struct('item_tr', {}, 'item_en', {}, 'state', {}, 'reason_tr', {}, 'reason_en', {});
for k = 1:numel(states)
    item = gbd.calc.shared.say(sprintf('%s%d_item', prefix, k));
    why = gbd.calc.shared.say(sprintf('%s%d_reason', prefix, k));
    K(end + 1) = struct('item_tr', item{1}, 'item_en', item{2}, 'state', states{k}, 'reason_tr', why{1}, ...
        'reason_en', why{2}); %#ok<AGROW>
end
for u = reshape(Q.uncovered, 1, [])
    K(end + 1) = struct('item_tr', u.name_tr, 'item_en', u.name_en, 'state', 'unsupported', ...
        'reason_tr', u.reason_tr, 'reason_en', u.reason_en); %#ok<AGROW>
end
end

function lines = guideLines(prefix, lang)
T = gbd.ui.str(lang);
lines = {};
k = 1;
while isfield(T, sprintf('%s%d', prefix, k))
    lines = [lines, {T.(sprintf('%s%d', prefix, k)), ''}]; %#ok<AGROW>
    k = k + 1;
end
end

function deleteIfThere(file)
if isfile(file)
    delete(file);
end
end
