function n = lowerBound(w, C)
%LOWERBOUND Bars that any cutting plan needs at least.
%   n = gbd.calc.cutplan.lowerBound(w, C) for the pieces of weight w (a vector) and bars of
%   capacity C, all whole numbers in one unit and every w at most C. It is computed from
%   the pieces alone, without a plan, and is the largest of
%     - the sum of w over C, rounded up;
%     - the bound L2 of Martello and Toth: M. Delorme, doctoral thesis, University of
%       Bologna 2017, 2.3.2, eq. 2.12. For a limit a up to C/2, each piece above C/2 needs
%       a bar of its own; a bar with a piece above C - a takes no piece of a or more, and
%       the pieces from a to C/2 fill the room left in the other bars, then new ones. Only
%       the weights themselves need to be tried as a: between two of them a larger a only
%       takes room away;
%     - the count: a bar holds at most floor(C/v) pieces of weight v or more, for each v;
%     - the worth, for up to 40 different weights (the relaxation of the same thesis, 2.6.1).
%       Give each piece any worth of 0 or more and let W be the largest worth one bar can
%       hold. N bars then hold at most N W, and a plan holds every piece, so N is at least
%       the worth of all pieces over W. This is true whatever the worths are; good ones only
%       make the bound larger. They come from patternPlan, are cut to whole numbers, and W
%       is searched to the end (bestPattern) in whole numbers below 2^53, so no rounding
%       can lift the bound above the true minimum. A search that stops early gives no bound.
%   No pieces need no bar. Error gbd:calc:cutplan for a piece that is not in (0, C].

w = double(w(:));
if isempty(w)
    n = 0;
    return
end
if any(w <= 0) || any(w > C)
    error('gbd:calc:cutplan', 'Every piece must be above 0 and at most the capacity of a bar.');
end
n = ceil(sum(w) / C);
small = 2 * w <= C;
for a = [0; unique(w(small))].'
    alone = w > C - a;
    half = ~small & ~alone;
    room = nnz(half) * C - sum(w(half));
    more = ceil((sum(w(small & w >= a)) - room) / C);
    n = max(n, nnz(alone) + nnz(half) + max(0, more));
end
[v, ~, type] = unique(w);
for x = v.'
    n = max(n, ceil(nnz(w >= x) / floor(C / x)));
end
if numel(v) <= 40
    d = accumarray(type, 1).';
    [~, ~, ~, ~, y] = patternPlan(v.', d, C, 100000);
    y = floor(1e9 * max(y, 0));
    [~, most, sure] = bestPattern(v.', d, C, y, 100000, 0.5);
    if sure && most > 0 && sum(d .* y) < 2^53
        n = max(n, ceil(sum(d .* y) / most));
    end
end
end
