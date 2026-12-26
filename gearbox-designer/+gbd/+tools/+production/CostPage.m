classdef CostPage < gbd.tools.production.PartPage
%COSTPAGE The page of the tool Cost and time (Maliyet ve süre), production.cost.
%   P = gbd.tools.production.CostPage(parent, ctx)
%
%   The time and the cost of the parts (gbd.prod.cost). Its tabs:
%     Time and cost     for a part its steps and its material, each with its time, price and
%                       cost; for "all parts" a line per part and the total of one gearbox. The
%                       number of gearboxes made together shares set-up and furnace loads
%     Prices            every item the plan needs with its price and source. The general model
%                       gives the published fees; a price typed counts before it. With the table
%                       of the own workshop nothing is filled in from the general model. The table
%                       is read from and written to a CSV file (gbd.prod.readShop, writeShop)
%     Times             the size of the furnace, which decides how many parts share a load, and the
%                       set-up, machine and handling times of the operations, all to be changed
%     Missing prices    what stands between the plan and a total, a click leads to its cell
%   and the common ones. While one price is missing there is no total and no part of one.
%
%   Besides the methods of gbd.tools.production.PartPage:
%     setBatch(P, text)          gearboxes made together
%     setMode(P, mode)           'general' or 'shop'
%     setCurrency(P, text)       the currency of the workshop's table
%     setPrice(P, item, text)    the price of an item, '' to take it back
%     setSource(P, item, text)   where it comes from
%     setTime(P, op, name, text) name setup_min, main_min or aux_min; '' to take it back
%     setFurnace(P, name, text)  name width_mm, length_mm, height_mm or mass_kg; '' to take it back
%     openShop(P), saveShop(P), copyGeneral(P)
%     goToPrice(P, item)         the item in the table of the prices, or the operation of a
%                                missing time (time_<op>) in that of the times

    properties (SetAccess = private)
        BatchField
        Lines                   % gbd.tools.TextTable
        Overview                % gbd.tools.TextTable of all parts
        ModeList
        CurrencyField
        PriceTable              % uitable
        PriceItems = {}         % the item of each row
        PriceNotes              % gbd.tools.WarningTable: what could not be read in a file
        TimeTable
        FurnaceFields = struct()    % width_mm, length_mm, height_mm, mass_kg
        TimeOps = {}
        Missing                 % gbd.tools.HtmlPart
        MissingItems = {}       % the items listed
    end

    properties (Access = private)
        MissingTab
        PriceTab
        TimeTab
        PriceGrid
        FileNotes               % gbd.calc.warn of the last file
    end

    methods
        function P = CostPage(parent, ctx)
            P@gbd.tools.production.PartPage(parent, ctx, 'production.cost');
            P.TableName = 'cost';
            P.OWN = {'rate_mode', 'rates', 'currency', 'batch', 'times', 'furnace'};
            P.HasAll = true;
            P.All = true;
            P.FileNotes = gbd.calc.warn();
            build(P);
            readPlan(P);
        end

        function setBatch(P, text)
            x = gbd.ui.parseNum(text, language(P.Ctx));
            if isempty(x) || ~isscalar(x) || ~isfinite(x) || x < 1 || x ~= round(x) || x > 1e5
                P.BatchField.BackgroundColor = P.HIGHLIGHT_COLOR;
                say(P, 'error', 'prodoutput_cost_batch_bad');
                return
            end
            change(P, @(S) set(S, P.Ctx, 'batch', x));
        end

        function setMode(P, mode)
            change(P, @(S) set(S, P.Ctx, 'rate_mode', mode));
        end

        function setCurrency(P, text)
            text = strtrim(text);
            if isempty(text)
                text = 'TRY';
            end
            change(P, @(S) set(S, P.Ctx, 'currency', upper(text)));
        end

        function setPrice(P, item, text)
            lang = language(P.Ctx);
            x = gbd.ui.parseNum(text, lang);
            if ~isempty(x) && (~isscalar(x) || ~isfinite(x) || x < 0)
                say(P, 'error', 'prodoutput_cost_price_bad', text);
                showPlan(P);
                return
            end
            T = state(P).Settings.rates;
            k = find(T.item == item, 1);
            if isempty(x)
                T(k, :) = [];
            elseif isempty(k)
                T(end + 1, :) = {string(item), x, ""};
            else
                T.price(k) = x;
            end
            change(P, @(S) set(S, P.Ctx, 'rates', T));
        end

        function setSource(P, item, text)
            T = state(P).Settings.rates;
            k = find(T.item == item, 1);
            if isempty(k)
                say(P, 'info', 'prodoutput_cost_source_first');
                showPlan(P);
                return
            end
            T.source(k) = string(strtrim(text));
            change(P, @(S) set(S, P.Ctx, 'rates', T));
        end

        function setTime(P, op, name, text)
            x = gbd.ui.parseNum(text, language(P.Ctx));
            if ~isempty(x) && (~isscalar(x) || ~isfinite(x) || x < 0)
                say(P, 'error', 'prodoutput_cost_time_bad', text);
                showPlan(P);
                return
            elseif isempty(x)
                x = NaN;
            end
            T = state(P).Settings.times;
            k = find(T.op == op, 1);
            if isempty(k)
                T(end + 1, :) = {string(op), NaN, NaN, NaN};
                k = height(T);
            end
            T.(name)(k) = x;
            T = T(~all(isnan([T.setup_min, T.main_min, T.aux_min]), 2), :);
            change(P, @(S) set(S, P.Ctx, 'times', T));
        end

        function setFurnace(P, name, text)
            x = gbd.ui.parseNum(text, language(P.Ctx));
            if ~isempty(x) && (~isscalar(x) || ~isfinite(x) || x <= 0)
                P.FurnaceFields.(name).BackgroundColor = P.HIGHLIGHT_COLOR;
                say(P, 'error', 'prodoutput_cost_furnace_bad');
                return
            elseif isempty(x)
                x = NaN;
            end
            T = state(P).Settings.furnace;
            if height(T) == 0
                T(1, :) = {NaN, NaN, NaN, NaN};
            end
            T.(name)(1) = x;
            T = T(~all(isnan(T{:, :}), 2), :);
            change(P, @(S) set(S, P.Ctx, 'furnace', T));
        end

        function openShop(P)
            file = askOpenFile(P.Ctx, '.csv');
            if isempty(file)
                return
            end
            try
                [T, P.FileNotes] = gbd.prod.readShop(file);
            catch err
                if ~strcmp(err.identifier, 'gbd:prod:shop')
                    rethrow(err);
                end
                say(P, 'error', 'prodoutput_cost_not_shop', file);
                return
            end
            S = state(P);
            set(S, P.Ctx, 'rate_mode', 'shop');
            set(S, P.Ctx, 'rates', T);
            showPlan(P);
            if isempty(P.FileNotes)
                say(P, 'ok', 'prodoutput_cost_opened', height(T));
            else
                say(P, 'warning', 'prodoutput_cost_opened_some', height(T), numel(P.FileNotes));
            end
        end

        function file = saveShop(P)
            % Every item of the plan with the price in use, so the file shows what to fill in.
            T = items(P);
            T.source(ismissing(T.source)) = "";
            file = write(P, 'prodoutput_file_shop', '.csv', @(f) gbd.prod.writeShop(f, T, language(P.Ctx)));
        end

        function copyGeneral(P)
            % The published fees the plan needs as rows of the workshop's table. A price that is
            % there stays.
            G = gbd.prod.data('rates');
            T = state(P).Settings.rates;
            need = items(P);
            G = G(~isnan(G.price) & ismember(G.item, need.item) & ~ismember(G.item, T.item), :);
            T = [T; table(G.item, G.price, G.source_tr, 'VariableNames', {'item', 'price', 'source'})];
            S = state(P);
            set(S, P.Ctx, 'rate_mode', 'shop');
            set(S, P.Ctx, 'rates', T);
            showPlan(P);
            say(P, 'ok', 'prodoutput_cost_copied', height(G));
        end

        function goToPrice(P, item)
            [t, h, list] = deal(P.PriceTab, P.PriceTable, P.PriceItems);
            if startsWith(item, 'time_')
                [t, h, list] = deal(P.TimeTab, P.TimeTable, strcat('time_', P.TimeOps));
            end
            k = find(strcmp(list, item), 1);
            if ~isempty(k)
                P.Tabs.SelectedTab = t;
                h.Selection = [k, 3];
                scroll(h, 'row', k);
            end
        end
    end

    methods (Access = protected)
        function [state, head, text] = resultOf(P, it, lang)
            S = gbd.tools.production.ProdState.of(P.Ctx);
            hours = @(t) gbd.tools.production.PartPage.duration(t, lang);
            range = '';
            K = S.Q.total;
            key = 'prodoutput_cost_all_';
            if ~isempty(it)
                K = it.cost;
                key = 'prodoutput_cost_part_';
            end
            state = 'pass';
            if isnan(K.time_min)
                state = 'not_evaluated';
                head = gbd.ui.str([key 'no_time'], lang);
            elseif isnan(K.cost)
                state = 'not_evaluated';
                head = sprintf(gbd.ui.str([key 'missing'], lang), hours(K.time_min), ...
                    gbd.ui.fmt(numel(unique({K.missing.item})), lang));
            else
                head = sprintf(gbd.ui.str([key 'full'], lang), hours(K.time_min), ...
                    gbd.ui.fmt(round(K.cost), lang), S.Settings.currency);
            end
            if K.time_hi > K.time_lo
                range = [sprintf(gbd.ui.str('prodoutput_cost_range', lang), hours(K.time_lo), hours(K.time_hi)) ' '];
            end
            text = [range sprintf(gbd.ui.str('prodoutput_cost_label', lang), K.(['label_' lang])) ' ' gbd.ui.str('cost_scope', lang)];
        end

        function showPart(P, it, lang)
            S = state(P);
            P.BatchField.Value = gbd.ui.fmt(S.Settings.batch, lang);
            P.BatchField.BackgroundColor = P.WHITE;
            all = isempty(it);
            P.Lines.Component.Visible = matlab.lang.OnOffSwitchState(~all);
            P.Overview.Component.Visible = matlab.lang.OnOffSwitchState(all);
            if all
                showOverview(P, S, lang);
            else
                showLines(P, it, lang);
            end
            showPrices(P, S, lang);
            showTimes(P, S, lang);
            showMissing(P, S, it, lang);
        end
    end

    methods (Access = private)
        function build(P)
            g = tab(P, 'prodoutput_tab_cost', {'fit', 'fit', '1x'});
            r = row(P, g, {'fit', 70, '1x'});
            h = label(P, r, 'prodoutput_cost_batch');
            h.WordWrap = 'off';
            P.BatchField = uieditfield(r, 'text', 'HorizontalAlignment', 'right', ...
                'ValueChangedFcn', @(~, e) safely(P, @() setBatch(P, e.Value)));
            bindText(P, P.BatchField, 'Tooltip', 'prodoutput_cost_batch_tip');
            h = label(P, g, 'prodoutput_cost_batch_note');
            h.FontColor = P.MUTED;
            P.Lines = gbd.tools.TextTable(g, {'main', 'text', 'number', 'number', 'number', 'number', 'number', 'state'});
            P.Overview = gbd.tools.TextTable(g, {'main', 'number', 'number', 'number', 'number', 'number', 'number', 'state'});
            P.Overview.Component.Layout.Row = 3;    % in the place of the lines for all parts

            [g, P.PriceTab] = tab(P, 'prodoutput_tab_prices', {'fit', 'fit', 'fit', '1x', 0});
            P.PriceGrid = g;
            r = uigridlayout(g, [2 2], 'ColumnWidth', {'2x', '1x'}, 'RowHeight', {'fit', 'fit'}, 'Padding', [0 0 0 0], ...
                'RowSpacing', 3, 'BackgroundColor', P.BG);
            label(P, r, 'prodoutput_cost_mode');
            label(P, r, 'prodoutput_cost_currency');
            P.ModeList = uidropdown(r, 'Items', {'general', 'shop'}, 'ItemsData', {'general', 'shop'}, ...
                'ValueChangedFcn', @(~, e) safely(P, @() setMode(P, e.Value)));
            bind(P, P.ModeList, 'Items', @(lang) {gbd.ui.str('prodoutput_cost_mode_general', lang), ...
                gbd.ui.str('prodoutput_cost_mode_shop', lang)});
            P.CurrencyField = uieditfield(r, 'text', 'ValueChangedFcn', @(~, e) safely(P, @() setCurrency(P, e.Value)));
            bindText(P, P.CurrencyField, 'Tooltip', 'prodoutput_cost_currency_tip');
            r = row(P, g, {'fit', 'fit', 'fit', '1x'});
            P.Buttons.openShop = button(P, r, 'prodoutput_cost_open', 'prodoutput_cost_open_tip', @() openShop(P));
            P.Buttons.saveShop = button(P, r, 'prodoutput_cost_save', 'prodoutput_cost_save_tip', @() saveShop(P));
            P.Buttons.copyGeneral = button(P, r, 'prodoutput_cost_copy', 'prodoutput_cost_copy_tip', @() copyGeneral(P));
            label(P, g, 'prodoutput_cost_prices_note');
            P.PriceTable = uitable(g, 'RowName', {}, 'FontSize', 12, 'ColumnEditable', [false false true true false], ...
                'ColumnWidth', {200, 60, 90, 'auto', 90}, 'ColumnFormat', repmat({'char'}, 1, 5), ...
                'CellEditCallback', @(~, e) safely(P, @() priceEdited(P, e)));
            bind(P, P.PriceTable, 'ColumnName', @(lang) headings(lang, {'production_col_item', 'production_col_unit', ...
                'production_col_price', 'production_col_source', 'production_col_state'}));
            roomFor(P, g, 4, 200, 145);
            P.PriceNotes = gbd.tools.WarningTable(g, @(item) safely(P, @() goToPrice(P, item)));

            [g, P.TimeTab] = tab(P, 'prodoutput_tab_times', {'fit', 'fit', 'fit', '1x'});
            label(P, g, 'prodoutput_cost_furnace_note');
            r = uigridlayout(g, [2 4], 'ColumnWidth', repmat({'1x'}, 1, 4), 'RowHeight', {'fit', 'fit'}, ...
                'Padding', [0 0 0 0], 'RowSpacing', 2, 'BackgroundColor', P.BG);
            names = {'width_mm', 'length_mm', 'height_mm', 'mass_kg'};
            for n = names
                label(P, r, ['prodoutput_cost_furnace_' n{1}]);
            end
            for n = names
                P.FurnaceFields.(n{1}) = uieditfield(r, 'text', 'HorizontalAlignment', 'right', ...
                    'ValueChangedFcn', @(~, e) safely(P, @() setFurnace(P, n{1}, e.Value)));
            end
            label(P, g, 'prodoutput_cost_times_note');
            P.TimeTable = uitable(g, 'RowName', {}, 'FontSize', 12, 'ColumnEditable', [false false true true true], ...
                'ColumnWidth', {190, 86, 98, 118, 132}, 'ColumnFormat', repmat({'char'}, 1, 5), ...
                'CellEditCallback', @(~, e) safely(P, @() timeEdited(P, e)));
            roomFor(P, g, 4, 190, 200);
            bind(P, P.TimeTable, 'ColumnName', @(lang) headings(lang, {'production_col_op', 'prodoutput_cost_col_per', ...
                'production_col_setup_min', 'prodoutput_cost_col_main', 'prodoutput_cost_col_aux'}));

            [g, P.MissingTab] = tab(P, 'prodoutput_tab_missing', {'fit', '1x'});
            label(P, g, 'prodoutput_cost_missing_note');
            P.Missing = gbd.tools.HtmlPart(g, @(item) safely(P, @() goToPrice(P, item)));
            commonTabs(P, 'prodoutput_cost', {'supported', 'partial', 'partial', 'unsupported', 'unsupported', 'partial'});
        end

        function showOverview(P, S, lang)
            % A line per part, the last one the sum of one gearbox.
            Q = S.Q;
            n = numel(Q.items);
            data = cell(n + 1, 8);
            classes = repmat({'pass'}, 1, n + 1);
            hours = @(t) shown(t / 60, lang, 3);
            for k = 1:n
                it = Q.items(k);
                K = it.cost;
                data(k, :) = [{it.part.(['name_' lang]), gbd.ui.fmt(it.part.qty, lang), hours(K.time_min), ...
                    hours(it.part.qty * K.time_min), span(it.part.qty * [K.time_lo K.time_hi] / 60, lang), money(it.part.qty * K.cost, lang), gbd.ui.fmt(numel(K.missing), lang)}, ...
                    stateOf(K, lang)];
                if isnan(K.cost)
                    classes{k} = 'not_evaluated';
                end
            end
            data(end, :) = [{gbd.ui.str('prodoutput_cost_total', lang), gbd.ui.fmt(sum(arrayfun(@(i) i.part.qty, Q.items)), lang), ...
                '', hours(Q.total.time_min), span([Q.total.time_lo Q.total.time_hi] / 60, lang), money(Q.total.cost, lang), ...
                gbd.ui.fmt(numel(unique({Q.total.missing.item})), lang)}, stateOf(Q.total, lang)];
            if isnan(Q.total.cost)
                classes{end} = 'not_evaluated';
            end
            heads = headings(lang, {'production_col_name', 'production_col_qty', 'prodoutput_cost_col_one', ...
                'prodoutput_cost_col_all', 'prodoutput_cost_col_range_h', 'production_col_cost', ...
                'prodoutput_cost_col_missing', 'production_col_state'});
            heads{6} = [heads{6} ' (' S.Settings.currency ')'];
            show(P.Overview, heads, data, classes);
        end

        function showLines(P, it, lang)
            O = gbd.prod.data('operations');
            L = reshape(it.cost.lines, 1, []);
            data = cell(numel(L), 8);
            classes = repmat({'pass'}, 1, numel(L));
            minutes = @(t) shown(t, lang, 3);
            for k = 1:numel(L)
                s = L(k);
                name = s.(['item_' lang]);
                if ~isempty(s.op)
                    name = gbd.ui.upperFirst(char(O.(['name_' lang])(O.op == s.op)), lang);
                end
                state = 'given';
                if s.missing
                    [state, classes{k}] = deal('missing', 'not_evaluated');
                end
                unit = 'prodoutput_cost_units_';
                if s.amount == 1
                    unit = 'production_unit_';
                end
                paid = [s.(['item_' lang]) ', ' shown(s.amount, lang, 3) ' ' gbd.ui.str([unit s.unit], lang)];
                if ~isnan(s.price)
                    paid = [paid ' × ' money(s.price, lang)]; %#ok<AGROW>
                end
                [a, b, c, d] = deal(minutes(s.main_min), minutes(s.aux_min), minutes(s.setup_min), span([s.lo_min s.hi_min], lang));
                if isempty(s.machine) || s.main_min + s.aux_min + s.setup_min == 0
                    [a, b, c, d] = deal('–');
                end
                data(k, :) = {name, paid, a, b, c, d, money(s.cost, lang), ...
                    gbd.ui.str(['production_state_' state], lang)};
            end
            show(P.Lines, headings(lang, {'production_col_op', 'prodoutput_cost_col_paid', 'prodoutput_cost_col_main', ...
                'prodoutput_cost_col_aux', 'production_col_setup_min', 'prodoutput_cost_col_range', 'production_col_cost', ...
                'production_col_state'}), data, classes);
        end

        function T = items(P)
            % What the plan has to pay for: item, name_tr, name_en, unit, the price in use and its
            % source; then the rows of the user the plan does not need.
            S = state(P);
            costs = [S.Q.items.cost];
            L = [costs.lines];
            [~, k] = unique(string({L.item}), 'stable');
            L = L(k);
            n = numel(L);
            T = table(reshape(string({L.item}), n, 1), reshape(string({L.item_tr}), n, 1), reshape(string({L.item_en}), n, 1), ...
                reshape(string({L.unit}), n, 1), reshape([L.price], n, 1), strings(n, 1), ...
                'VariableNames', {'item', 'name_tr', 'name_en', 'unit', 'price', 'source'});
            G = gbd.prod.data('rates');
            R = S.Settings.rates;
            for j = 1:n
                i = find(R.item == T.item(j), 1);
                g = find(G.item == T.item(j), 1);
                if ~isempty(i)
                    [T.price(j), T.source(j)] = deal(R.price(i), R.source(i));
                elseif ~isempty(g) && ~isnan(T.price(j))
                    T.source(j) = G.source_tr(g);
                end
            end
            for i = find(~ismember(R.item, T.item)).'
                g = find(G.item == R.item(i), 1);
                names = [R.item(i), R.item(i), "piece"];
                if ~isempty(g)
                    names = [G.name_tr(g), G.name_en(g), G.unit(g)];
                end
                T(end + 1, :) = {R.item(i), names(1), names(2), names(3), R.price(i), R.source(i)}; %#ok<AGROW>
            end
        end

        function showPrices(P, S, lang)
            T = items(P);
            P.ModeList.Value = S.Settings.rate_mode;
            P.CurrencyField.Value = S.Settings.currency;
            P.PriceItems = reshape(cellstr(T.item), 1, []);
            G = gbd.prod.data('rates');
            data = cell(height(T), 5);
            empty = isnan(T.price);
            for k = 1:height(T)
                source = T.source(k);
                g = find(G.item == T.item(k), 1);
                if ~isempty(g) && source == G.source_tr(g)
                    source = G.(['source_' lang])(g);
                end
                word = 'production_state_given';
                if empty(k)
                    word = 'production_state_missing';
                end
                price = '';
                if ~empty(k)
                    price = gbd.ui.fmt(T.price(k), lang, 'Significant', 8);
                end
                data(k, :) = {char(T.(['name_' lang])(k)), gbd.ui.str(['production_unit_' char(T.unit(k))], lang), price, ...
                    char(source), gbd.ui.str(word, lang)};
            end
            P.PriceTable.Data = data;
            removeStyle(P.PriceTable);
            addStyle(P.PriceTable, uistyle('HorizontalAlignment', 'right'), 'column', 3);
            if any(empty)
                addStyle(P.PriceTable, uistyle('BackgroundColor', [1 0.957 0.851]), 'cell', [find(empty), repmat(3, nnz(empty), 1)]);
                addStyle(P.PriceTable, uistyle('FontColor', P.AMBER, 'FontWeight', 'bold'), 'cell', ...
                    [find(empty), repmat(5, nnz(empty), 1)]);
            end
            some = ~isempty(P.FileNotes);
            P.PriceNotes.Table.Visible = matlab.lang.OnOffSwitchState(some);
            P.PriceGrid.RowHeight{5} = 0;
            if some
                P.PriceGrid.RowHeight{5} = 100;
                update(P.PriceNotes, P.FileNotes, lang, @(item) item);
            end
        end

        function showTimes(P, S, lang)
            C = gbd.prod.data('time_constants');
            F = S.Settings.furnace;
            ids = {'width_mm', 'load_width'; 'length_mm', 'load_length'; 'height_mm', 'load_height'; 'mass_kg', 'load_mass'};
            for q = ids.'                               % the size of the app stands grey in an empty field
                h = P.FurnaceFields.(q{1});
                set(h, 'Placeholder', gbd.ui.fmt(C.value(C.id == q{2}), lang), 'Value', '', 'BackgroundColor', P.WHITE);
                if height(F) > 0 && ~isnan(F.(q{1})(1))
                    h.Value = gbd.ui.fmt(F.(q{1})(1), lang);
                end
            end
            O = gbd.prod.data('operations');
            T = gbd.prod.data('times');
            routes = [S.Q.items.route];
            ops = [routes.ops];
            if isempty(ops)
                P.TimeOps = {};
                P.TimeTable.Data = cell(0, 5);
                return
            end
            used = ismember(O.op, string({ops.op})) & ismember(O.op, T.op) & O.time_model ~= "service";
            O = O(used, :);
            P.TimeOps = reshape(cellstr(O.op), 1, []);
            own = S.Settings.times;
            data = cell(height(O), 5);
            mine = false(height(O), 3);
            for k = 1:height(O)
                t = T(T.op == O.op(k), :);
                x = [t.setup_min, t.main_min, t.aux_min];
                if O.time_model(k) ~= "fixed"
                    x(2) = NaN;                         % the machine time is calculated
                end
                i = find(own.op == O.op(k), 1);
                if ~isempty(i)
                    y = [own.setup_min(i), own.main_min(i), own.aux_min(i)];
                    mine(k, :) = ~isnan(y);
                    x(mine(k, :)) = y(mine(k, :));
                end
                texts = arrayfun(@(v) shown(v, lang, 5), x, 'UniformOutput', false);
                texts(isnan(x)) = {gbd.ui.str('prodoutput_cost_calculated', lang)};
                data(k, :) = [{gbd.ui.upperFirst(char(O.(['name_' lang])(k)), lang), ...
                    gbd.ui.str("prodoutput_cost_per_" + t.per, lang)}, texts];
            end
            P.TimeTable.Data = data;
            removeStyle(P.TimeTable);
            addStyle(P.TimeTable, uistyle('HorizontalAlignment', 'right'), 'column', 3:5);
            [r, c] = find(mine);
            if ~isempty(r)
                addStyle(P.TimeTable, uistyle('FontColor', P.BLUE, 'FontWeight', 'bold'), 'cell', [r(:), c(:) + 2]);
            end
        end

        function showMissing(P, S, it, lang)
            M = S.Q.total.missing;
            if ~isempty(it)
                M = M(strcmp({M.part}, it.part.id));
            end
            [P.MissingItems, first] = unique({M.item}, 'stable');
            cards = cell(1, numel(first));
            for k = 1:numel(first)
                m = M(first(k));
                ids = unique({M(strcmp({M.item}, m.item)).part}, 'stable');
                names = cellfun(@(id) item(S, id).part.(['name_' lang]), ids, 'UniformOutput', false);
                cards{k} = sprintf(['<div class="line" data-click="%s" tabindex="0"><p class="name">%s <span class="muted">(%s)</span></p>' ...
                    '<p class="muted">%s</p></div>'], gbd.ui.esc(m.item), gbd.ui.esc(m.(['item_' lang])), ...
                    gbd.ui.esc(gbd.ui.str(['production_unit_' m.unit], lang)), gbd.ui.esc(strjoin(names, ', ')));
            end
            if isempty(cards)
                cards = {['<p class="none pass">' gbd.ui.esc(gbd.ui.str('prodoutput_cost_missing_none', lang)) '</p>']};
            end
            show(P.Missing, [cards{:}], ['p{margin:0}.none{padding:8px 12px;border-radius:8px}' ...
                '.line{background:#fff;border:1px solid #dfe4ea;border-left:4px solid #9a6700;border-radius:8px;padding:6px 12px;' ...
                'margin:0 0 5px;cursor:pointer}.line:hover,.line:focus{background:#f2f6fb;outline:none}.name{font-weight:600}' ...
                '.muted{font-weight:400;font-size:12px}'], @(~) 44 * numel(cards));
            P.MissingTab.Title = sprintf(gbd.ui.str('prodoutput_tab_missing_n', lang), gbd.ui.fmt(numel(first), lang));
        end

        function priceEdited(P, e)
            id = P.PriceItems{e.Indices(1)};
            if e.Indices(2) == 3
                setPrice(P, id, char(string(e.NewData)));
            else
                setSource(P, id, char(string(e.NewData)));
            end
        end

        function timeEdited(P, e)
            names = {'setup_min', 'main_min', 'aux_min'};
            setTime(P, P.TimeOps{e.Indices(1)}, names{e.Indices(2) - 2}, char(string(e.NewData)));
        end
    end
end

% ================================================================ local functions

function s = headings(lang, ids)
s = cellfun(@(id) gbd.ui.str(id, lang), ids, 'UniformOutput', false);
end

function s = shown(x, lang, digits)
s = '–';
if ~isnan(x)
    s = gbd.ui.fmt(x, lang, 'Significant', digits);
end
end

function s = span(x, lang)
% The two ends of a range of times: 12–45.
s = '–';
if ~any(isnan(x))
    s = [shown(x(1), lang, 2) '–' shown(x(2), lang, 2)];
end
end

function s = money(x, lang)
s = '–';
if ~isnan(x)
    s = gbd.ui.fmt(round(x, 2), lang, 'Significant', 7);
end
end

function s = stateOf(K, lang)
s = gbd.ui.str('production_state_given', lang);
if isnan(K.cost)
    s = gbd.ui.str('production_state_missing', lang);
end
if isnan(K.time_min)
    s = gbd.ui.str('production_state_not_evaluated', lang);
end
s = {s};
end
