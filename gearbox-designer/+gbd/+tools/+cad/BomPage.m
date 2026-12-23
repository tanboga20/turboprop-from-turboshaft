classdef BomPage < gbd.tools.cad.PlanPage
%BOMPAGE The page of the tool Parts list (Parça listesi), cad.bom.
%   P = gbd.tools.cad.BomPage(parent, ctx)
%
%   The bill of materials of the parts ticked on the page of the part models (gbd.cad.bom):
%   the list, the product tree (gbd.cad.bomTree) and the totals, each total with the reason
%   when it is not known. The masses CATIA has measured stand in it when the job of the window
%   has built these parts. A row of the list shows below it how the part is made and where a
%   bought one comes from.
%   The buttons write the list as CSV or as an Excel workbook (gbd.cad.writeBom) in the
%   language of the window. A file that is there is kept; the message names the new one.
%
%   Besides the methods of gbd.tools.cad.PlanPage:
%     selectRow(P, k)          what is known about row k
%     file = save(P, kind)     'csv' or 'xlsx'; '' when the user gives up or it fails

    properties (SetAccess = private)
        T                       % gbd.cad.bom
        S
        Buttons = struct()      % csv, xlsx
        Summary                 % the line of the totals
        Message
        List                    % the table of the list
        Detail                  % what is known about the row selected
        Tree                    % the table of the product tree
        Totals = struct()       % the labels value and note of pieces, cad, readback, model, difference
    end

    properties (Access = private)
        MessageFcn = []
        Row = 0                 % the row selected
    end

    properties (Constant, Access = private)
        LIST = {'part_no', 'name', 'qty', 'material', 'make_buy', 'mass_each_kg', 'mass_total_kg', ...
            'mass_readback_kg', 'mfg_type'}
        TREE = {'position', 'part_no', 'name', 'qty', 'mass_total_kg'}
        TOTALS = {'pieces', 'cad', 'readback', 'model', 'difference'}
    end

    methods
        function P = BomPage(parent, ctx)
            P@gbd.tools.cad.PlanPage(parent, ctx, 'cad.bom', 'cadpages_bom_intro');
            build(P);
            readPlan(P);
        end

        function relabel(P)
            relabel@gbd.tools.cad.PlanPage(P);
            showMessage(P);
        end

        function selectRow(P, k)
            P.Row = k;
            showDetail(P);
        end

        function file = save(P, kind)
            lang = language(P.Ctx);
            base = [gbd.cad.asciiName(P.S.project) '-' gbd.ui.str('cadpages_bom_file', lang)];
            asked = char(askSaveFile(P.Ctx, ['.' kind], [base '.' kind]));
            file = '';
            if isempty(asked)
                return
            end
            [folder, base] = fileparts(asked);
            try
                F = gbd.cad.writeBom(P.T, P.S, folder, base, lang, {kind});
            catch err
                if ~strcmp(err.identifier, 'gbd:io:write')
                    rethrow(err);
                end
                say(P, 'error', 'cadpages_write_failed', folder);
                return
            end
            file = F.(kind);
            say(P, 'ok', 'cadpages_bom_saved', file);
        end
    end

    methods (Access = protected)
        function refresh(P)
            lang = language(P.Ctx);
            job = state(P);
            C = [];
            if isCurrent(job)
                C = job.Compare;
            end
            [P.T, P.S] = gbd.cad.bom(job.Plan, C, lang);
            T = P.T;                                    %#ok<*PROP>
            some = height(T) > 0;
            P.Buttons.csv.Enable = matlab.lang.OnOffSwitchState(some);
            P.Buttons.xlsx.Enable = P.Buttons.csv.Enable;
            P.List.Data = cellsOf(T, P.LIST, lang);
            N = gbd.cad.bomTree(T, P.S);
            data = cellsOf(N, P.TREE, lang);
            for r = 1:height(N)
                data{r, 3} = [repmat(' ', 1, 4 * (N.level(r) - 1)) data{r, 3}];
            end
            P.Tree.Data = data;
            removeStyle(P.Tree);
            addStyle(P.Tree, uistyle('HorizontalAlignment', 'right'), 'column', [4 5]);
            addStyle(P.Tree, uistyle('FontWeight', 'bold'), 'row', find(N.level < 3));
            for t = P.TOTALS
                [value, note] = total(P.S, t{1}, lang);
                P.Totals.(t{1}).value.Text = value;
                P.Totals.(t{1}).note.Text = note;
            end
            P.Summary.Text = sprintf(gbd.ui.str('cadpages_bom_summary', lang), gbd.ui.fmt(height(T), lang), ...
                gbd.ui.fmt(P.S.pieces, lang), total(P.S, 'cad', lang));
            P.Row = min(P.Row, height(T));
            showDetail(P);
        end
    end

    methods (Access = private)
        function build(P)
            set(P.Work, 'RowHeight', {'fit', 0, '1x'}, 'ColumnWidth', {'1x'});
            r = row(P, P.Work, {'1x', 'fit', 'fit'});
            P.Summary = label(P, r);
            set(P.Summary, 'FontWeight', 'bold', 'FontSize', 13);
            P.Buttons.csv = button(P, r, 'cadpages_bom_csv', 'cadpages_bom_csv_tip', @() save(P, 'csv'));
            P.Buttons.xlsx = button(P, r, 'cadpages_bom_xlsx', 'cadpages_bom_xlsx_tip', @() save(P, 'xlsx'));
            P.Message = label(P, P.Work);
            tabs = uitabgroup(P.Work);
            [~, g] = tab(P, tabs, 'cadbom_sheet_list', {'1x', 'fit'});
            P.List = uitable(g, 'RowName', {}, 'FontSize', 12, 'SelectionType', 'row', 'Multiselect', 'off', ...
                'Data', cell(0, 9), ...
                'SelectionChangedFcn', @(~, e) safely(P, @() rowChosen(P, e.Selection)));
            headings(P, P.List, 'cadpages_bom_col_', P.LIST);
            fitColumns(P, P.List, tabs, {96, '4x', 48, '2x', 84, 96, 90, 90, '2x'}, ...
                {92, 190, 48, 140, 84, 96, 86, 86, 140}, 960);
            addStyle(P.List, uistyle('HorizontalAlignment', 'right'), 'column', [3 6 7 8]);
            P.Detail = label(P, g);
            [~, g] = tab(P, tabs, 'cadbom_sheet_tree', {'fit', '1x'});
            label(P, g, 'cadpages_bom_tree_note');
            P.Tree = uitable(g, 'RowName', {}, 'FontSize', 12, 'Data', cell(0, 5), ...
                'ColumnWidth', {70, 120, '1x', 70, 110});
            headings(P, P.Tree, 'cadpages_bom_col_', P.TREE);
            [~, g] = tab(P, tabs, 'cadbom_totals', {'fit', '1x'});
            g = uigridlayout(g, [5 3], 'RowHeight', repmat({'fit'}, 1, 5), 'ColumnWidth', {'fit', 'fit', '1x'}, ...
                'Padding', [0 0 0 0], 'RowSpacing', 12, 'ColumnSpacing', 16, ...
                'BackgroundColor', P.BG);
            for t = P.TOTALS
                h = label(P, g, ['cadpages_bom_total_' t{1}]);
                h.WordWrap = 'off';
                h = label(P, g);
                set(h, 'WordWrap', 'off', 'FontWeight', 'bold', 'HorizontalAlignment', 'right');
                P.Totals.(t{1}) = struct('value', h, 'note', label(P, g));
                P.Totals.(t{1}).note.FontColor = P.MUTED;
            end
            guide(P, tabs, 'cadpages_bom_guide_');
        end

        function rowChosen(P, r)
            if ~isempty(r)
                selectRow(P, r(1));
            end
        end

        function showDetail(P)
            % How the part of the row is made and where a bought one comes from.
            lang = language(P.Ctx);
            if P.Row < 1
                P.Detail.Text = gbd.ui.str('cadpages_bom_detail_none', lang);
                return
            end
            t = P.T(P.Row, :);
            text = sprintf(gbd.ui.str(['cadpages_bom_detail_' char(t.make_buy_id)], lang), t.name);
            if strcmp(t.make_buy_id, 'make')
                text = sprintf('%s %s %s', text, gbd.ui.sentence(t.mfg_type, lang), t.mfg_evidence);
            elseif contains(t.source, gbd.ui.str('cad_representative', lang))
                text = sprintf('%s %s', text, gbd.ui.str('cadpages_bom_representative', lang));
            else
                text = sprintf('%s %s', text, gbd.ui.sentence(t.source, lang));
            end
            P.Detail.Text = text;
        end

        function say(P, tone, key, varargin)
            text = gbd.calc.shared.say(key, varargin{:});
            colors = struct('ok', P.GREEN, 'error', P.RED);
            P.MessageFcn = @(lang) text{1 + strcmp(lang, 'en')};
            P.Message.FontColor = colors.(tone);
            showMessage(P);
            showOutputMessage(P.Ctx, P.MessageFcn, tone);
        end

        function showMessage(P)
            if ~isempty(P.MessageFcn)
                P.Message.Text = P.MessageFcn(language(P.Ctx));
                P.Work.RowHeight{2} = 'fit';
            end
        end
    end
end

% ================================================================ local functions

function data = cellsOf(T, names, lang)
% The columns of a table as texts, a number that is not known as a dash.
data = cell(height(T), numel(names));
for j = 1:numel(names)
    v = T.(names{j});
    for r = 1:height(T)
        if ~isnumeric(v)
            data{r, j} = char(v(r));
        elseif isnan(v(r))
            data{r, j} = '—';
        else
            data{r, j} = gbd.ui.fmt(v(r), lang, 'Significant', 3);
        end
    end
end
end

function [value, note] = total(S, name, lang)
% A total with its unit, and why it is not known or what it means.
if strcmp(name, 'pieces')
    [value, note] = deal(gbd.ui.fmt(S.pieces, lang), gbd.ui.str('cadpages_bom_pieces_note', lang));
    return
end
x = S.([name '_kg']);
if isnan(x)
    [value, note] = deal('—', S.([name '_reason_' lang]));
    return
end
value = [gbd.ui.fmt(x, lang, 'Decimals', 1) ' kg'];
if strcmp(name, 'difference')
    note = S.(['note_' lang]);
else
    note = gbd.ui.str(['cadpages_bom_' name '_note'], lang);
end
end
