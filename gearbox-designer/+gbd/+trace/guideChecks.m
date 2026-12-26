function [items, k, margin] = guideChecks(checks, lang, counts, opts)
%GUIDECHECKS The checks of a trace entry as the guide reads them: value, limit and margin.
%   [items, k, margin] = gbd.trace.guideChecks(checks, lang)
%   [items, k, margin] = gbd.trace.guideChecks(checks, lang, counts)
%   [items, k, margin] = gbd.trace.guideChecks(checks, lang, counts, Name, Value)
%
%   checks are the checks of an entry (gbd.trace.check), lang 'tr' or 'en'. items holds
%   one text per check, its value against its limit in the number format of lang
%   (gbd.trace.guideNumber) and its margin: "S_H = 1,2369 ≥ 1,2: pay %3,1" ("S_H = 1.2369
%   ≥ 1.2: margin 3.1 %"); a failed check says how far it is short ("%4,2 eksik", "short
%   by 4.2 %"), a check of '==' names its required value ("pass,M1 = 1 (gereken 1)"), a
%   check whose value or limit is infinite is not evaluated (gbd.ui.notEvaluated:
%   "değerlendirilemedi", its number ∞ with its reason, gbd.trace.guideNumber). The
%   margin of a lower limit is value/limit − 1, of an upper limit 1 − value/limit.
%   counts (a cellstr, default none) names the checks of a count or a flag (n_gap ≥ 1),
%   whose ratio to their limit means nothing: they and a check of '==' say only whether
%   they hold. k is the index of the check that governs, the one with the smallest margin
%   among the others (0 when none has one), and margin that margin (NaN when k is 0).
%   Options:
%     'Units'  the values of the entry's rows (gbd.trace.guideValues): the unit of the
%              row a check names follows its value and its limit ("v_1 = 73,938 m/s ≤
%              200 m/s"); none for a check no row names (default: no units)
%     'Lives'  an nx2 cell of the checks of a rating life, each the start of a check's
%              name and its life exponent p ({'L_10,mis', 10/3}): a life goes with the
%              load to the power −p, so its margin in load, (L/L_req)^(1/p) − 1, is the
%              one compared with the margins of the other checks; its text gives both,
%              "pay %69 (yükte %17)" ("margin 69 % (17 % in load)") (default none)
%     'Points' a cellstr naming the checks of a percentage (r_flat ≥ r_flat,min), whose
%              margin is their difference in percentage points, value − limit for a
%              lower limit and limit − value for an upper one: "pay 30 puan" ("margin 30
%              percentage points"); it is compared with the others as a share,
%              points/100 (default none)

arguments
    checks
    lang
    counts = {}
    opts.Units = []
    opts.Lives cell = cell(0, 2)
    opts.Points = {}
end
tr = strcmp(lang, 'tr');
ops = struct('ge', '≥', 'le', '≤', 'eq', '=', 'lt', '<', 'gt', '>');
c = reshape(checks, 1, []);
required = {'gereken', 'required'};
items = cell(1, numel(c));
m = NaN(1, numel(c));
for j = 1:numel(c)
    x = c(j);
    points = any(strcmp(x.quantity, opts.Points));
    scale = abs(x.limit);
    if points
        scale = 100;                                 % the difference in points, as a share
    end
    switch x.op
        case {'>=', '>'}
            m(j) = (x.value - x.limit) / scale;
        case {'<=', '<'}
            m(j) = (x.limit - x.value) / scale;
    end
    if any(strcmp(x.quantity, counts)) || strcmp(x.op, '==') || ~isfinite(m(j))
        m(j) = NaN;
    end
    unit = unitOf(opts.Units, x.quantity);
    num = @(y) gbd.trace.guideNumber(y, lang, 'Unit', unit, 'Attach', true);
    if strcmp(x.op, '==')
        head = sprintf('%s = %s (%s %s)', x.quantity, num(x.value), required{1 + ~tr}, num(x.limit));
    else
        head = sprintf('%s = %s %s %s', x.quantity, num(x.value), ops.(opKey(x.op)), num(x.limit));
    end
    if isinf(x.limit) && isfinite(x.value)            % its data is missing: no limit to show
        head = sprintf('%s = %s', x.quantity, num(x.value));
    end
    load = '';
    p = lifeExponent(opts.Lives, x.quantity);
    if ~isnan(m(j)) && points
        pct = gbd.ui.fmt(100 * abs(m(j)), lang, 'Significant', 2);
    elseif ~isnan(m(j)) && ~isempty(p) && x.value > 0 && x.limit > 0
        q = (x.value / x.limit)^(1 / p) - 1;
        load = gbd.ui.byLang(lang, sprintf(' (yükte %%%s)', pctText(abs(q), lang)), ...
            sprintf(' (%s %% in load)', pctText(abs(q), lang)));
        m(j) = q;
        pct = pctText(abs(x.value / x.limit - 1), lang);
    elseif ~isnan(m(j))
        pct = pctText(abs(m(j)), lang);
    end
    if ~isempty(gbd.ui.notEvaluated([x.value, x.limit]))   % an infinite value: nothing to compare
        tail = lower(gbd.ui.stateWord('not_evaluated', lang));
    elseif isnan(m(j))
        words = {'sağlanmıyor', 'not met'; 'sağlanıyor', 'met'};
        tail = words{1 + x.pass, 2 - tr};
    elseif points && x.pass && tr
        tail = ['pay ' pct ' puan'];
    elseif points && x.pass
        tail = ['margin ' pct ' percentage points'];
    elseif points && tr
        tail = ['sağlanmıyor, ' pct ' puan eksik'];
    elseif points
        tail = ['not met, short by ' pct ' percentage points'];
    elseif x.pass && tr
        tail = ['pay %' pct load];
    elseif x.pass
        tail = ['margin ' pct ' %' load];
    elseif tr
        tail = ['sağlanmıyor, %' pct ' eksik' load];
    else
        tail = ['not met, short by ' pct ' %' load];
    end
    items{j} = [head ': ' tail];
end
[margin, k] = min(m);
if isempty(k) || isnan(margin)
    k = 0;
    margin = NaN;
end
end

function s = pctText(x, lang)
% A share in percent, two significant digits.
s = gbd.ui.fmt(100 * x, lang, 'Significant', 2);
end

function u = unitOf(V, name)
% The unit of row name in V; '' without V or without such a row.
u = '';
if isa(V, 'containers.Map') && isKey(V, name)
    u = V(name).u;
end
end

function p = lifeExponent(lives, name)
% The life exponent of the check name; [] when it is no life check.
p = [];
for r = 1:size(lives, 1)
    if startsWith(name, lives{r, 1})
        p = lives{r, 2};
        return
    end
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
