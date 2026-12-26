function xy = pathWalk(seg, s1, s2, sense)
%PATHWALK The corners of a line that follows an outline outside of it, from s1 to s2.
%   xy rows [x y]: the point at s1, the corners and the point at s2 (pathAt). sense 1 goes
%   anticlockwise, -1 clockwise. A line of the outline needs no corner. An arc is followed
%   by tangents that meet every 40 degrees or less, so the line never cuts through it.

STEP = 40;                                 % deg
[total, L, turn, a0] = pathLength(seg);
if sense < 0
    xy = flipud(pathWalk(seg, s2, s1, 1));
    return
end
s1 = mod(s1, total);
s2 = s1 + mod(s2 - s1, total);
from = [0, cumsum(L)];
xy = pathAt(seg, s1);
for lap = 0:1
    for k = find(turn > 0)
        a = max(s1, from(k) + lap * total);
        b = min(s2, from(k + 1) + lap * total);
        if b - a < 1e-6
            continue
        end
        R = L(k) / turn(k);
        phi = a0(k) + ([a, b] - from(k) - lap * total) / R;
        n = ceil(diff(phi) / deg2rad(STEP) - 1e-9);
        half = diff(phi) / n / 2;
        for i = 1:n
            t = phi(1) + (2 * i - 1) * half;
            xy(end + 1, :) = seg(k).c + R / cos(half) * [cos(t), sin(t)]; %#ok<AGROW>
        end
    end
end
xy(end + 1, :) = pathAt(seg, s2);
keep = [true; vecnorm(diff(xy), 2, 2) > 1e-6];
xy = xy(keep, :);
end
