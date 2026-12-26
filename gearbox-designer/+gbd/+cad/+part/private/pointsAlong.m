function xy = pointsAlong(seg, n)
%POINTSALONG Points evenly spaced along a path of lines and arcs.
%   xy = pointsAlong(seg, n): n rows [x y] along the closed path seg (gbd.cad.hullOutline),
%   the first at its start.

s = zeros(1, numel(seg));
turn = s;
for k = 1:numel(seg)
    v = diff(seg(k).p);
    s(k) = hypot(v(1), v(2));
    if strcmp(seg(k).type, 'arc')
        v = seg(k).p - seg(k).c;
        turn(k) = diff(atan2(v(:, 2), v(:, 1)));
        turn(k) = turn(k) + 2 * pi * (turn(k) <= 0);
        s(k) = hypot(v(1, 1), v(1, 2)) * turn(k);
    end
end
from = [0, cumsum(s)];
xy = zeros(n, 2);
for i = 1:n
    at = (i - 1) * from(end) / n;
    k = find(from(1:end - 1) <= at, 1, 'last');
    f = (at - from(k)) / s(k);
    if strcmp(seg(k).type, 'arc')
        v = seg(k).p(1, :) - seg(k).c;
        a = atan2(v(2), v(1)) + f * turn(k);
        xy(i, :) = seg(k).c + hypot(v(1), v(2)) * [cos(a), sin(a)];
    else
        xy(i, :) = (1 - f) * seg(k).p(1, :) + f * seg(k).p(2, :);
    end
end
end
