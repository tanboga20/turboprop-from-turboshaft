function d = tipAt(p, k, goal)
%TIPAT The tip diameter of gear k of the pair p at which a quantity reaches its limit.
%   d = tipAt(p, k, 'thick') for the geometry inputs p (gbd.calc.gearpair.geometry): the
%   tip diameter of gear k whose normal tooth thickness at the tip is 0.4 mn, the least
%   tip of case-carburized teeth (the largest tip of an external gear, the smallest of the
%   ring, whose tooth thins towards its tip). d = tipAt(p, 2, 'trochoid') for an internal
%   pair: the ring's tip diameter at which the trochoid clearance (private trochoid) is
%   zero, from the given tip towards the root circle (at most da1 + 2 aw, where the tip
%   circles stop crossing). NaN when no tip between the base
%   circle (the ring: the given tip) and the given tip (the ring: its root circle) does it.

d = NaN;
G = gbd.calc.gearpair.geometry(p);
da = G.(sprintf('da%d', k));
if strcmp(goal, 'trochoid')
    f = @(x) trochoid(withTip(p, k, x));
    % beyond da1 + 2 aw the pinion's tip circle no longer reaches the ring's tip circle
    % (no interference there; the relation's arc cosines leave [-1, 1])
    span = [da, min(G.df2, (1 - 1e-12) * (G.da1 + 2 * G.aw))];
else
    f = @(x) withTip(p, k, x).(sprintf('s_an%d', k)) - 0.4 * p.mn;
    span = [G.(sprintf('db%d', k)), da];
    if p.internal && k == 2
        span = [da, G.df2];
    end
end
ends = [f(span(1)), f(span(2))];
if all(isfinite(ends)) && prod(sign(ends)) < 0
    d = fzero(f, span);
end
end

function G = withTip(p, k, d)
% The geometry of p with the tip diameter of gear k given as d.
p.(sprintf('da%d', k)) = d;
G = gbd.calc.gearpair.geometry(p);
end
