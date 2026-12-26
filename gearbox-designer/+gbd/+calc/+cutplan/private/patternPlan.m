function [low, B, x, used, y] = patternPlan(v, d, C, limit)
%PATTERNPLAN The cutting plan with the fewest bars when parts of bars may be used.
%   [low, B, x, used, y] = patternPlan(v, d, C, limit) for d(j) pieces of weight v(j) (row
%   vectors) and bars of capacity C: x(k) bars of the pattern B(k, :) together give exactly
%   the pieces d. Found by pattern generation (M. Delorme, doctoral thesis, University of
%   Bologna 2017, 2.6.1, after Gilmore and Gomory): a pattern joins the plan as long as its
%   pieces are worth more than a bar.
%   low is the sum of x rounded up, a number no plan goes below, or 0 when limit steps did
%   not suffice to show it; used the steps taken; y the worth of a piece of each weight in
%   bars, from the last round.

m = numel(v);
A = diag(min(d, floor(C ./ v)));            % a column per pattern
used = 0;
sure = false;
for k = 1:50 * m + 100
    y = ones(1, m) / A;
    [a, worth, sure, took] = bestPattern(v, d, C, y, limit / 5, 1e-9);
    used = used + took;
    if worth <= 1 + 1e-9 || used > limit
        sure = sure && worth <= 1 + 1e-9;
        break
    end
    sure = false;
    x = max(A \ d.', 0);
    u = A \ a.';
    ratio = inf(m, 1);
    ratio(u > 1e-9) = x(u > 1e-9) ./ u(u > 1e-9);
    [~, out] = min(ratio);
    A(:, out) = a.';
end
x = max(A \ d.', 0).';
B = A.';
low = 0;
if sure
    low = ceil(sum(x) / (1 + 1e-9) - 1e-6);
end
end
