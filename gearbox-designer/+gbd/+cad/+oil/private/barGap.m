function g = barGap(a, b, r, bars)
%BARGAP The free distance [mm] of a round bar to each of a set of round bars.
%   The bar has the radius r and the axis from a to b [x y z], bars a matrix with the rows
%   [x1 y1 z1 x2 y2 z2 R]. All count as rounded at their ends. Below zero they meet.
%   The closest points of two straight pieces: the points of the two lines nearest to each
%   other, held to the pieces one after the other.

u = b - a;
uu = u * u.';
p = bars(:, 1:3);
v = bars(:, 4:6) - p;
w = a - p;
vv = sum(v.^2, 2);
uv = v * u.';
uw = w * u.';
vw = sum(v .* w, 2);
D = uu * vv - uv.^2;
s = zeros(size(bars, 1), 1);
k = D > 1e-12 * max(uu * vv, eps);
s(k) = min(max((uv(k) .* vw(k) - vv(k) .* uw(k)) ./ D(k), 0), 1);
t = zeros(size(s));
k = vv > 0;
t(k) = min(max((uv(k) .* s(k) + vw(k)) ./ vv(k), 0), 1);
if uu > 0
    s = min(max((uv .* t - uw) / uu, 0), 1);
end
g = vecnorm(w + s * u - t .* v, 2, 2) - r - bars(:, 7);
end
