function Q = slice(P, s0, s1)
%SLICE The stretch of a path from the place s0 to the place s1 [mm].
%   Q = gbd.sketch.geom.slice(P, s0, s1), P the pieces of a path (gbd.sketch.geom.pieces).
%   On a closed path s1 may run past the end by up to one round. Pieces of 1e-9 mm or less
%   are left out.

SAME = 1e-9;
if size(P, 1) == 1 && P(7) > 0                      % one arc or circle: one arc again
    Q = gbd.sketch.geom.part(P, s0, s1);
    return
end
L = gbd.sketch.geom.lengths(P);
total = sum(L);
if s1 > total + SAME
    P = [P; P];
    L = [L; L];
end
from = [0; cumsum(L(1:end - 1, 1))];
a = max(s0 - from, 0);
b = min(s1 - from, L);
k = b - a > SAME;
Q = gbd.sketch.geom.part(P(k, :), a(k, 1), b(k, 1));
end
