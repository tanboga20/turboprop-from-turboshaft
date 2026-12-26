classdef AccessoriesPage < gbd.tools.Page
%ACCESSORIESPAGE The page of the tool Accessories (Aksesuarlar), design.accessories.
%   P = gbd.tools.design.AccessoriesPage(parent, ctx) is the page of design.accessories in
%   parent, the panel the shell gives it, with ctx the shell (or a stand-in).
%
%   A table with one row per accessory: whether the accessory gearbox drives it, its speed range,
%   its torques, its pad, its face and its size, and where its values come from. It starts as the
%   published list of the engine (gbd.agb.defaults). A cell can be changed; a value that differs
%   from the list counts as the user's. Below it an accessory can be added with a standard pad
%   (gbd.agb.fromPad), the row chosen deleted, and the list of the engine loaded again. The
%   warnings of gbd.agb.list follow, and then the document each value of the row chosen is from.
%   The accessories on the gearbox of the engine itself stand in the table too, with the reason
%   why the app does not design their drive; their rows cannot be switched on.
%
%   The table is the tool's input of the context (setToolInputs, field list), so the project
%   keeps it. gbd.tools.design.AgbPage reads it.
%
%   Besides the methods of gbd.tools.Page:
%     edit(P, k, column, value)   one cell, as a user enters it (column of COLUMNS)
%     add(P, kind, pad)           an accessory more
%     remove(P, k)                row k deleted
%     restore(P)                  the list of the engine again
%     setInputs(P, S)             the inputs of a project ([] for none)
%     t = list(P)                 the table as gbd.agb.list takes it

    properties (Constant)
        COLUMNS = {'use', 'name', 'n_lo', 'n_hi', 'T', 'T_static', 'pad', 'side', 'origin', 'D', 'L', 'm', 'cg'}
    end

    properties (SetAccess = private)
        Table                   % the uitable
        Warnings                % gbd.tools.WarningTable
        KindDrop
        PadDrop
        AddButton
        RemoveButton
        RestoreButton
        SourceLabel             % the documents of the row chosen
        CountLabel              % how many of them the gearbox drives, and their power;
                                % without an engine, that one has to be chosen first
    end

    properties (Access = private)
        List                    % the table of gbd.agb.defaults
        Acc = []                % gbd.agb.list of it
        W = []                  % its warnings
        Engine = ''             % the engine the list belongs to
        Chosen = 0
        Grid
    end

    properties (Constant, Access = private)
        BG = [0.957 0.965 0.976]
        SIDES = {'any', 'rear', 'front'}
    end

    methods
        function P = AccessoriesPage(parent, ctx)
            P@gbd.tools.Page(parent, ctx, 'design.accessories');
            build(P);
            setInputs(P, toolInputs(ctx, P.Id));
        end

        function relabel(P)
            relabel@gbd.tools.Page(P);
            showAll(P);
        end

        function designChanged(P)
            % Another engine has another list, unless the user changed this one.
            engine = engineId(P);
            if ~strcmp(engine, P.Engine) && isequaln(P.List, gbd.agb.defaults(P.Engine))
                P.List = gbd.agb.defaults(engine);
                P.Engine = engine;
                keep(P, false);
            end
            P.Engine = engine;
            showAll(P);
        end

        function shown(P, isShown)
            if isShown
                designChanged(P);
            end
        end

        function setInputs(P, S)
            P.Engine = engineId(P);
            P.List = gbd.agb.listOf(S, P.Engine);
            P.Chosen = 0;
            showAll(P);
        end

        function t = list(P)
            t = P.List;
        end

        function edit(P, k, column, value)
            lang = language(P.Ctx);
            t = P.List;
            switch column
                case 'use'
                    if t.on(k) == "engine"
                        value = false;      % the engine's own gearbox drives it
                    end
                    t.use(k) = logical(value);
                case 'pad'
                    if strcmp(value, '–')
                        value = '';
                    end
                    t.pad(k) = string(value);
                case 'side'
                    words = cellfun(@(s) gbd.ui.str(['accessorypage_side_' s], lang), P.SIDES, 'UniformOutput', false);
                    t.side(k) = P.SIDES{strcmp(words, value) | strcmp(P.SIDES, value)};
                case {'n_lo', 'n_hi', 'T', 'T_static', 'D', 'L', 'm', 'cg'}
                    if isnumeric(value)
                        x = value;
                    elseif isempty(strtrim(char(value))) || strcmp(strtrim(char(value)), '–')
                        x = NaN;
                    else
                        x = gbd.ui.parseNum(char(value), lang);
                        if ~isscalar(x) || isnan(x)
                            setStatus(P.Ctx, sprintf(gbd.ui.str('ui_bad_number', lang), char(value)), 'error');
                            showAll(P);
                            return
                        end
                    end
                    if any(strcmp(column, {'n_lo', 'n_hi'})) && isnan(t.n_lo(k)) && isnan(t.n_hi(k)) && ~isnan(x)
                        a = P.Acc(k);       % the range shown came from a ratio: keep its other end
                        [t.n_lo(k), t.n_hi(k)] = deal(a.n_lo, a.n_hi);
                    end
                    t.(column)(k) = x;
            end
            P.List = t;
            P.Chosen = k;
            keep(P, true);
        end

        function add(P, kind, pad)
            row = gbd.agb.fromPad(pad, kind);
            n = 2;
            id = row.id;
            while any(P.List.id == row.id)
                row.id = id + "_" + n;
                n = n + 1;
            end
            P.List = [P.List; row];
            P.Chosen = height(P.List);
            keep(P, true);
        end

        function remove(P, k)
            P.List(k, :) = [];
            P.Chosen = 0;
            keep(P, true);
        end

        function restore(P)
            P.Engine = engineId(P);
            P.List = gbd.agb.defaults(P.Engine);
            P.Chosen = 0;
            keep(P, true);
        end
    end

    methods (Access = private)
        function build(P)
            g = uigridlayout(P.Root, [8 1], 'RowHeight', {'fit', 'fit', 260, 'fit', 'fit', 'fit', 'fit', 10}, ...
                'Padding', [14 12 14 14], 'RowSpacing', 8, 'BackgroundColor', P.BG, 'Scrollable', 'on');
            P.Grid = g;
            h = uilabel(g, 'WordWrap', 'on', 'FontSize', 12.5, 'FontColor', P.MUTED);
            bindText(P, h, 'Text', 'accessorypage_intro');
            P.CountLabel = uilabel(g, 'WordWrap', 'on', 'FontSize', 14, 'FontWeight', 'bold', 'FontColor', P.INK, 'Text', '');
            P.Table = uitable(g, 'RowName', {}, 'FontSize', 12, 'CellEditCallback', @(~, e) onEdit(P, e), ...
                'CellSelectionCallback', @(~, e) onSelect(P, e));
            r = uigridlayout(g, [1 7], 'ColumnWidth', {'fit', 190, 'fit', 160, 'fit', 'fit', 'fit'}, 'Padding', [0 2 0 2], ...
                'ColumnSpacing', 8, 'BackgroundColor', P.BG);
            h = uilabel(r, 'FontColor', P.INK);
            bindText(P, h, 'Text', 'accessorypage_add_kind');
            K = gbd.agb.data('kinds');
            K = K(K.drive == "gear", :);
            P.KindDrop = uidropdown(r, 'Items', cellstr(K.name_tr), 'ItemsData', cellstr(K.kind));
            bind(P, P.KindDrop, 'Items', @(lang) cellstr(K.(['name_' lang])).');
            h = uilabel(r, 'FontColor', P.INK);
            bindText(P, h, 'Text', 'accessorypage_add_pad');
            T = gbd.agb.pads();
            P.PadDrop = uidropdown(r, 'Items', cellstr(T.id(T.status == "active")).');
            P.AddButton = uibutton(r, 'ButtonPushedFcn', @(~, ~) guarded(P, @() add(P, P.KindDrop.Value, P.PadDrop.Value)));
            bindText(P, P.AddButton, 'Text', 'accessorypage_add');
            P.RemoveButton = uibutton(r, 'Enable', 'off', 'ButtonPushedFcn', @(~, ~) guarded(P, @() remove(P, P.Chosen)));
            bindText(P, P.RemoveButton, 'Text', 'accessorypage_remove');
            P.RestoreButton = uibutton(r, 'ButtonPushedFcn', @(~, ~) guarded(P, @() restore(P)));
            bindText(P, P.RestoreButton, 'Text', 'accessorypage_restore');
            P.SourceLabel = uilabel(g, 'WordWrap', 'on', 'FontColor', P.MUTED, 'VerticalAlignment', 'top', 'Text', '');
            h = uilabel(g, 'FontSize', 14, 'FontWeight', 'bold', 'FontColor', P.INK);
            bindText(P, h, 'Text', 'accessorypage_warnings');
            P.Warnings = gbd.tools.WarningTable(g, @(id) focusRow(P, id));
        end

        function guarded(P, f)
            try
                f();
            catch err
                reportError(P.Ctx, err);
            end
        end

        function onEdit(P, e)
            guarded(P, @() edit(P, e.Indices(1), P.COLUMNS{e.Indices(2)}, e.NewData));
        end

        function onSelect(P, e)
            if ~isempty(e.Indices)
                P.Chosen = e.Indices(1);
                showSource(P);
            end
        end

        function focusRow(P, id)
            % The row a warning is about.
            k = find(strcmp({P.Acc.id}, id), 1);
            if ~isempty(k)
                P.Chosen = k;
                removeStyle(P.Table);
                addStyle(P.Table, uistyle('BackgroundColor', P.HIGHLIGHT_COLOR), 'row', k);
                scroll(P.Table, 'row', k);
                showSource(P);
            end
        end

        function id = engineId(P)
            id = '';
            res = gbd.agb.engineOf(P.Ctx);
            if ~isempty(res) && isfield(res.params, 'engine_id') && ~isempty(res.params.engine_id)
                id = char(string(res.params.engine_id));
            end
        end

        function keep(P, changed)
            % The list is the input of the tool; the box calculated from another list goes.
            if changed
                setToolInputs(P.Ctx, P.Id, struct('list', P.List));
            end
            showAll(P);
        end

        function showAll(P)
            lang = language(P.Ctx);
            text = @(key) gbd.ui.str(['accessorypage_' key], lang);
            [P.Acc, P.W] = gbd.agb.list(P.List, gbd.agb.engineOf(P.Ctx));
            n = height(P.List);
            data = cell(n, numel(P.COLUMNS));
            num = @(x) shownNumber(x, lang);
            for k = 1:n
                a = P.Acc(k);
                pad = a.pad;
                if isempty(pad)
                    pad = '–';
                end
                data(k, :) = {logical(P.List.use(k)), a.(['name_' lang]), num(a.n_lo), num(a.n_hi), num(a.T), ...
                    num(a.T_static), pad, text(['side_' a.side]), origins(a, lang), num(a.D), num(a.L), num(a.m), num(a.cg)};
            end
            P.Table.ColumnName = cellfun(@(c) text(['col_' c]), P.COLUMNS, 'UniformOutput', false);
            T = gbd.agb.pads();
            P.Table.ColumnFormat = {'logical', 'char', 'char', 'char', 'char', 'char', [{'–'}, cellstr(T.id).'], ...
                cellfun(@(s) text(['side_' s]), P.SIDES, 'UniformOutput', false), 'char', 'char', 'char', 'char', 'char'};
            P.Table.ColumnEditable = [true false true(1, 6) false true(1, 4)];
            P.Table.ColumnWidth = {55, 175, 85, 85, 95, 145, 130, 90, 210, 105, 90, 80, 160};
            P.Table.Data = data;
            removeStyle(P.Table);
            own = find(P.List.on == "engine");
            if ~isempty(own)
                addStyle(P.Table, uistyle('FontColor', P.FAINT), 'row', own);
            end
            P.Grid.RowHeight{3} = min(60 + 26 * max(n, 2), 460);
            on = P.Acc([P.Acc.active]);
            kinds = {on.kind};
            steady = ~strcmp(kinds, 'starter');      % a starter-generator loads the train too
            kw = sum([on(steady).T] .* ([on(steady).n_lo] + [on(steady).n_hi]) / 2) * pi / 30000;
            if n == 0 && isempty(P.Engine)
                P.CountLabel.Text = text('no_engine');
            else
                P.CountLabel.Text = sprintf(text('count'), numel(on), gbd.ui.fmt(kw, lang, 'Significant', 3));
            end
            update(P.Warnings, P.W, lang, @(id) nameOf(P, id, lang));
            showSource(P);
        end

        function showSource(P)
            lang = language(P.Ctx);
            has = P.Chosen >= 1 && P.Chosen <= height(P.List);
            P.RemoveButton.Enable = matlab.lang.OnOffSwitchState(has);
            if ~has
                P.SourceLabel.Text = gbd.ui.str('accessorypage_pick', lang);
                return
            end
            a = P.Acc(P.Chosen);
            s = char(P.List.(['source_' lang])(P.Chosen));
            if isempty(s)
                s = gbd.ui.str('accessorypage_no_source', lang);
            end
            why = a.(['why_' lang]);
            P.SourceLabel.Text = strtrim(sprintf('%s: %s %s', a.(['name_' lang]), s, why));
        end

        function s = nameOf(P, id, lang)
            s = '';
            k = find(strcmp({P.Acc.id}, id), 1);
            if ~isempty(k)
                s = P.Acc(k).(['name_' lang]);
            end
        end
    end
end

function s = shownNumber(x, lang)
% A number of the table; empty when nobody gave it.
s = '';
if ~isnan(x)
    s = gbd.ui.fmt(x, lang);
end
end

function s = origins(a, lang)
% Where the speed and the torque come from, in a word each.
word = @(o) gbd.ui.str(['accessorypage_origin_' o], lang);
s = word(a.origin.n);
if ~strcmp(a.origin.T, a.origin.n)
    s = [s ', ' lower(word(a.origin.T))];
end
end
