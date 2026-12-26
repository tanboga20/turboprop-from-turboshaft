function g = bodyGap(a, b, r, S, need)
%BODYGAP The free distance [mm] of a round bar to each of a set of upright cylinders.
%   g = bodyGap(a, b, r, S): the bar has the radius r and the axis from a to b [x y z], S a
%   matrix with the rows [x y z0 z1 R], cylinders about axes along z. Below zero they meet.
%
%   Closed form for a bar along z and for one across it. The distance of a point to a
%   cylinder is hypot(max(0, rho - R), gap in z), and on such a bar one of the two parts is
%   the same everywhere. A bar at a slant is cut at the least of the same distance, which has
%   one minimum along it. The bar counts as rounded at its ends.
%   g = bodyGap(a, b, r, S, need): of bodies that are clear by need or more, a simple lower bound
%   of the distance is enough.

if isempty(S)
    g = Inf(0, 1);
    return
end
c = S(:, 1:2);
z = sort([a(3), b(3)]);
dz = max(max(S(:, 3) - z(2), z(1) - S(:, 4)), 0);
g = hypot(max(pointToLine(c, a(1:2), b(1:2)) - S(:, 5), 0), dz) - r;     % never more than the distance
if norm(a(1:2) - b(1:2)) < 1e-9 || abs(a(3) - b(3)) < 1e-9
    return
end
close_ = true(size(g));
if nargin > 4
    close_ = g < need;
    if ~any(close_)
        return
    end
    S = S(close_, :);
    c = c(close_, :);
end
at = @(t) hypot(max(hypot(a(1) + t * (b(1) - a(1)) - c(:, 1), a(2) + t * (b(2) - a(2)) - c(:, 2)) - S(:, 5), 0), ...
    max(max(S(:, 3) - a(3) - t * (b(3) - a(3)), a(3) + t * (b(3) - a(3)) - S(:, 4)), 0));
[lo, hi] = deal(zeros(size(c, 1), 1), ones(size(c, 1), 1));
for k = 1:60
    t1 = lo + (hi - lo) / 3;
    t2 = hi - (hi - lo) / 3;
    left = at(t1) <= at(t2);
    hi(left) = t2(left);
    lo(~left) = t1(~left);
end
g(close_) = at((lo + hi) / 2) - r;
end

function d = pointToLine(c, p, q)
% Distance of each row of c to the straight piece from p to q.
v = q - p;
t = zeros(size(c, 1), 1);
if any(v)
    t = min(max((c - p) * v.' / (v * v.'), 0), 1);
end
d = hypot(p(1) + t * v(1) - c(:, 1), p(2) + t * v(2) - c(:, 2));
end
