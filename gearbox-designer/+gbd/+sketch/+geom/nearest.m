function [d, s, q] = nearest(P, p)
%NEAREST The point of each piece of a path that is nearest to a point.
%   [d, s, q] = gbd.sketch.geom.nearest(P, p), p [x y]: one row per piece
%   (gbd.sketch.geom.pieces) with the distance d, the place s of the point on the piece and
%   the point q [x y]. The centre of an arc is as near to every point of it: its start then.

L = gbd.sketch.geom.lengths(P);
s = zeros(size(L));
q = zeros(numel(L), 2);
k = P(:, 7) == 0;
u = (P(k, 3:4) - P(k, 1:2)) ./ L(k, 1);
s(k) = min(max(sum((p - P(k, 1:2)) .* u, 2), 0), L(k, 1));
q(k, :) = P(k, 1:2) + s(k, 1) .* u;
k = ~k;
if any(k)
    r = P(k, 7);
    n = nnz(k);
    t = gbd.sketch.geom.place(P(k, :), repmat(p(1), n, 1), repmat(p(2), n, 1));
    atCentre = hypot(p(1) - P(k, 5), p(2) - P(k, 6)) <= 1e-12 * r;
    Lk = L(k, 1);
    beyond = t > Lk;                                % in the gap: the nearer end
    first = beyond & t > (Lk + 2 * pi * r) / 2 | atCentre;
    t(beyond) = Lk(beyond);
    t(first) = 0;
    s(k) = t;
    E = gbd.sketch.geom.part(P(k, :), t, Lk + (t >= Lk) .* r);      % its start is the point
    q(k, :) = E(:, 1:2);
end
last = s == L;
q(last, :) = P(last, 3:4);
first = s == 0;
q(first, :) = P(first, 1:2);
d = hypot(p(1) - q(:, 1), p(2) - q(:, 2));
end
