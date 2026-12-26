function [design, meaning] = teethFunnel(V, steps, lang, opts)
%TEETHFUNNEL The funnel of the tooth-count rules in the guide of the entry teeth.rules.
%   [design, meaning] = gbd.arch.entries.teethFunnel(V, steps, lang)
%   [design, meaning] = gbd.arch.entries.teethFunnel(V, steps, lang, 'Window', false)
%
%   The entry teeth.rules of an architecture counts the tooth-count sets that pass each
%   rule in turn. V holds the values of its rows (gbd.trace.guideValues): i_target,
%   i_tol, the count of each step and the valid sets of each planet count (n_sets,N=…).
%   steps is a struct array in the order the rules apply: its first element is the search
%   space, each other one a rule, with the fields
%     name              the row of the count after the step ('n_space', 'n_ratio', ...)
%     symbol            the count as the guide writes it ('n_hunt,1' for the row n_hunt_1)
%     tr, en            the rule's name in each language ('' for the space)
%     lever_tr, lever_en  what a user changes to let more sets through it
%   lang is 'tr' or 'en'. design holds the items of the part 'design': the funnel, each
%   count with the share of the sets before it that it leaves, then the ratio window and
%   the sum of the sets of each planet count (gbd.trace.guideCalc); meaning the reading
%   of the strongest filter, the rule that leaves the smallest share, with its lever. A
%   count after an empty step is a share of none: its share is written against one set,
%   never as a division by zero. An architecture without planet counts (no n_sets,N=…
%   rows: M0, M3) has no sum: the funnel's last count is its sets, and the item is the ratio
%   window alone. 'Window', false leaves the ratio window out of the item
%   of the sets, for a funnel whose sets the window does not filter (the stage sets of
%   gbd.arch.m2.run, whose pairs it filters): the item is then the sets that pass, by
%   planet count. gbd.arch.m0.run, gbd.arch.m1.run, gbd.arch.m2.run, gbd.arch.m3.run and
%   gbd.arch.m4.run build their guides of teeth.rules with it.

arguments
    V
    steps
    lang
    opts.Window (1, 1) logical = true
end
n = @(name) gbd.ui.fmt(V(name).x, lang);
x = arrayfun(@(s) V(s.name).x, steps);
share = x(2:end) ./ max(x(1:end - 1), 1);
pct = @(k) gbd.ui.fmt(100 * share(k), lang, 'Significant', 2);
parts = cell(1, numel(steps) - 1);
for k = 2:numel(steps)
    s = steps(k);
    parts{k - 1} = sprintf(gbd.ui.byLang(lang, '%s %s = %s (%%%s)', '%s %s = %s (%s %%)'), ...
        gbd.ui.byLang(lang, s.tr, s.en), s.symbol, n(s.name), pct(k - 1));
end
funnel = sprintf(gbd.ui.byLang(lang, ['Arama %s = %s diş sayısı bileşimiyle başlar. Kurallar sırayla uygulanır ve her biri ' ...
    'bileşimlerin bir bölümünü çıkarır. Her kuraldan sonra kalan sayı ve öncekine oranı: %s.'], ['The search starts with ' ...
    '%s = %s combinations of tooth counts. The rules are applied in turn, and each one drops some of them. The number left ' ...
    'after each rule and its share of the one before: %s.']), steps(1).symbol, n(steps(1).name), strjoin(parts, ' · '));
keys = V.keys();
sets = keys(startsWith(keys, 'n_sets,N='));
[~, order] = sort(cellfun(@(k) str2double(extractAfter(k, 'N=')), sets));
sets = sets(order);
total = {{steps(end).name, strjoin(sets, ' + '), @(v) sum(cellfun(@(c) v(c), sets))}};
if isempty(sets)                            % no planet counts: the funnel's last count is the sets
    total = {};
end
if opts.Window && isempty(sets)
    items = {{'İzin verilen oran aralığı.', 'The allowed range of ratios.', ...
        {'i_low', '(1 − i_tol)·i_target', @(v) (1 - v('i_tol')) * v('i_target')}, ...
        {'i_high', '(1 + i_tol)·i_target', @(v) (1 + v('i_tol')) * v('i_target')}}};
elseif opts.Window
    items = {[{'İzin verilen oran aralığı ve kalan bileşimler.', 'The allowed range of ratios and the combinations left.', ...
        {'i_low', '(1 − i_tol)·i_target', @(v) (1 - v('i_tol')) * v('i_target')}, ...
        {'i_high', '(1 + i_tol)·i_target', @(v) (1 + v('i_tol')) * v('i_target')}}, total]};
else
    items = {[{'Planet sayısına göre kalan bileşimler.', 'The combinations left, by number of planets.'}, total]};
end
design = [{funnel}, gbd.trace.guideCalc(V, items, lang)];
[~, worst] = min(share);
s = steps(worst + 1);
meaning = {sprintf(gbd.ui.byLang(lang, ['En çok bileşimi çıkaran kural: %s. Kendinden önceki bileşimlerin yalnız %%%s ' ...
    'kadarı kalır. Bu kuralı ne değiştirir? %s.'], ['The rule that drops the most combinations is %s. Only %s %% of those ' ...
    'before it are left. What changes this rule? %s.']), gbd.ui.byLang(lang, s.tr, s.en), pct(worst), ...
    gbd.ui.byLang(lang, s.lever_tr, s.lever_en))};
end
