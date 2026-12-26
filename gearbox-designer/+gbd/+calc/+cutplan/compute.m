function out = compute(in)
%COMPUTE The bar cutting plan: which blanks are sawn from which bar.
%   out = gbd.calc.cutplan.compute(in) follows the calculator contract
%   (gbd.calc.validateOut) for the inputs in of gbd.calc.cutplan.spec: bars of one length
%   Lbar_mm, the end trim trim_mm no blank is cut from, the saw kerf kerf_mm between two
%   blanks, and the table blanks with the columns D_mm, L_mm and qty.
%
%   Inside, every length is a whole number of 0.01 mm: a blank, the trim and the kerf rounded
%   up, the bar down. The blanks of one bar need sum(l) + (n - 1) kerf <= Lbar - trim, which is a
%   capacity Lbar - trim + kerf and a weight l + kerf per blank. Each diameter is a plan of
%   its own: gbd.calc.cutplan.pack lays its blanks out, gbd.calc.cutplan.lowerBound gives
%   the number of bars no plan goes below, computed without the plan.
%
%   Checks: fit (the longest blank against the length a bar gives) and minimum (the bars of
%   the plan against the lower bound: equal, the minimum is proven; more, it is not
%   evaluated, whatever the search found). With a wrong input or a blank that is too long
%   there is no plan. A row of the table without any value is not used, nor one with the
%   quantity 0. At most 2000 blanks are planned, an assumption of the app that keeps the
%   list and the drawing readable.
%   The headline is the number of bars to buy. The rows give the bars of each diameter, the
%   scrap (all of the bought volume that is no blank, and its three parts) and, for each
%   set of bars cut alike, the lengths to cut and the length left over. Every text comes
%   from data/strings/cutplan.csv.

MOST = 2000;
S = gbd.calc.cutplan.spec();
label = struct();
for f = S.inputs
    label.(f.id) = {f.label_tr, f.label_en};
end

% ---------------------------------------------------------------- inputs
[warnings, bad] = gbd.calc.shared.checkInputs(in, S, {'Lbar_mm', 'trim_mm', 'kerf_mm'});
[T, w] = blanksOf(in.blanks, MOST);
if ~isempty(w)
    warnings = [warnings, w];
    bad{end + 1} = 'blanks';
end
ok = isempty(bad);
why = {};
if ~ok
    why = say('cutplan_reason_inputs', {strjoin(cellfun(@(id) label.(id){1}, bad, 'UniformOutput', false), ', '), ...
        strjoin(cellfun(@(id) label.(id){2}, bad, 'UniformOutput', false), ', ')});
end

% ---------------------------------------------------------------- does every blank fit
[usable, longest] = deal(NaN);
fits = false;
if ok
    trim = up(in.trim_mm);
    kerf = up(in.kerf_mm);
    usable = max(floor(100 * in.Lbar_mm + 1e-6) - trim, 0);
    [longest, at] = max(T.l);
    fits = longest <= usable;
    if ~fits
        why = say('cutplan_reason_fit');
        need = longest + trim;
        most = S.inputs(strcmp({S.inputs.id}, 'Lbar_mm')).hi;
        action = say('cutplan_too_long_action', mm(need));
        if need > 100 * most
            action = say('cutplan_too_long_shorten', mm(usable));
        end
        warnings(end + 1) = gbd.calc.warn('cutplan_too_long', 'blanks', 'warning', ...
            say('cutplan_too_long_msg', T.row(at), mm(longest), mm(usable)), action);
    end
end

% ---------------------------------------------------------------- a plan for each diameter
G = struct('D', {}, 'n', {}, 'bars', {}, 'low', {}, 'complete', {}, 'lengths', {}, 'cuts', {});
if ok && fits
    for D = unique(T.D, 'stable').'
        l = reshape(repelem(T.l(T.D == D), T.qty(T.D == D)), 1, []);
        low = gbd.calc.cutplan.lowerBound(l + kerf, usable + kerf);
        [bars, complete] = gbd.calc.cutplan.pack(l + kerf, usable + kerf, low);
        G(end + 1) = struct('D', D, 'n', numel(l), 'bars', numel(bars), 'low', low, ...
            'complete', complete, 'lengths', sort(unique(l), 'descend'), ...
            'cuts', cutsOf(bars, l, usable, kerf)); %#ok<AGROW>
    end
end
[bars, low] = deal(NaN);
if ~isempty(G)
    bars = sum([G.bars]);
    low = sum([G.low]);
end

% ---------------------------------------------------------------- checks and warnings
checks = gbd.calc.shared.limitCheck('fit', say('cutplan_check_fit'), longest / 100, usable / 100, 'mm', 'max', why);
if isnan(bars)
    checks(end + 1) = gbd.calc.check('minimum', say('cutplan_check_minimum'), 'not_evaluated', NaN, NaN, '–', why);
elseif bars == low
    checks(end + 1) = gbd.calc.check('minimum', say('cutplan_check_minimum'), 'pass', bars, low, '–', ...
        say('cutplan_reason_proven', count(low, 'bar')));
else
    checks(end + 1) = gbd.calc.check('minimum', say('cutplan_check_minimum'), 'not_evaluated', bars, low, '–', ...
        say('cutplan_reason_gap', count(bars, 'bar'), count(low, 'bar')));
    gaps = G([G.bars] > [G.low]);
    items = arrayfun(@(g) say('cutplan_gap_item', mm(g.D), count(g.low, 'bar'), count(g.bars, 'bar')), gaps, ...
        'UniformOutput', false);
    items = vertcat(items{:});
    how = 'searched';                           % no plan with fewer bars is left to find
    if ~all([gaps.complete])
        how = 'open';
    end
    warnings(end + 1) = gbd.calc.warn('cutplan_gap', 'Lbar_mm', 'warning', ...
        say('cutplan_gap_msg', {strjoin(items(:, 1), ' '), strjoin(items(:, 2), ' ')}), say(['cutplan_gap_' how]));
end

% ---------------------------------------------------------------- headline, summary, rows, drawings
out.headline = gbd.calc.shared.headline(say('cutplan_headline'), bars, '', checks);
rows = gbd.calc.row();
figures = {};
if ~ok
    t = say('cutplan_summary_none', why);
elseif ~fits
    t = say('cutplan_summary_long', mm(longest), mm(usable));
else
    F = scrapOf(G, 100 * in.Lbar_mm, usable);
    rows = resultRows(G, F, 100 * in.Lbar_mm);
    scrap = cellfun(@(lang) gbd.ui.fmt(F.all, lang, 'Significant', 3), {'tr', 'en'}, 'UniformOutput', false);
    if bars == low
        t = say('cutplan_summary_proven', count(sum([G.n]), 'blank'), count(bars, 'bar'), scrap);
    else
        t = say(['cutplan_summary_' how], count(sum([G.n]), 'blank'), count(bars, 'bar'), count(low, 'bar'), scrap);
    end
    for g = G
        pages = ceil(numel(g.cuts) / 8);        % eight strips are read at a glance
        for p = 1:pages
            part = g;
            part.cuts = g.cuts(8 * p - 7:min(8 * p, end));
            figures{end + 1} = @(ax, lang) drawBars(ax, lang, part, 100 * in.Lbar_mm, trim, kerf, [p, pages]); %#ok<AGROW>
        end
    end
end
out.summary_tr = t{1};
out.summary_en = t{2};
out.rows = rows;
out.checks = checks;
out.warnings = warnings;
out.figures = figures;
if ~isempty(G)
    out.data = @() ownData(G, kerf);
end
out.zero_load = false;                          % a cutting plan has no load
end

% ---------------------------------------------------------------- helpers

function [T, w] = blanksOf(t, most)
% The used rows of the table: D and l [0.01 mm], qty and row, their number in the table;
% with a warning (and no rows) when none is used, when one is incomplete or wrong (the
% first is named), or when they hold more than most blanks.
T = table(zeros(0, 1), zeros(0, 1), zeros(0, 1), zeros(0, 1), 'VariableNames', {'D', 'l', 'qty', 'row'});
w = gbd.calc.warn();
cols = {'D_mm', 'L_mm', 'qty'};
v = NaN(0, 3);
if istable(t) && all(ismember(cols, t.Properties.VariableNames)) && ...
        all(varfun(@isnumeric, t(:, cols), 'OutputFormat', 'uniform'))
    v = double(t{:, cols});
end
row = find(~all(isnan(v), 2));
v = v(row, :);
wrong = ~all(isfinite(v), 2) | any(v(:, 1:2) <= 0, 2) | v(:, 3) < 0 | v(:, 3) ~= round(v(:, 3));
total = sum(v(:, 3));
if any(wrong)
    k = row(find(wrong, 1));
    w = gbd.calc.warn('cutplan_table_cell', 'blanks', 'warning', say('cutplan_table_cell_msg', k), ...
        say('cutplan_table_cell_action', k));
elseif total == 0
    w = gbd.calc.warn('cutplan_table_empty', 'blanks', 'warning', say('cutplan_table_empty_msg'), ...
        say('cutplan_table_empty_action'));
elseif total > most
    w = gbd.calc.warn('cutplan_table_many', 'blanks', 'warning', say('cutplan_table_many_msg', total, most), ...
        say('cutplan_table_many_action', most));
else
    used = v(:, 3) > 0;
    T = table(up(v(used, 1)), up(v(used, 2)), v(used, 3), row(used), 'VariableNames', {'D', 'l', 'qty', 'row'});
end
end

function n = up(x)
% A length [mm] in 0.01 mm, rounded up; the last digits of a decimal number do not count.
n = ceil(100 * x - 1e-6);
end

function t = mm(x)
% A length [0.01 mm] as text in mm, in both languages.
t = {gbd.ui.fmt(x / 100, 'tr', 'Significant', 9), gbd.ui.fmt(x / 100, 'en', 'Significant', 9)};
end

function cuts = cutsOf(bars, l, usable, kerf)
% The bars cut alike, as they stand side by side in bars: from and to (their numbers), l
% (the blanks in the order of the cuts), saw (the length turned into chips) and rest (the
% length left over, once it is cut off too).
cuts = struct('from', {}, 'to', {}, 'l', {}, 'saw', {}, 'rest', {});
for k = 1:numel(bars)
    x = sort(l(bars{k}), 'descend');
    if ~isempty(cuts) && isequal(cuts(end).l, x)
        cuts(end).to = k;
        continue
    end
    free = usable - sum(x) - (numel(x) - 1) * kerf;
    rest = max(free - kerf, 0);
    cuts(end + 1) = struct('from', k, 'to', k, 'l', x, 'saw', (numel(x) - 1) * kerf + free - rest, ...
        'rest', rest); %#ok<AGROW>
end
end

function F = scrapOf(G, Lbar, usable)
% The parts of the bought volume that are no blank [%]: saw, trim, rest and all of them.
[F.saw, F.trim, F.rest, bought] = deal(0);
for g = G
    a = g.D^2;
    times = [g.cuts.to] - [g.cuts.from] + 1;
    F.saw = F.saw + a * sum(times .* [g.cuts.saw]);
    F.trim = F.trim + a * g.bars * (Lbar - usable);
    F.rest = F.rest + a * sum(times .* [g.cuts.rest]);
    bought = bought + a * g.bars * Lbar;
end
for f = {'saw', 'trim', 'rest'}
    F.(f{1}) = 100 * F.(f{1}) / bought;
end
F.all = F.saw + F.trim + F.rest;
end

function rows = resultRows(G, F, Lbar)
% The rows of the plan: the totals, the bars to buy of each diameter, the scrap, the cuts.
BOUND = 'M. Delorme, University of Bologna (2017), 2.3.2, 2.6.1';
PLAN = 'M. Delorme, University of Bologna (2017), 2.3.1, 2.6.1';
OWN = '–';                                      % a sum of the inputs or the plan
rows = gbd.calc.row();
add('bars', say('cutplan_row_bars'), 'N', sum([G.bars]), '–', say('cutplan_m_bars'), PLAN);
add('lower', say('cutplan_row_lower'), 'N_{min}', sum([G.low]), '–', say('cutplan_m_lower'), BOUND);
add('pieces', say('cutplan_row_pieces'), 'n', sum([G.n]), '–', say('cutplan_m_pieces'), OWN);
for k = 1:numel(G)
    add(sprintf('buy_%d', k), say('cutplan_row_buy', mm(G(k).D), mm(Lbar)), sprintf('N_{%d}', k), G(k).bars, '–', ...
        say('cutplan_m_buy', count(G(k).n, 'blank'), count(G(k).low, 'bar')), PLAN);
end
add('scrap', say('cutplan_row_scrap'), 'f', F.all, '%', say('cutplan_m_scrap'), OWN);
add('scrap_saw', say('cutplan_row_scrap_saw'), 'f_{k}', F.saw, '%', say('cutplan_m_scrap_saw'), OWN);
add('scrap_trim', say('cutplan_row_scrap_trim'), 'f_{u}', F.trim, '%', say('cutplan_m_scrap_trim'), OWN);
add('scrap_rest', say('cutplan_row_scrap_rest'), 'f_{r}', F.rest, '%', say('cutplan_m_scrap_rest'), OWN);
i = 0;
for k = 1:numel(G)
    for c = G(k).cuts
        i = i + 1;
        name = say('cutplan_bar_one', c.from);
        if c.to > c.from
            name = say('cutplan_bar_many', c.from, c.to);
        end
        add(sprintf('cut_%d', i), say('cutplan_row_cut', name, mm(G(k).D)), sprintf('r_{%d}', i), c.rest / 100, 'mm', ...
            say('cutplan_m_cut', lengthsOf(c.l)), PLAN);
    end
end

    function add(id, name, symbol, value, unit, method, source)
        rows(end + 1) = gbd.calc.row(id, name, symbol, value, unit, method, source);
    end
end

function t = lengthsOf(l)
% The blanks of a bar as text: 2 × 1.240 + 980.
t = cell(1, 2);
langs = {'tr', 'en'};
for j = 1:2
    parts = {};
    for x = unique(l, 'stable')
        s = gbd.ui.fmt(x / 100, langs{j}, 'Significant', 9);
        if nnz(l == x) > 1
            s = sprintf('%d × %s', nnz(l == x), s);
        end
        parts{end + 1} = s; %#ok<AGROW>
    end
    t{j} = strjoin(parts, ' + ');
end
end

function t = count(n, what)
% A number of bars or blanks with its word, in both languages: 1 bar, 3 bars.
if n == 1
    t = say(['cutplan_one_' what]);
else
    t = say(['cutplan_many_' what], n);
end
end

function t = say(key, varargin)
% A dictionary text in both languages ({tr, en}), filled (gbd.calc.shared.say).
t = gbd.calc.shared.say(key, varargin{:});
end
