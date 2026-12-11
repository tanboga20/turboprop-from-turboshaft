classdef CheckTable < handle
%CHECKTABLE The checks of a result, each state by word and color.
%   C = gbd.tools.CheckTable(parent) puts the table in parent. Its columns are Kontrol,
%   Durum, Değer, Sınır, Birim and Açıklama (Check, State, Value, Limit, Unit,
%   Explanation). The state reads as a word on a colored cell: Geçti green, Bulgu var
%   red, Değerlendirilemedi amber (Passed, Finding, Not evaluated), so a check that
%   cannot be evaluated never looks passed; its explanation says why. A value or limit
%   that is not known reads '—', an infinite one ∞ with its cause (gbd.ui.valueText:
%   '∞ (yük sıfır)'), its check not evaluated and its explanation saying why.
%
%   update(C, checks, lang)         shows checks (gbd.calc.check rows) in lang
%   update(C, checks, lang, cause)  an infinite value read with cause, 'zero_load' or
%                                   'unbounded' (the default; gbd.ui.causeOf of the
%                                   result's zero_load); an infinite limit is always
%                                   unbounded
%   c = rows(C)              the cells shown, one row per check

    properties (SetAccess = private)
        Table       % the uitable
    end

    methods
        function C = CheckTable(parent)
            C.Table = uitable(parent, 'RowName', {}, 'Data', cell(0, 6), 'FontSize', 12, ...
                'ColumnWidth', {'2x', 130, 'fit', 'fit', 'fit', '3x'});
        end

        function update(C, checks, lang, cause)
            if nargin < 4
                cause = 'unbounded';
            end
            C.Table.ColumnName = cellfun(@(k) gbd.ui.str(k, lang), {'page_col_check', ...
                'page_col_state', 'page_col_value', 'page_col_limit', 'page_col_unit', ...
                'page_col_reason'}, 'UniformOutput', false);
            n = numel(checks);
            data = cell(n, 6);
            for k = 1:n
                c = checks(k);
                data(k, :) = {c.(['label_' lang]), gbd.ui.str(['page_state_' c.state], lang), ...
                    number(c.value, lang, cause), number(c.limit, lang, 'unbounded'), c.unit, ...
                    c.(['reason_' lang])};
            end
            C.Table.Data = data;
            removeStyle(C.Table);
            styles = {'pass', gbd.tools.Page.GREEN, [0.890 0.965 0.918]
                'finding', gbd.tools.Page.RED, [0.992 0.925 0.918]
                'not_evaluated', gbd.tools.Page.AMBER, [1 0.957 0.851]};
            for j = 1:size(styles, 1)
                r = find(strcmp({checks.state}, styles{j, 1}));
                if ~isempty(r)
                    addStyle(C.Table, uistyle('FontColor', styles{j, 2}, 'BackgroundColor', styles{j, 3}, ...
                        'FontWeight', 'bold'), 'cell', [r(:), 2 * ones(numel(r), 1)]);
                end
            end
        end

        function c = rows(C)
            c = C.Table.Data;
        end
    end
end

function s = number(x, lang, cause)
% A value of a check in the format of lang, an infinite one as ∞ with its cause; '—' when
% it is not known.
if isempty(x) || all(isnan(x))
    s = '—';
else
    s = gbd.ui.valueText(x, lang, 'Cause', cause);
end
end
