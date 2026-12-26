classdef PackagePage < gbd.tools.Page
%PACKAGEPAGE The page of the tool Create production package (Üretim paketi oluştur), reports.package.
%   P = gbd.tools.reports.PackagePage(parent, ctx)
%   P = gbd.tools.reports.PackagePage(parent, ctx, staging)   the folder the CATIA scripts are
%                                                             written in on their way (tests)
%
%   Every output of the design in one folder (gbd.prod.writePackage). Its tabs:
%     Contents   a line per kind of output with a box to tick: its folder, how many files it
%                will have, or why it cannot be in the package; the output folder, Create, Stop
%                and, afterwards, the button that opens the folder
%     Result     the files of the last package as they were read back (gbd.prod.checkPackage):
%                those with a problem first, then what is not in it, each with the reason, then
%                one line for the files of a kind the app does not read, then the others
%     How to use it
%   The package takes what the other pages have: the parts as ticked on the page of the part
%   models, the results of the calculators, the production plan with the changes of the user,
%   the files of the last CATIA job when it was made for these parts. CATIA is not started.
%   Nothing is written from a design whose inputs have changed.
%
%   Methods, besides those of gbd.tools.Page:
%     tick(P, group, tf)       a kind of output (gbd.prod.packageItems()) in or out
%     folder = create(P)       the package; '' when refused, given up or stopped
%     stopWriting(P)

    properties (SetAccess = private)
        Tabs
        StateLabel
        DesignButton
        FolderField
        Buttons = struct()      % folder, create, stop, open
        Table                   % uitable: tick, content, folder, files
        Groups                  % gbd.prod.packageItems()
        Items = []              % gbd.prod.packageItems of what the window holds
        Left = {}               % the groups not ticked
        Message
        ResultLabel
        Files                   % gbd.tools.TextTable of the result
        Last = []               % the last result of gbd.prod.writePackage
        Busy = false
    end

    properties (Access = private)
        Staging = ''
        Rows
        Cancelled = false
        MessageFcn = []
        IsShown = true
    end

    properties (Constant, Access = private)
        BG = [0.957 0.965 0.976]
    end

    methods
        function P = PackagePage(parent, ctx, staging)
            P@gbd.tools.Page(parent, ctx, 'reports.package');
            if nargin > 2
                P.Staging = staging;
            end
            P.Groups = gbd.prod.packageItems();
            build(P);
            readItems(P);
        end

        function relabel(P)
            relabel@gbd.tools.Page(P);
            readItems(P);
            showResult(P);
            showMessage(P);
        end

        function designChanged(P)
            if P.IsShown
                readItems(P);
            end
        end

        function shown(P, isShown)
            P.IsShown = isShown;
            if isShown
                readItems(P);
            end
        end

        function setInputs(P, ~)
            readItems(P);
        end

        function B = document(P)
            % What the package holds, and the list of the last one (gbd.report.pages.package).
            B = gbd.report.pages.package(P.Items, P.Last);
        end

        function D = datasets(P)
            [~, D] = gbd.report.pages.package(P.Items, P.Last);
        end

        function id = exportWhy(P)
            id = designWhy(P, true);
            if isempty(id) && isempty(P.Items)
                id = 'page_export_no_design';
            end
        end

        function tick(P, group, tf)
            P.Left = setdiff(P.Left, {group}, 'stable');
            if ~tf
                P.Left{end + 1} = group;
            end
            showItems(P);
        end

        function folder = create(P)
            folder = '';
            readItems(P);
            if isempty(P.Items) || all(~cellfun(@isempty, {P.Items.skip_tr}))
                say(P, 'error', 'package_refused_none');
                return
            elseif ~isempty(designResult(P.Ctx)) && designStale(P.Ctx)
                say(P, 'error', 'prodpage_refused_stale');
                return
            end
            L = P.Items;
            left = ismember({L.group}, P.Left);
            why = gbd.calc.shared.say('package_not_chosen');
            [~, first] = unique({L.group}, 'stable');
            L(left & ~ismember(1:numel(L), first)) = [];        % one line for a group left out
            for k = find(ismember({L.group}, P.Left))
                [L(k).skip_tr, L(k).skip_en, L(k).file] = deal(why{1}, why{2}, '');
            end
            root = char(outputFolder(P.Ctx));
            if isempty(root) || ~isfolder(root)
                root = char(chooseOutputFolder(P.Ctx));
                P.FolderField.Value = root;
            end
            if isempty(root)
                return
            end
            S = gbd.tools.production.ProdState.of(P.Ctx);
            [P.Busy, P.Cancelled] = deal(true, false);
            showButtons(P);
            done = onCleanup(@() ended(P));
            try
                r = gbd.prod.writePackage(root, L, struct('lang', language(P.Ctx), 'project', S.Q.project, ...
                    'design', S.Q.design_line, 'progress', @(k, n, it) progress(P, k, n, it), 'cancel', @() cancelled(P)));
            catch err
                if ~strcmp(err.identifier, 'gbd:io:write')
                    rethrow(err);
                end
                say(P, 'error', 'cadpages_write_failed', root);
                return
            end
            if ~isvalid(P)
                return
            end
            if r.cancelled
                say(P, 'warning', 'package_stopped');
                return
            end
            P.Last = r;
            folder = r.folder;
            for e = r.errors
                if ~startsWith(e{1}.identifier, 'gbd:')
                    reportError(P.Ctx, e{1});
                end
            end
            n = nnz(strcmp({r.rows.state}, 'written'));
            gone = nnz(strcmp({r.rows.state}, 'skipped'));
            bad = nnz(strcmp({r.checks.state}, 'finding'));
            showResult(P);
            if bad > 0
                say(P, 'error', 'package_done_bad', n, bad);
                P.Tabs.SelectedTab = P.Tabs.Children(2);
            elseif gone > 0
                say(P, 'ok', 'package_done_some', n, gone, folder);
            else
                say(P, 'ok', 'package_done', n, folder);
            end
        end

        function stopWriting(P)
            P.Cancelled = true;
            say(P, 'info', 'package_stopping');
        end
    end

    methods (Access = private)
        function build(P)
            g = uigridlayout(P.Root, [4 1], 'RowHeight', {'fit', 0, '1x', 0}, 'Padding', [14 10 14 10], ...
                'RowSpacing', 8, 'BackgroundColor', P.BG);
            P.Rows = g;
            h = uilabel(g, 'WordWrap', 'on', 'FontSize', 12.5, 'FontColor', P.MUTED);
            bindText(P, h, 'Text', 'package_intro');
            r = row(P, g, {'1x', 'fit'});
            P.StateLabel = uilabel(r, 'WordWrap', 'on', 'FontColor', P.AMBER, 'Text', '');
            P.DesignButton = button(P, r, 'cadpages_go_design', '', @() openTool(P.Ctx, 'design.engine'));
            P.Tabs = uitabgroup(g);
            P.Message = uilabel(g, 'Text', '', 'WordWrap', 'on');

            t = uitab(P.Tabs, 'BackgroundColor', P.BG);
            bindText(P, t, 'Title', 'package_tab_contents');
            w = uigridlayout(t, [3 1], 'RowHeight', {'fit', 'fit', '1x'}, 'Padding', [10 10 10 10], 'RowSpacing', 8, ...
                'BackgroundColor', P.BG);
            r = row(P, w, {'fit', '1x', 'fit'});
            h = uilabel(r, 'FontColor', P.INK);
            bindText(P, h, 'Text', 'cadpages_folder');
            P.FolderField = uieditfield(r, 'text', 'Editable', 'off');
            bindText(P, P.FolderField, 'Placeholder', 'ui_out_folder_none');
            P.Buttons.folder = button(P, r, 'ui_out_choose', '', @() chooseFolder(P));
            r = row(P, w, {'fit', 'fit', 'fit', '1x'});
            P.Buttons.create = button(P, r, 'package_create', 'package_create_tip', @() create(P));
            set(P.Buttons.create, 'BackgroundColor', P.BLUE, 'FontColor', P.WHITE, 'FontWeight', 'bold');
            P.Buttons.stop = button(P, r, 'cadpages_stop', 'package_stop_tip', @() stopWriting(P));
            P.Buttons.open = button(P, r, 'cadpages_open_folder', '', @() winopen(P.Last.folder));
            P.Table = uitable(w, 'RowName', {}, 'FontSize', 12, 'ColumnEditable', [true false false false], ...
                'ColumnWidth', {50, '2x', 90, '3x'}, 'CellEditCallback', @(~, e) safely(P, @() ...
                tick(P, P.Groups(e.Indices(1)).id, e.NewData)));
            bind(P, P.Table, 'ColumnName', @(lang) cellfun(@(k) gbd.ui.str(['package_col_' k], lang), ...
                {'take', 'content', 'folder', 'files'}, 'UniformOutput', false));

            t = uitab(P.Tabs, 'BackgroundColor', P.BG);
            bindText(P, t, 'Title', 'package_tab_result');
            w = uigridlayout(t, [2 1], 'RowHeight', {'fit', '1x'}, 'Padding', [10 10 10 10], 'RowSpacing', 8, ...
                'BackgroundColor', P.BG);
            P.ResultLabel = uilabel(w, 'Text', '', 'WordWrap', 'on', 'FontColor', P.INK);
            P.Files = gbd.tools.TextTable(w, {'main', 'state', 'text'});

            t = uitab(P.Tabs, 'BackgroundColor', P.WHITE);
            bindText(P, t, 'Title', 'cadpages_tab_guide');
            w = uigridlayout(t, [1 1], 'RowHeight', {'fit'}, 'Scrollable', 'on', 'BackgroundColor', P.WHITE);
            h = uilabel(w, 'WordWrap', 'on', 'FontColor', P.INK, 'VerticalAlignment', 'top');
            bind(P, h, 'Text', @guideLines);
            showResult(P);
        end

        function readItems(P)
            % What the package would hold now.
            S = gbd.tools.production.ProdState.of(P.Ctx);
            designChanged(S, P.Ctx);
            if ~isempty(S.Failure)
                reportError(P.Ctx, S.Failure);
            end
            lang = language(P.Ctx);
            res = designResult(P.Ctx);
            has = isstruct(res) && isfield(res, 'ok') && isequal(res.ok, true) && ~isempty(S.Parts);
            J = gbd.tools.cad.JobState.of(P.Ctx);
            C = struct('res', [], 'plan', [], 'production', S.Q, 'job', J.Job, 'jobIsCurrent', false, ...
                'compare', J.Compare, 'project', [], 'calcs', calculators(P), ...
                'sensitivity', toolResult(P.Ctx, 'design.sensitivity'), 'status', [], 'failures', [], 'handbook', [], ...
                'print', @(html, pdf) printPdf(P.Ctx, html, pdf), 'staging', P.Staging);
            if has
                C.res = res;
                C.status = @() gbd.status.now(P.Ctx);
                check = designCheck(P.Ctx);
                C.failures = @() gbd.failure.analysis(res, check);
                C.project = projectOf(P, res);
                C.jobIsCurrent = ~isempty(J.Job) && isCurrent(J);
                if ~isempty(J.Plan.parts)
                    C.plan = J.Plan;
                    C.handbook = @() maintenanceOf(P.Ctx, res, gbd.cad.agb.without(J.All));
                end
            end
            P.Items = gbd.prod.packageItems(C, lang);
            text = '';
            if ~has
                text = gbd.ui.str('package_no_design_line', lang);
            elseif designStale(P.Ctx)
                text = gbd.ui.str('cadpages_stale', lang);
            end
            P.StateLabel.Text = text;
            heights = {0, 'fit'};
            P.Rows.RowHeight{2} = heights{1 + ~isempty(text)};
            P.StateLabel.Parent.Visible = matlab.lang.OnOffSwitchState(~isempty(text));
            P.FolderField.Value = char(outputFolder(P.Ctx));
            showItems(P);
            showButtons(P);
            notify(P, 'ExportsChanged');
        end

        function showItems(P)
            lang = language(P.Ctx);
            G = P.Groups;
            data = cell(numel(G), 4);
            gone = false(1, numel(G));
            for k = 1:numel(G)
                mine = P.Items(strcmp({P.Items.group}, G(k).id));
                some = mine(cellfun(@isempty, {mine.skip_tr}));
                gone(k) = isempty(some);
                if gone(k)
                    text = strjoin(unique({mine.(['skip_' lang])}, 'stable'), ' ');
                elseif strcmp(G(k).id, 'scripts')
                    text = gbd.ui.str('package_files_scripts', lang);
                else
                    text = sprintf(gbd.ui.str('package_files', lang), gbd.ui.fmt(numel(some), lang));
                    odd = mine(~cellfun(@isempty, {mine.skip_tr}));
                    if ~isempty(odd)
                        text = [text ' ' odd(1).(['skip_' lang])]; %#ok<AGROW>
                    end
                end
                data(k, :) = {~gone(k) && ~ismember(G(k).id, P.Left), gbd.ui.str(['package_group_' G(k).id], lang), ...
                    G(k).folder, text};
            end
            P.Table.Data = data;
            removeStyle(P.Table);
            if any(gone)
                addStyle(P.Table, uistyle('FontColor', P.AMBER), 'cell', [find(gone).', repmat(4, nnz(gone), 1)]);
            end
        end

        function showResult(P)
            lang = language(P.Ctx);
            data = cell(0, 3);
            classes = {};
            P.ResultLabel.Text = gbd.ui.str('package_result_none', lang);
            if ~isempty(P.Last)
                C = P.Last.checks;
                bad = C(strcmp({C.state}, 'finding'));
                read = C(strcmp({C.state}, 'pass'));
                closed = C(strcmp({C.reason_tr}, gbd.ui.str('readback_no_reader', 'tr')));
                gone = P.Last.rows(strcmp({P.Last.rows.state}, 'skipped'));
                put = @(c, word) {c.(['label_' lang]), gbd.ui.str(word, lang), c.(['reason_' lang])};
                for c = bad
                    data(end + 1, :) = put(c, 'package_state_bad'); %#ok<AGROW>
                end
                for q = gone
                    name = q.file;
                    if isempty(name) && ~isempty(q.group)
                        name = gbd.ui.str(['package_group_' q.group], lang);
                    end
                    data(end + 1, :) = {strtrim([q.folder '/ ' name]), gbd.ui.str('package_state_gone', lang), ...
                        q.(['reason_' lang])}; %#ok<AGROW>
                end
                if ~isempty(closed)
                    data(end + 1, :) = {sprintf(gbd.ui.str('package_closed', lang), gbd.ui.fmt(numel(closed), lang)), ...
                        gbd.ui.str('package_state_size', lang), gbd.ui.str('package_closed_why', lang)};
                end
                for c = read
                    data(end + 1, :) = put(c, 'package_state_read'); %#ok<AGROW>
                end
                classes = [repmat({'finding'}, 1, numel(bad)), repmat({'not_evaluated'}, 1, numel(gone)), ...
                    repmat({'pass'}, 1, ~isempty(closed) + numel(read))];
                P.ResultLabel.Text = sprintf(gbd.ui.str('package_result', lang), P.Last.folder);
            end
            show(P.Files, cellfun(@(k) gbd.ui.str(k, lang), {'package_col_content', 'production_col_state', ...
                'production_col_reason'}, 'UniformOutput', false), data, classes);
        end

        function showButtons(P)
            on = @(tf) matlab.lang.OnOffSwitchState(tf);
            P.Buttons.create.Enable = on(~P.Busy);
            P.Buttons.folder.Enable = on(~P.Busy);
            P.Buttons.stop.Enable = on(P.Busy);
            P.Buttons.open.Enable = on(~P.Busy && ~isempty(P.Last) && isfolder(P.Last.folder));
        end

        function progress(P, k, n, it)
            if isvalid(P)
                say(P, 'info', 'package_running', k, n, gbd.calc.shared.say(['package_group_' it.group]));
                drawnow
            end
        end

        function tf = cancelled(P)
            drawnow
            tf = ~isvalid(P) || P.Cancelled;
        end

        function ended(P)
            if isvalid(P)
                P.Busy = false;
                showButtons(P);
            end
        end

        function chooseFolder(P)
            chooseOutputFolder(P.Ctx);
            P.FolderField.Value = char(outputFolder(P.Ctx));
        end

        function calcs = calculators(P)
            % The calculators whose result the window holds, with their inputs.
            calcs = struct('entry', {}, 'spec', {}, 'in', {}, 'out', {});
            for e = gbd.tools.catalog()
                if isempty(e.calc) || isempty(toolResult(P.Ctx, e.id))
                    continue
                end
                spec = e.calc();
                in = gbd.calc.defaults(spec);
                held = toolInputs(P.Ctx, e.id);
                if isstruct(held)
                    for id = reshape(intersect(fieldnames(held), fieldnames(in)), 1, [])
                        in.(id{1}) = held.(id{1});
                    end
                end
                calcs(end + 1) = struct('entry', e, 'spec', spec, 'in', in, 'out', toolResult(P.Ctx, e.id)); %#ok<AGROW>
            end
        end

        function p = projectOf(P, res)
            % The project of the window as its file holds it: the inputs of the design shown and
            % those of every page.
            inputs = struct();
            for d = reshape(gbd.params.definitions(), 1, [])
                if strcmp(d.kind, 'derived') || ~isfield(res, 'params') || ~isfield(res.params, d.id)
                    continue
                end
                v = res.params.(d.id);
                if isnumeric(v) && isscalar(v) && isnan(v)
                    v = [];
                end
                source = '';
                if isfield(res, 'sources') && isfield(res.sources, d.id)
                    source = char(res.sources.(d.id));
                end
                inputs.(d.id) = struct('value', {v}, 'source', source);
            end
            tools = containers.Map('KeyType', 'char', 'ValueType', 'any');
            for e = gbd.tools.catalog()
                S = toolInputs(P.Ctx, e.id);
                if isstruct(S) && isscalar(S)
                    tools(e.id) = struct('inputs', S);
                end
            end
            p = struct('schema', 'rgbproj', 'version', 1, 'units', 'SI-mm', 'language', language(P.Ctx), ...
                'design', struct('inputs', inputs), 'tools', tools, 'ui', struct('lastTool', 'reports.package'));
        end

        % ------------------------------------------------------------ parts of the page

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

        function say(P, tone, key, varargin)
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
            if ~isempty(P.MessageFcn)
                P.Message.Text = P.MessageFcn(language(P.Ctx));
                P.Rows.RowHeight{4} = 'fit';
            end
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
end

function M = maintenanceOf(ctx, res, all)
% The maintenance plan as its page shows it.
[in, ~, P] = gbd.maint.ofWindow(ctx, res, all);
M = gbd.maint.plan(res, P, [], in);
end

function lines = guideLines(lang)
T = gbd.ui.str(lang);
lines = {};
k = 1;
while isfield(T, sprintf('package_guide_%d', k))
    lines = [lines, {T.(sprintf('package_guide_%d', k)), ''}]; %#ok<AGROW>
    k = k + 1;
end
end
