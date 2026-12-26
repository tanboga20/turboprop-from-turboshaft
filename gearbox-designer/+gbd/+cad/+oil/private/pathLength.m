function [total, L, turn, a0] = pathLength(seg)
%PATHLENGTH Length of an outline [mm], of each of its pieces, and the arcs' angles.
%   L the lengths, turn the angle each arc turns through [rad] (0 for a line) and a0 the
%   angle at which it starts.

n = numel(seg);
[L, turn, a0] = deal(zeros(1, n));
for k = 1:n
    p = seg(k).p;
    if strcmp(seg(k).type, 'arc')
        v = p - seg(k).c;
        a0(k) = atan2(v(1, 2), v(1, 1));
        turn(k) = atan2(v(2, 2), v(2, 1)) - a0(k);
        turn(k) = turn(k) + 2 * pi * (turn(k) <= 1e-12);
        L(k) = turn(k) * hypot(v(1, 1), v(1, 2));
        if numel(seg) > 1 && 2 * pi - turn(k) < 1e-9
            [turn(k), L(k)] = deal(0);         % an arc without length between two lines
        end
    else
        L(k) = hypot(p(2, 1) - p(1, 1), p(2, 2) - p(1, 2));
    end
end
total = sum(L);
end
