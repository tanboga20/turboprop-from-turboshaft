classdef CheckTable < handle
%CHECKTABLE The checks of a result, each state by word and color.
%   C = gbd.tools.CheckTable(parent) puts the table in parent; C.Table is the component a
%   page places. Its columns are Kontrol, Durum, Değer, Sınır, Birim and Açıklama (Check,
%   State, Value, Limit, Unit, Explanation), every text whole (gbd.tools.TextTable). The
%   state reads as a word (gbd.ui.stateWord) on a colored ground: Uygun green, Uygun değil
%   red, Değerlendirilemedi amber (Passed, Failed, Not evaluated), so a check that cannot
%   be evaluated never looks passed; its explanation says why. A value or limit that is not
%   known reads '—', an infinite one ∞ with its cause (gbd.ui.valueText: '∞ (yük yok)'),
%   its check not evaluated and its explanation saying why.
%
%   update(C, checks, lang)         shows checks (gbd.calc.check rows) in lang
%   update(C, checks, lang, cause)  an infinite value read with cause, 'zero_load' or
%                                   'unbounded' (the default; gbd.ui.causeOf of the
%                                   result's zero_load); an infinite limit is always
%                                   unbounded
%   c = rows(C)              the cells shown, one row per check
%   s = states(C)            the state behind the color of each row

    properties (SetAccess = private)
        Table       % the component of the table
    end

    properties (Access = private)
        Cells       % gbd.tools.TextTable
    end

    methods
        function C = CheckTable(parent)
            C.Cells = gbd.tools.TextTable(parent, {'main', 'state', 'number', 'number', 'word', 'text'});
            C.Table = C.Cells.Component;
        end

        function update(C, checks, lang, cause)
            if nargin < 4
                cause = 'unbounded';
            end
            columns = cellfun(@(k) gbd.ui.str(k, lang), {'page_col_check', 'page_col_state', ...
                'page_col_value', 'page_col_limit', 'page_col_unit', 'page_col_reason'}, 'UniformOutput', false);
            n = numel(checks);
            data = cell(n, 6);
            for k = 1:n
                c = checks(k);
                data(k, :) = {c.(['label_' lang]), gbd.ui.stateWord(c.state, lang), ...
                    number(c.value, lang, cause), number(c.limit, lang, 'unbounded'), c.unit, ...
                    c.(['reason_' lang])};
            end
            show(C.Cells, columns, data, reshape({checks.state}, 1, []));
        end

        function c = rows(C)
            c = C.Cells.Data;
        end

        function s = states(C)
            s = C.Cells.Classes;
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
