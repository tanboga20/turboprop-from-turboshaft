function g = barGap(a, b, r, bars)
%BARGAP The free distance [mm] of a round bar to each of a set of round bars.
%   The bar has the radius r and the axis from a to b [x y z], bars a matrix with the rows
%   [x1 y1 z1 x2 y2 z2 R]. All count as rounded at their ends. Below zero they meet.
%   The closest points of two straight pieces: the points of the two lines nearest to each
%   other, held to the pieces one after the other.

n = size(bars, 1);
g = zeros(n, 1);
u = b - a;
uu = u * u.';
for k = 1:n
    p = bars(k, 1:3);
    v = bars(k, 4:6) - p;
    w = a - p;
    vv = v * v.';
    uv = u * v.';
    uw = u * w.';
    vw = v * w.';
    D = uu * vv - uv^2;
    s = 0;
    if D > 1e-12 * max(uu * vv, eps)
        s = min(max((uv * vw - vv * uw) / D, 0), 1);
    end
    t = 0;
    if vv > 0
        t = min(max((uv * s + vw) / vv, 0), 1);
    end
    if uu > 0
        s = min(max((uv * t - uw) / uu, 0), 1);
    end
    g(k) = norm(w + s * u - t * v) - r - bars(k, 7);
end
end
