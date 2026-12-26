function X = explain(L, pct)
%EXPLAIN Why the gearbox is opened long before the life of one of its bearings is over.
%   X = gbd.maint.explain(L, pct)
%
%   L the life of the bearings (gbd.maint.life), pct the reliability chosen [%]. Fields:
%     n               the bearings that count
%     period_h        the time to which pct per cent of the boxes run without a fatigued
%                     bearing [h]; gbd.maint.interval rounds it down
%     weakest         the item of L with the shortest life
%     one_pct         the chance of one bearing like it to reach the period alone [%]
%     one_h           the time one bearing like it reaches with pct per cent [h]
%     top             the item with the largest part in the failures, and top_pct, that part
%                     over all of its bearings [%]
%     need            table: target_h, a period, and L10_h, the life each of the n bearings
%                     would need for it at pct, all alike rollers. The periods are those of
%                     the published practice of the 501-D13 (data/maintenance/published.csv)
%     text_tr, text_en   the explanation, cellstr, a paragraph each
%   Relation: the chances of the bearings multiply, R = Π R_i. n alike bearings of the life
%   L reach the time t with R when L = t (n ln(1/0.9)/ln(1/R))^(8/9).
%   Without a known life n is 0, the numbers are NaN and the texts say why.

say = @gbd.calc.shared.say;
X = struct('n', L.n, 'period_h', gbd.maint.life('period', L, pct / 100), 'weakest', [], 'one_pct', NaN, ...
    'one_h', NaN, 'top', [], 'top_pct', NaN, 'need', table(), 'text_tr', {{}}, 'text_en', {{}});
P = gbd.maint.data('published');
P = P(P.id == "overhaul_501", :);
target = [P.value; 7000];                   % the shortest period of that practice and its mean
X.need = table(target, target * (max(L.n, NaN^(L.n == 0)) * log(1 / 0.9) / log(100 / pct))^(8 / 9), ...
    'VariableNames', {'target_h', 'L10_h'});
if L.n == 0 || ~isfinite(X.period_h)
    t = say('maintdoc_why_unknown');
    [X.text_tr, X.text_en] = deal(t(1), t(2));
    return
end
items = L.items(isfinite([L.items.L10_h]) & [L.items.count] > 0);
[~, k] = min([items.L10_h]);
X.weakest = items(k);
one = gbd.maint.life('set', X.weakest.L10_h, X.weakest.kind);
X.one_pct = 100 * gbd.maint.life('reliability', one, X.period_h);
X.one_h = gbd.maint.life('period', one, pct / 100);
[~, k] = max([items.share]);
[X.top, X.top_pct] = deal(items(k), 100 * items(k).share);

tens = @(x) 10 * floor(x / 10);
p = [
    say('maintdoc_why_one', X.n, {X.weakest.label_tr, X.weakest.label_en}, floor(X.weakest.L10_h))
    say('maintdoc_why_chain', X.n)
    say('maintdoc_why_multiply', tens(X.period_h), percent(X.one_pct), X.n, pct)
    say('maintdoc_why_alone', pct, tens(X.one_h), tens(X.period_h))
    say('maintdoc_why_top', {X.top.label_tr, X.top.label_en}, X.top.count, round(X.top_pct))
    say('maintdoc_why_need', target(1), pct, 1000 * round(X.need.L10_h(1) / 1000), target(2), ...
        1000 * round(X.need.L10_h(2) / 1000))
    say('maintdoc_why_careful')];
X.text_tr = p(:, 1);
X.text_en = p(:, 2);
end

function t = percent(x)
% A chance below 100 % is never written as 100.
t = floor(10 * x) / 10;
end
