function [s, p, n] = pathHit(seg, x, e)
%PATHHIT Where the ray from x along the unit vector e leaves an outline.
%   s [mm] the length along the outline (pathAt), p the point and n the outward normal
%   there; NaN when the ray does not meet it. x inside a convex outline gives one point.

[~, L, turn, a0] = pathLength(seg);
from = [0, cumsum(L)];
best = -Inf;
[s, p, n] = deal(NaN, [NaN NaN], [NaN NaN]);
for k = find(L > 0)
    q = seg(k).p;
    if strcmp(seg(k).type, 'arc')
        c = seg(k).c;
        R = norm(q(1, :) - c);
        w = x - c;
        b = w * e.';
        disc = b^2 - (w * w.' - R^2);
        if disc < 0
            continue
        end
        t = -b + sqrt(disc);
        v = w + t * e;
        u = mod(atan2(v(2), v(1)) - a0(k), 2 * pi);
        if u > turn(k) + 1e-9
            if 2 * pi - u > 1e-9
                continue
            end
            u = 0;
        end
        [at, m] = deal(from(k) + u * R, v / R);
    else
        d = diff(q) / L(k);
        m = [d(2), -d(1)];
        if e * m.' < 1e-12
            continue
        end
        t = (q(1, :) - x) * m.' / (e * m.');
        u = (x + t * e - q(1, :)) * d.';
        if u < -1e-9 || u > L(k) + 1e-9
            continue
        end
        at = from(k) + min(max(u, 0), L(k));
    end
    if t > max(best, 0)
        best = t;
        [s, p, n] = deal(at, x + t * e, m);
    end
end
end
