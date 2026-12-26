classdef CoverageTable < handle
%COVERAGETABLE What a tool covers: each item with its state and the reason.
%   K = gbd.tools.CoverageTable(parent) puts the table in parent; K.Table is the component
%   a page places. Its columns are Konu, Durum and Gerekçe (Item, State, Reason), every
%   text whole (gbd.tools.TextTable); the state reads as a word and a color:
%   Destekleniyor green, Kısmi amber, Desteklenmiyor red (Supported, Partial, Not
%   supported).
%
%   update(K, coverage, lang)  shows coverage (item_tr/en, state, reason_tr/en) in lang
%   c = rows(K)                the cells shown, one row per item
%   c = columns(K)             the headings shown

    properties (SetAccess = private)
        Table       % the component of the table
    end

    properties (Access = private)
        Cells       % gbd.tools.TextTable
    end

    methods
        function K = CoverageTable(parent)
            K.Cells = gbd.tools.TextTable(parent, {'main', 'state', 'text'});
            K.Table = K.Cells.Component;
        end

        function update(K, coverage, lang)
            heads = cellfun(@(k) gbd.ui.str(k, lang), {'page_col_item', 'page_col_state', 'page_col_why'}, ...
                'UniformOutput', false);
            n = numel(coverage);
            data = cell(n, 3);
            for k = 1:n
                c = coverage(k);
                data(k, :) = {c.(['item_' lang]), gbd.ui.str(['page_coverage_' c.state], lang), ...
                    c.(['reason_' lang])};
            end
            show(K.Cells, heads, data, reshape({coverage.state}, 1, []));
        end

        function c = rows(K)
            c = K.Cells.Data;
        end

        function c = columns(K)
            c = K.Cells.ColumnName;
        end
    end
end
