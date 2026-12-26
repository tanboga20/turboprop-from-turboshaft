function [p, n] = pathAt(seg, s)
%PATHAT The point [x y] at the length s along an outline and the outward normal there.
%   s counts from the start of the outline, anticlockwise, and may run past its end.

[total, L, turn, a0] = pathLength(seg);
s = mod(s, total);
from = [0, cumsum(L)];
k = min(find(from <= s + 1e-9, 1, 'last'), numel(seg));
while L(k) == 0
    k = mod(k, numel(seg)) + 1;
end
f = min(max((s - from(k)) / L(k), 0), 1);
if strcmp(seg(k).type, 'arc')
    a = a0(k) + f * turn(k);
    n = [cos(a), sin(a)];
    p = seg(k).c + norm(seg(k).p(1, :) - seg(k).c) * n;
else
    d = diff(seg(k).p) / L(k);
    n = [d(2), -d(1)];
    p = (1 - f) * seg(k).p(1, :) + f * seg(k).p(2, :);
end
end
