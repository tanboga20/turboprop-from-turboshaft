classdef CoverageTable < handle
%COVERAGETABLE What a tool covers: each item with its state and the reason.
%   K = gbd.tools.CoverageTable(parent) puts the table in parent. Its columns are Konu,
%   Durum and Gerekçe (Item, State, Reason); the state reads as a word and a color:
%   Destekleniyor green, Kısmi amber, Desteklenmiyor red (Supported, Partial, Not
%   supported).
%
%   update(K, coverage, lang)  shows coverage (item_tr/en, state, reason_tr/en) in lang
%   c = rows(K)                the cells shown, one row per item

    properties (SetAccess = private)
        Table       % the uitable
    end

    methods
        function K = CoverageTable(parent)
            K.Table = uitable(parent, 'RowName', {}, 'Data', cell(0, 3), 'FontSize', 12, ...
                'ColumnWidth', {'2x', 130, '3x'});
        end

        function update(K, coverage, lang)
            K.Table.ColumnName = cellfun(@(k) gbd.ui.str(k, lang), ...
                {'page_col_item', 'page_col_state', 'page_col_why'}, 'UniformOutput', false);
            n = numel(coverage);
            data = cell(n, 3);
            for k = 1:n
                c = coverage(k);
                data(k, :) = {c.(['item_' lang]), gbd.ui.str(['page_coverage_' c.state], lang), ...
                    c.(['reason_' lang])};
            end
            K.Table.Data = data;
            removeStyle(K.Table);
            colors = {'supported', gbd.tools.Page.GREEN; 'partial', gbd.tools.Page.AMBER; ...
                'unsupported', gbd.tools.Page.RED};
            for j = 1:size(colors, 1)
                r = find(strcmp({coverage.state}, colors{j, 1}));
                if ~isempty(r)
                    addStyle(K.Table, uistyle('FontColor', colors{j, 2}, 'FontWeight', 'bold'), ...
                        'cell', [r(:), 2 * ones(numel(r), 1)]);
                end
            end
        end

        function c = rows(K)
            c = K.Table.Data;
        end
    end
end
