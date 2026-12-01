function [items, k, margin] = guideChecks(checks, lang, counts)
%GUIDECHECKS The checks of a trace entry as the guide reads them: value, limit and margin.
%   [items, k, margin] = gbd.trace.guideChecks(checks, lang)
%   [items, k, margin] = gbd.trace.guideChecks(checks, lang, counts)
%
%   checks are the checks of an entry (gbd.trace.check), lang 'tr' or 'en'. items holds
%   one text per check, its value against its limit in the number format of lang
%   (gbd.ui.fmt) and its margin: "S_H = 1,2369 ≥ 1,2: pay %3,1" ("S_H = 1.2369 ≥ 1.2:
%   margin 3.1 %"); a failed check says how far it is short ("%4,2 eksik", "short by
%   4.2 %"), a check of '==' names its required value ("pass,M1 = 1 (gereken 1)"). The
%   margin of a lower limit is value/limit − 1, of an upper limit 1 − value/limit.
%   counts (a cellstr, default none) names the checks of a count or a flag (n_gap ≥ 1),
%   whose ratio to their limit means nothing: they and a check of '==' say only whether
%   they hold. k is the index of the check that governs, the one with the smallest margin
%   among the others (0 when none has one), and margin that margin (NaN when k is 0).

if nargin < 3
    counts = {};
end
tr = strcmp(lang, 'tr');
ops = struct('ge', '≥', 'le', '≤', 'eq', '=', 'lt', '<', 'gt', '>');
c = reshape(checks, 1, []);
required = {'gereken', 'required'};
items = cell(1, numel(c));
m = NaN(1, numel(c));
for j = 1:numel(c)
    x = c(j);
    switch x.op
        case {'>=', '>'}
            m(j) = (x.value - x.limit) / abs(x.limit);
        case {'<=', '<'}
            m(j) = (x.limit - x.value) / abs(x.limit);
    end
    if any(strcmp(x.quantity, counts)) || strcmp(x.op, '==') || ~isfinite(m(j))
        m(j) = NaN;
    end
    if strcmp(x.op, '==')
        head = sprintf('%s = %s (%s %s)', x.quantity, gbd.ui.fmt(x.value, lang), ...
            required{1 + ~tr}, gbd.ui.fmt(x.limit, lang));
    else
        head = sprintf('%s = %s %s %s', x.quantity, gbd.ui.fmt(x.value, lang), ops.(opKey(x.op)), ...
            gbd.ui.fmt(x.limit, lang));
    end
    if isnan(m(j))
        words = {'sağlanmıyor', 'not met'; 'sağlanıyor', 'met'};
        tail = words{1 + x.pass, 2 - tr};
    else
        pct = gbd.ui.fmt(100 * abs(m(j)), lang, 'Significant', 2);
        if x.pass && tr
            tail = ['pay %' pct];
        elseif x.pass
            tail = ['margin ' pct ' %'];
        elseif tr
            tail = ['sağlanmıyor, %' pct ' eksik'];
        else
            tail = ['not met, short by ' pct ' %'];
        end
    end
    items{j} = [head ': ' tail];
end
[margin, k] = min(m);
if isempty(k) || isnan(margin)
    k = 0;
    margin = NaN;
end
end

function key = opKey(op)
% The field of ops for the operator of a check.
switch op
    case '>=', key = 'ge';
    case '<=', key = 'le';
    case '==', key = 'eq';
    case '<',  key = 'lt';
    case '>',  key = 'gt';
end
end
