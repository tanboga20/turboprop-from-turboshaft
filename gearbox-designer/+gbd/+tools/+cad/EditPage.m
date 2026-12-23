classdef EditPage < gbd.tools.Page
%EDITPAGE The page of the tool Part editor (Parça düzenleyici), cad.partedit.
%   P = gbd.tools.cad.EditPage(parent, ctx)
%   P = gbd.tools.cad.EditPage(parent, ctx, planFcn)
%
%   The shafts, planet pins and gears of the design shown (planFcn(res), by default
%   gbd.cad.partPlan) as lists of steps and operations (gbd.cad.edit). Left: the part, its
%   list, the buttons and the sizes of the item selected. Right: the section drawn to scale
%   with its sizes, its mass and how far it departs from the design, the way to the page that
%   checks its strength when a section became weaker, and the tabs of the warnings, of the
%   differences from the design and of the guide.
%
%   Every change is drawn and checked at once (gbd.cad.edit.check): a broken rule marks its
%   item, a click on the warning selects it. The design's own part stays as it is. A changed
%   list is kept in the inputs of the tool (gbd.cad.edit.store, setToolInputs), so the project
%   file holds it; a part that is as designed again is taken out. When the design has changed
%   since, the list stays and the page says so. Undo and redo go through the changes of each
%   part in this session (gbd.cad.edit.History).
%
%   Besides the methods of gbd.tools.Page:
%     choosePart(P, id)          the part shown
%     select(P, id)              the item selected
%     addItem(P, type)           a new item on the selected step (gbd.cad.edit.add)
%     deleteItem(P), moveItem(P, way)       the selected item; way -1 up, 1 down
%     setField(P, field, value)  a size of the selected item, a number or a text in the
%                                language of the page; 'on', 'side' or 'form' a text
%     undoEdit(P), redoEdit(P), resetPart(P)   reset asks first
%     goToStrength(P)            opens the page that checks the strength of the part
%     setInputs(P, S)            the inputs of a project (they are in the context already)

    properties (SetAccess = private)
        Plan = []               % the part plan, [] without a design
        Part = []               % the design's part shown
        E = []                  % its list
        State = 'none'          % of the list kept: 'none', 'edited', 'outdated', 'unread'
        W                       % the warnings
        Selected = ''           % the id of the item selected
        PartList                % the drop-down of the parts
        ItemTable               % the list
        TypeList                % the kinds that can be added, without the bore, hub, ... it has
        Buttons = struct()      % add, remove, up, down, undo, redo, reset, strength, design
        KeepLength              % the check box: the step beside takes up a change of length
        Fields = struct()       % the controls of the selected item, by size
        Axes                    % the drawing
        MassLabel
        StateLabel              % edited, outdated, no design
        Message                 % a value that is no number
        Note                    % the warnings of the selected item, whole
        Warnings                % gbd.tools.WarningTable
        Differences             % the table of the sizes that differ from the design
        Work                    % the two columns, hidden without a design
    end

    properties (Access = private)
        PlanFcn
        Histories               % containers.Map: part id -> gbd.cad.edit.History
        Order = {}              % the ids in the rows of the list
        FieldGrid
        Guide                   % the label of the guide
        IsShown = true
        Behind = false          % the design changed while the page was hidden
    end

    properties (Constant, Access = private)
        BG = [0.957 0.965 0.976]    % the background of the window (#f4f6f9)
    end

    methods
        function P = EditPage(parent, ctx, planFcn)
            P@gbd.tools.Page(parent, ctx, 'cad.partedit');
            if nargin < 3
                planFcn = @(res) gbd.cad.partPlan(res);
            end
            P.PlanFcn = planFcn;
            P.W = gbd.calc.warn();
            P.Histories = containers.Map('KeyType', 'char', 'ValueType', 'any');
            build(P);
            readDesign(P);
        end

        function relabel(P)
            relabel@gbd.tools.Page(P);
            showAll(P);
        end

        function designChanged(P)
            if P.IsShown
                readDesign(P);
            else
                P.Behind = true;
            end
        end

        function shown(P, isShown)
            P.IsShown = isShown;
            if isShown && P.Behind
                readDesign(P);
            end
        end

        function setInputs(P, ~)
            P.Histories = containers.Map('KeyType', 'char', 'ValueType', 'any');
            readDesign(P);
        end

        function tf = focusField(P, id)
            tf = ~isempty(P.E) && any(strcmp({P.E.items.id}, id));
            if tf
                select(P, id);
            end
        end

        % ------------------------------------------------------------ the part

        function choosePart(P, id)
            same = ~isempty(P.Part) && strcmp(P.Part.id, id);
            k = find(strcmp({P.Plan.parts.id}, id), 1);
            P.Part = P.Plan.parts(k);
            [P.E, P.State] = gbd.cad.edit.load(toolInputs(P.Ctx, P.Id), P.Part);
            if ~isKey(P.Histories, id) || ~isequaln(current(P.Histories(id)), P.E)
                P.Histories(id) = gbd.cad.edit.History(P.E);
            end
            if ~same || ~any(strcmp({P.E.items.id}, P.Selected))
                P.Selected = P.E.items(1).id;
            end
            P.Message.Text = '';
            showAll(P);
        end

        function select(P, id)
            P.Selected = id;
            P.Message.Text = '';
            showList(P);
            showFields(P);
            showDrawing(P);
        end

        function addItem(P, type)
            on = '';
            I = selectedItem(P);
            if ~isempty(I)
                on = I.id;
                if ~isempty(I.on)
                    on = I.on;
                end
            end
            [new, id] = gbd.cad.edit.add(P.E, type, on);
            P.Selected = id;
            accept(P, new);
        end

        function deleteItem(P)
            k = find(strcmp(P.Order, P.Selected), 1);
            new = gbd.cad.edit.remove(P.E, P.Selected, P.KeepLength.Value);
            left = P.Order(ismember(P.Order, {new.items.id}));
            P.Selected = '';
            if ~isempty(left)
                P.Selected = left{min(k, numel(left))};
            end
            accept(P, new);
        end

        function moveItem(P, way)
            accept(P, gbd.cad.edit.move(P.E, P.Selected, way));
        end

        function setField(P, field, value)
            lang = language(P.Ctx);
            if ~any(strcmp(field, {'on', 'side', 'form'})) && (ischar(value) || isstring(value))
                text = char(value);
                value = gbd.ui.parseNum(text, lang);
                if isempty(value)
                    value = NaN;                    % a blank field: the check asks for it
                elseif ~isscalar(value) || isnan(value)
                    showFields(P);
                    P.Message.Text = sprintf(gbd.ui.str('cadedit_not_a_number', lang), text);
                    return
                end
            end
            P.Message.Text = '';
            accept(P, gbd.cad.edit.change(P.E, P.Selected, field, value, P.KeepLength.Value));
        end

        function undoEdit(P)
            accept(P, undo(P.Histories(P.Part.id)));
        end

        function redoEdit(P)
            accept(P, redo(P.Histories(P.Part.id)));
        end

        function resetPart(P)
            lang = language(P.Ctx);
            if confirmAction(P.Ctx, gbd.ui.str('cadedit_reset_confirm', lang), gbd.ui.str('cadedit_reset', lang))
                accept(P, gbd.cad.edit.fromPart(P.Part));
            end
        end

        function goToStrength(P)
            openTool(P.Ctx, strengthTool(P));
        end
    end

    methods (Access = private)
        % ------------------------------------------------------------ building

        function build(P)
            g = uigridlayout(P.Root, [3 1], 'RowHeight', {'fit', 'fit', '1x'}, 'Padding', [14 12 14 12], ...
                'RowSpacing', 8, 'BackgroundColor', P.BG);
            h = uilabel(g, 'WordWrap', 'on', 'FontSize', 12.5, 'FontColor', P.MUTED);
            bindText(P, h, 'Text', 'cadedit_intro');
            top = uigridlayout(g, [1 4], 'ColumnWidth', {'fit', 260, '1x', 'fit'}, 'Padding', [0 0 0 0], ...
                'ColumnSpacing', 10, 'BackgroundColor', P.BG);
            h = uilabel(top, 'FontColor', P.INK);
            bindText(P, h, 'Text', 'cadedit_part');
            P.PartList = uidropdown(top, 'Items', {}, ...
                'ValueChangedFcn', @(~, e) safely(P, @() choosePart(P, e.Value)));
            P.StateLabel = uilabel(top, 'WordWrap', 'on', 'FontColor', P.AMBER, 'Text', '');
            P.Buttons.design = button(P, top, 'cadedit_go_design', '', @() openTool(P.Ctx, 'design.engine'));

            P.Work = uigridlayout(g, [1 2], 'ColumnWidth', {'2x', '3x'}, 'Padding', [0 0 0 0], ...
                'ColumnSpacing', 14, 'BackgroundColor', P.BG);
            left = uigridlayout(P.Work, [7 1], 'RowHeight', {'1x', 'fit', 'fit', 'fit', 'fit', 'fit', 'fit'}, ...
                'Padding', [0 0 0 0], 'RowSpacing', 6, 'BackgroundColor', P.BG);
            P.ItemTable = uitable(left, 'RowName', {}, 'FontSize', 12, 'SelectionType', 'row', ...
                'Multiselect', 'off', 'ColumnWidth', {'5x', '5x', '6x', 98, 62}, ...
                'SelectionChangedFcn', @(~, e) safely(P, @() rowChosen(P, e.Selection)));
            bind(P, P.ItemTable, 'ColumnName', @(lang) cellfun(@(k) gbd.ui.str(['cadedit_col_' k], lang), ...
                {'item', 'place', 'size', 'mass', 'state'}, 'UniformOutput', false));
            r = row(P, left, {'1x', 'fit', 'fit'});
            P.TypeList = uidropdown(r, 'Items', {});
            bindText(P, P.TypeList, 'Tooltip', 'cadedit_add_tip');
            P.Buttons.add = button(P, r, 'cadedit_add', 'cadedit_add_tip', @() addItem(P, P.TypeList.Value));
            P.Buttons.remove = button(P, r, 'cadedit_remove', 'cadedit_remove_tip', @() deleteItem(P));
            r = row(P, left, {'fit', 'fit', '1x', 'fit', 'fit', 'fit'});
            P.Buttons.up = button(P, r, 'cadedit_up', 'cadedit_up_tip', @() moveItem(P, -1));
            P.Buttons.down = button(P, r, 'cadedit_down', 'cadedit_down_tip', @() moveItem(P, 1));
            uilabel(r, 'Text', '');
            P.Buttons.undo = button(P, r, 'cadedit_undo', '', @() undoEdit(P));
            P.Buttons.redo = button(P, r, 'cadedit_redo', '', @() redoEdit(P));
            P.Buttons.reset = button(P, r, 'cadedit_reset', 'cadedit_reset_tip', @() resetPart(P));
            P.FieldGrid = uigridlayout(left, [1 3], 'ColumnWidth', {'1x', 130, 40}, 'Padding', [8 6 8 6], ...
                'RowSpacing', 5, 'BackgroundColor', P.WHITE);
            P.Note = uilabel(left, 'WordWrap', 'on', 'Text', '');
            P.KeepLength = uicheckbox(left, 'Value', true, 'FontColor', P.INK);
            bindText(P, P.KeepLength, 'Text', 'cadedit_keep_length');
            bindText(P, P.KeepLength, 'Tooltip', 'cadedit_keep_length_tip');
            P.Message = uilabel(left, 'WordWrap', 'on', 'FontColor', P.RED, 'Text', '');

            right = uigridlayout(P.Work, [4 1], 'RowHeight', {'3x', 'fit', 'fit', '2x'}, 'Padding', [0 0 0 0], ...
                'RowSpacing', 6, 'BackgroundColor', P.BG);
            holder = uigridlayout(right, [1 1], 'Padding', [6 6 6 6], 'BackgroundColor', P.WHITE);
            P.Axes = uiaxes(holder);
            P.Axes.Toolbar.Visible = 'off';
            disableDefaultInteractivity(P.Axes);
            P.MassLabel = uilabel(right, 'WordWrap', 'on', 'FontSize', 13, 'FontColor', P.INK, 'Text', '');
            r = row(P, right, {'fit', '1x'});
            P.Buttons.strength = button(P, r, 'cadedit_strength_calc_shaft', 'cadedit_strength_tip', @() goToStrength(P));
            tabs = uitabgroup(right);
            t = uitab(tabs);
            bindText(P, t, 'Title', 'cadedit_tab_warnings');
            P.Warnings = gbd.tools.WarningTable(whole(t), @(id) focusField(P, id));
            t = uitab(tabs);
            bindText(P, t, 'Title', 'cadedit_tab_differences');
            P.Differences = uitable(whole(t), 'RowName', {}, 'FontSize', 12, 'Data', cell(0, 4));
            bind(P, P.Differences, 'ColumnName', @(lang) cellfun(@(k) gbd.ui.str(['cadedit_col_' k], lang), ...
                {'item', 'field', 'design', 'edited'}, 'UniformOutput', false));
            t = uitab(tabs, 'Scrollable', 'on');
            bindText(P, t, 'Title', 'cadedit_tab_guide');
            h = uigridlayout(t, [1 1], 'RowHeight', {'fit'}, 'Scrollable', 'on');
            P.Guide = uilabel(h, 'WordWrap', 'on', 'FontColor', P.INK, 'VerticalAlignment', 'top');
            bind(P, P.Guide, 'Text', @guideText);
        end

        % ------------------------------------------------------------ the state

        function readDesign(P)
            % The plan of the design shown and the part that was shown before, or its first.
            P.Behind = false;
            P.Plan = [];
            res = designResult(P.Ctx);
            if ~isempty(res) && isfield(res, 'ok') && res.ok
                try
                    plan = P.PlanFcn(res);
                    plan.parts = plan.parts(arrayfun(@gbd.cad.edit.takes, plan.parts));
                    if ~isempty(plan.parts)
                        P.Plan = plan;
                    end
                catch err
                    reportError(P.Ctx, err);
                end
            end
            if isempty(P.Plan)
                [P.Part, P.E] = deal([]);
                showAll(P);
                return
            end
            ids = {P.Plan.parts.id};
            id = ids{1};
            if ~isempty(P.Part) && any(strcmp(P.Part.id, ids))
                id = P.Part.id;
            else
                S = toolInputs(P.Ctx, P.Id);
                if isstruct(S) && isfield(S, 'part') && any(strcmp(S.part, ids))
                    id = S.part;
                end
            end
            choosePart(P, id);
        end

        function accept(P, new)
            % A new list: into the history, the inputs of the tool and the page.
            P.E = new;
            push(P.Histories(P.Part.id), new);
            S = gbd.cad.edit.store(toolInputs(P.Ctx, P.Id), new, P.Part);
            if any(startsWith(fieldnames(S), 'items_'))
                S.part = P.Part.id;
            else
                S = [];
            end
            setToolInputs(P.Ctx, P.Id, S);
            P.State = 'none';
            if isstruct(S) && isfield(S, ['items_' P.Part.id])
                P.State = 'edited';
            end
            if ~any(strcmp({new.items.id}, P.Selected)) && ~isempty(new.items)
                P.Selected = new.items(1).id;
            end
            showAll(P);
        end

        function I = selectedItem(P)
            I = [];
            if ~isempty(P.E)
                I = P.E.items(strcmp({P.E.items.id}, P.Selected));
            end
        end

        function id = strengthTool(P)
            % The calculator that checks the strength of this part.
            if strcmp(P.Part.kind, 'pin') || (strcmp(P.E.body, 'disc') && ~isempty(regexp(P.Part.id, '^(sun|planet)\d?$', 'once')))
                id = 'calc.planetary';
            elseif strcmp(P.E.body, 'disc')
                id = 'calc.gearpair';
            else
                id = 'calc.shaft';
            end
        end

        % ------------------------------------------------------------ showing

        function showAll(P)
            notify(P, 'ExportsChanged');
            lang = language(P.Ctx);
            has = ~isempty(P.E);
            P.Work.Visible = matlab.lang.OnOffSwitchState(has);
            P.PartList.Enable = matlab.lang.OnOffSwitchState(has);
            P.Buttons.design.Visible = matlab.lang.OnOffSwitchState(~has);
            if ~has
                P.PartList.Items = {};
                P.StateLabel.Text = gbd.ui.str('cadedit_no_design', lang);
                return
            end
            parts = P.Plan.parts;
            P.PartList.Items = {parts.(['name_' lang])};
            P.PartList.ItemsData = {parts.id};
            P.PartList.Value = P.Part.id;
            T = gbd.cad.edit.types(P.E.body);
            T = T(~[T.locked] & ~([T.single] & ismember({T.type}, {P.E.items.type})));
            was = P.TypeList.Value;
            P.TypeList.Items = cellfun(@(t) gbd.ui.str(['cadedit_type_' t], lang), {T.type}, 'UniformOutput', false);
            P.TypeList.ItemsData = {T.type};
            if ischar(was) && any(strcmp(was, {T.type}))
                P.TypeList.Value = was;
            end
            P.KeepLength.Visible = matlab.lang.OnOffSwitchState(strcmp(P.E.body, 'shaft'));
            P.W = gbd.cad.edit.check(P.E, P.Part);
            showState(P, lang);
            showList(P);
            showFields(P);
            showDrawing(P);
            update(P.Warnings, P.W, lang, @(id) labelOf(P, id, lang));
        end

        function showState(P, lang)
            % What the list is, its mass and its differences from the design's part.
            t = '';
            if designStale(P.Ctx)
                t = gbd.ui.str('cadedit_state_stale', lang);
            elseif any(strcmp(P.State, {'outdated', 'unread'}))
                t = gbd.ui.str(['cadedit_state_' P.State], lang);
            end
            P.StateLabel.Text = t;
            rows = cell(0, 4);
            color = P.INK;
            if any(strcmp({P.W.severity}, 'error'))
                t = gbd.ui.str('cadedit_mass_none', lang);
                color = P.RED;
            else
                D = gbd.cad.edit.departure(P.E, P.Part);
                t = sprintf(gbd.ui.str('cadedit_mass_design', lang), gbd.ui.fmt(D.design_kg, lang));
                if D.changed
                    t = D.(['text_' lang]);
                    color = P.AMBER;
                end
                k = 1 + strcmp(lang, 'en');
                for d = D.rows
                    type = regexprep(d.item, '\d+$', '');
                    unit = gbd.cad.edit.unitOf(d.field);
                    rows(end + 1, :) = {d.name{k}, gbd.ui.str(['cadedit_f_' type '_' d.field], lang), ...
                        withUnit(d.design, unit, lang), withUnit(d.edited, unit, lang)}; %#ok<AGROW>
                end
            end
            P.MassLabel.Text = t;
            P.MassLabel.FontColor = color;
            P.Differences.Data = rows;
            weak = any(startsWith({P.W.code}, 'strength'));
            P.Buttons.strength.Visible = matlab.lang.OnOffSwitchState(weak);
            P.Buttons.strength.Text = gbd.ui.str(['cadedit_strength_' strrep(strengthTool(P), '.', '_')], lang);
        end

        function showList(P)
            % The list, the operations under their step; the state by word and color.
            lang = language(P.Ctx);
            k = 1 + strcmp(lang, 'en');
            items = P.E.items;
            P.Order = {};
            for I = items(cellfun(@isempty, {items.on}))
                P.Order = [P.Order, {I.id}, {items(strcmp({items.on}, I.id)).id}];
            end
            P.Order = [P.Order, setdiff({items.id}, P.Order, 'stable')];
            mass = NaN(1, numel(items));
            if ~any(strcmp({P.W.severity}, 'error'))
                B = gbd.cad.edit.build(P.E, P.Part);
                mass = 1000 * B.dV * gbd.cad.material(P.Part.material).rho * P.Part.fill;
            end
            data = cell(numel(P.Order), 5);
            state = zeros(numel(P.Order), 1);
            words = {'ok', 'warning', 'error'};
            for r = 1:numel(P.Order)
                j = strcmp({items.id}, P.Order{r});
                d = gbd.cad.edit.describe(P.E, items(j));
                s = {P.W(strcmp({P.W.field}, P.Order{r})).severity};
                state(r) = 1 + max([0, any(strcmp(s, 'warning')), 2 * any(strcmp(s, 'error'))]);
                m = '—';
                if ~isnan(mass(j))
                    m = gbd.ui.fmt(mass(j), lang, 'Significant', 3);
                end
                name = d.name{k};
                if ~isempty(items(j).on)
                    name = ['    ' name]; %#ok<AGROW>
                end
                data(r, :) = {name, d.place{k}, d.size{k}, m, gbd.ui.str(['cadedit_item_' words{state(r)}], lang)};
            end
            P.ItemTable.Data = data;
            removeStyle(P.ItemTable);
            colors = {P.GREEN, P.AMBER, P.RED};
            for c = 1:3
                at = find(state == c);
                if ~isempty(at)
                    addStyle(P.ItemTable, uistyle('FontColor', colors{c}, 'FontWeight', 'bold'), 'cell', ...
                        [at, 5 * ones(numel(at), 1)]);
                end
            end
            P.ItemTable.Selection = find(strcmp(P.Order, P.Selected));
        end

        function showFields(P)
            % A control for each size of the selected item, and the buttons it allows.
            lang = language(P.Ctx);
            delete(P.FieldGrid.Children);
            P.Fields = struct();
            I = selectedItem(P);
            showNote(P, lang);
            H = P.Histories(P.Part.id);
            onOff = @(tf) matlab.lang.OnOffSwitchState(tf);
            P.Buttons.undo.Enable = onOff(H.canUndo);
            P.Buttons.redo.Enable = onOff(H.canRedo);
            P.Buttons.reset.Enable = onOff(~isequaln(P.E.items, gbd.cad.edit.fromPart(P.Part).items));
            if isempty(I)
                set([P.Buttons.remove, P.Buttons.up, P.Buttons.down], 'Enable', 'off');
                return
            end
            T = gbd.cad.edit.types(P.E.body);
            t = T(strcmp({T.type}, I.type));
            P.Buttons.remove.Enable = onOff(~t.locked);
            [~, up] = gbd.cad.edit.move(P.E, I.id, -1);
            [~, down] = gbd.cad.edit.move(P.E, I.id, 1);
            P.Buttons.up.Enable = onOff(up);
            P.Buttons.down.Enable = onOff(down);
            places = {};
            if ~isempty(t.host) && ~strcmp(P.E.body, 'disc')
                places{end + 1} = 'on';
            end
            if t.sided
                places{end + 1} = 'side';
            end
            if ~isempty(t.forms)
                places{end + 1} = 'form';
            end
            n = 1 + numel(places) + numel(t.fields);
            P.FieldGrid.RowHeight = [{'fit'}, repmat({24}, 1, n - 1)];
            h = uilabel(P.FieldGrid, 'FontWeight', 'bold', 'FontSize', 13, 'FontColor', P.INK, 'WordWrap', 'on');
            d = gbd.cad.edit.describe(P.E, I);
            h.Text = d.name{1 + strcmp(lang, 'en')};
            if t.locked
                h.Text = sprintf(gbd.ui.str('cadedit_locked', lang), h.Text);
            end
            h.Layout.Column = [1 3];
            for f = places
                [names, values] = choices(P, f{1}, t, lang);
                label(P, 1 + find(strcmp(places, f{1})), gbd.ui.str(['cadedit_f_' f{1}], lang));
                c = uidropdown(P.FieldGrid, 'Items', names, 'ItemsData', values, ...
                    'ValueChangedFcn', @(~, e) safely(P, @() setField(P, f{1}, e.Value)));
                if any(strcmp(I.(f{1}), values))
                    c.Value = I.(f{1});
                end
                c.Layout.Column = [2 3];
                P.Fields.(f{1}) = c;
            end
            for k = 1:numel(t.fields)
                f = t.fields{k};
                r = 1 + numel(places) + k;
                label(P, r, gbd.ui.str(['cadedit_f_' I.type '_' f], lang));
                v = '';
                if ~isnan(I.(f))
                    v = gbd.ui.fmt(I.(f), lang, 'Significant', 7);
                end
                c = uieditfield(P.FieldGrid, 'text', 'Value', v, 'HorizontalAlignment', 'right', ...
                    'Enable', onOff(~t.locked), 'ValueChangedFcn', @(~, e) safely(P, @() setField(P, f, e.Value)));
                P.Fields.(f) = c;
                c.Layout.Row = r;
                c.Layout.Column = 2;
                u = uilabel(P.FieldGrid, 'Text', strrep(gbd.cad.edit.unitOf(f), '–', ''), 'FontColor', P.MUTED);
                u.Layout.Row = r;
                u.Layout.Column = 3;
            end
        end

        function showNote(P, lang)
            % What is wrong with the selected item and what to do, in full.
            w = P.W(strcmp({P.W.field}, P.Selected));
            P.Note.Text = '';
            P.Note.FontColor = P.MUTED;
            if ~isempty(w)
                P.Note.Text = arrayfun(@(q) gbd.ui.prose([q.(['msg_' lang]) ' ' q.(['action_' lang])], 'plain'), w, ...
                    'UniformOutput', false);
            end
            if any(strcmp({w.severity}, 'error'))
                P.Note.FontColor = P.RED;
            elseif any(strcmp({w.severity}, 'warning'))
                P.Note.FontColor = P.AMBER;
            end
        end

        function label(P, r, text)
            h = uilabel(P.FieldGrid, 'Text', text, 'FontColor', P.INK);
            h.Layout.Row = r;
            h.Layout.Column = 1;
        end

        function [names, values] = choices(P, what, t, lang)
            switch what
                case 'on'
                    hosts = P.E.items(ismember({P.E.items.type}, t.host));
                    values = {hosts.id};
                    names = arrayfun(@(I) labelOf(P, I.id, lang), hosts, 'UniformOutput', false);
                case 'side'
                    values = {'start', 'end'};
                    names = {gbd.ui.str('cadedit_side_start', lang), gbd.ui.str('cadedit_side_end', lang)};
                otherwise
                    values = t.forms;
                    names = cellfun(@(v) gbd.ui.str(['cadedit_form_' v], lang), values, 'UniformOutput', false);
            end
        end

        function s = labelOf(P, id, lang)
            % The name of an item, '—' for one that is gone.
            s = '—';
            I = P.E.items(strcmp({P.E.items.id}, id));
            if ~isempty(I)
                t = gbd.cad.edit.itemName(I);
                s = t{1 + strcmp(lang, 'en')};
            end
        end

        function showDrawing(P)
            gbd.cad.edit.draw(P.Axes, P.E, P.Part, P.W, P.Selected, language(P.Ctx));
        end

        function rowChosen(P, r)
            if ~isempty(r)
                select(P, P.Order{r(1)});
            end
        end

        function g = row(P, parent, widths)
            g = uigridlayout(parent, [1 numel(widths)], 'ColumnWidth', widths, 'RowHeight', {'fit'}, ...
                'Padding', [0 0 0 0], 'ColumnSpacing', 6, 'BackgroundColor', P.BG);
        end

        function b = button(P, parent, key, tip, fcn)
            b = uibutton(parent, 'ButtonPushedFcn', @(~, ~) safely(P, fcn));
            bindText(P, b, 'Text', key);
            if ~isempty(tip)
                bindText(P, b, 'Tooltip', tip);
            end
        end

        function safely(P, fcn)
            % A press or an entry; an error goes to the shell.
            try
                fcn();
            catch err
                if isvalid(P)
                    reportError(P.Ctx, err);
                end
            end
        end
    end

    methods
        function B = document(P)
            % The report of the part shown.
            B = [];
            if isempty(exportWhy(P))
                B = gbd.report.pages.partEdit(P.E, P.Part, P.W);
            end
        end

        function D = datasets(P)
            % Its numbers.
            D = [];
            if isempty(exportWhy(P))
                [~, D] = gbd.report.pages.partEdit(P.E, P.Part, P.W);
            end
        end

        function id = exportWhy(P)
            % There is nothing to write without a part.
            id = '';
            if isempty(P.E)
                id = 'page_export_no_design';
            end
        end
    end
end

% ================================================================ local functions

function g = whole(parent)
g = uigridlayout(parent, [1 1], 'Padding', [0 0 0 0]);
end

function s = withUnit(v, unit, lang)
% A size with its unit, '—' for an item that is not there.
s = '—';
if ~isnan(v)
    s = [gbd.ui.fmt(v, lang) ' ' unit];
end
s = strrep(strrep(s, ' –', ''), ' °', '°');
end

function lines = guideText(lang)
% The rows cadedit_guide_1, cadedit_guide_2, ... with a line between them.
T = gbd.ui.str(lang);
lines = {};
k = 1;
while isfield(T, sprintf('cadedit_guide_%d', k))
    lines = [lines, {T.(sprintf('cadedit_guide_%d', k)), ''}]; %#ok<AGROW>
    k = k + 1;
end
end
