function g = prismGap(a, b, r, K)
%PRISMGAP The free distance [mm] of a round bar to the parts of an accessory gearbox.
%   g = prismGap(a, b, r, K): the bar has the radius r and the axis from a to b [x y z], K the
%   struct array of gbd.cad.agb.room, upright prisms poly between z0 and z1. The least over all
%   of them, Inf without one, below zero where they meet. Taken at points 2 mm apart along the
%   bar, which counts as rounded at its ends.

g = Inf;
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
