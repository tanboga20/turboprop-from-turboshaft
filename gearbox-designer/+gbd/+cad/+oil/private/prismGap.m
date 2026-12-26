function g = prismGap(a, b, r, K, need)
%PRISMGAP The free distance [mm] of a round bar to the parts of an accessory gearbox.
%   g = prismGap(a, b, r, K): the bar has the radius r and the axis from a to b [x y z], K the
%   struct array of gbd.cad.agb.room, upright prisms poly between z0 and z1. The least over all
%   of them, Inf without one, below zero where they meet. Taken at points 2 mm apart along the
%   bar, which counts as rounded at its ends.
%   g = prismGap(a, b, r, K, need) for the question whether g >= need: prisms that are so far
%   away by the box round them are left out. g is then right wherever it is below need, and
%   need or more elsewhere.

g = Inf;
if nargin > 4 && ~isempty(K)
    [lo, hi] = deal(min(a, b), max(a, b));
    far = false(1, numel(K));
    for i = 1:numel(K)
        off = max(max([min(K(i).poly, [], 1), K(i).z0] - hi, lo - [max(K(i).poly, [], 1), K(i).z1]), 0);
        far(i) = norm(off) - r > need + 1e-6;
    end
    K = K(~far);
end
if isempty(K)
    return
end
n = max(2, ceil(norm(b - a) / 2) + 1);
X = a + linspace(0, 1, n).' * (b - a);
for k = reshape(K, 1, [])
    dz = max(max(k.z0 - X(:, 3), X(:, 3) - k.z1), 0);
    near = dz < g + r;
    if ~any(near)
        continue
    end
    [x, dz] = deal(X(near, 1:2), dz(near));
    p = k.poly;
    v = p([2:end 1], :) - p;
    L2 = max(sum(v.^2, 2).', 1e-12);
    [dx, dy] = deal(x(:, 1) - p(:, 1).', x(:, 2) - p(:, 2).');
    t = min(max((dx .* v(:, 1).' + dy .* v(:, 2).') ./ L2, 0), 1);
    d = sqrt(min((dx - t .* v(:, 1).').^2 + (dy - t .* v(:, 2).').^2, [], 2));
    d(inpolygon(x(:, 1), x(:, 2), p(:, 1), p(:, 2))) = 0;
    g = min(g, min(hypot(d, dz)) - r);
end
end
