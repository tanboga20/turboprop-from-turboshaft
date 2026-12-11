classdef WarningTable < handle
%WARNINGTABLE The warnings of a result: a table whose rows lead to their fields.
%   W = gbd.tools.WarningTable(parent, onClick) puts the table in parent. Its columns
%   are Önem, İleti, Ne yapabilirsiniz and Alan (Severity, Message, What you can do,
%   Field); the severity reads as a word and a color: Bilgi, Uyarı, Hata (Info,
%   Warning, Error). A click on a row calls onClick(field) with the input id of its
%   warning ('' for a warning without a field), so the page can show that field.
%
%   update(W, warnings, lang, fieldLabel)  shows warnings (gbd.calc.warn rows) in
%                       lang; fieldLabel(id) gives the typeset label of the field id
%   click(W, k)         the same as a click on row k
%   c = rows(W)         the cells shown, one row per warning
%   The calculator page and the design result both use it. The message and the action
%   are plain text: every symbol of their source form (C_{req}, M_{alt}, S_H) in the
%   plain form (gbd.ui.prose: Creq, Malt, SH).

    properties (SetAccess = private)
        Table       % the uitable
    end

    properties (Access = private)
        OnClick     % onClick(field) of a row
        Fields = {} % the field of each row
    end

    methods
        function W = WarningTable(parent, onClick)
            W.OnClick = onClick;
            W.Table = uitable(parent, 'RowName', {}, 'Data', cell(0, 4), 'FontSize', 12, ...
                'ColumnWidth', {80, '2x', '2x', '1x'}, 'ClickedFcn', @(~, e) clicked(W, e));
        end

        function update(W, warnings, lang, fieldLabel)
            W.Table.ColumnName = cellfun(@(k) gbd.ui.str(k, lang), {'page_col_severity', ...
                'page_col_message', 'page_col_action', 'page_col_field'}, 'UniformOutput', false);
            n = numel(warnings);
            data = cell(n, 4);
            for k = 1:n
                w = warnings(k);
                field = '—';
                if ~isempty(w.field)
                    field = fieldLabel(w.field);
                end
                data(k, :) = {gbd.ui.str(['page_severity_' w.severity], lang), ...
                    gbd.ui.prose(w.(['msg_' lang]), 'plain'), gbd.ui.prose(w.(['action_' lang]), 'plain'), field};
            end
            W.Table.Data = data;
            W.Fields = {warnings.field};
            removeStyle(W.Table);
            colors = {'info', gbd.tools.Page.BLUE; 'warning', gbd.tools.Page.AMBER; ...
                'error', gbd.tools.Page.RED};
            for j = 1:size(colors, 1)
                r = find(strcmp({warnings.severity}, colors{j, 1}));
                if ~isempty(r)
                    addStyle(W.Table, uistyle('FontColor', colors{j, 2}, 'FontWeight', 'bold'), ...
                        'cell', [r(:), ones(numel(r), 1)]);
                end
            end
        end

        function click(W, k)
            if k >= 1 && k <= numel(W.Fields)
                W.OnClick(W.Fields{k});
            end
        end

        function c = rows(W)
            c = W.Table.Data;
        end
    end

    methods (Access = private)
        function clicked(W, e)
            % A click on the table: the row clicked, none on its heading.
            r = e.InteractionInformation.Row;
            if isscalar(r)
                click(W, r);
            end
        end
    end
end
