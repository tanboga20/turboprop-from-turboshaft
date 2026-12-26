function [take, r] = bendsOf(route, D)
%BENDSOF The bends of an oil tube along its middle line.
%   [take, r] = bendsOf(route, D): route the corners [x y z] without one on a straight line, D the
%   outer diameter, both in mm. The radius is tube_bend times D, or smaller where a piece is too
%   short for both of its bends. STRAIGHT mm of a piece stay straight, since CATIA bends no tube
%   whose two bends touch (seen in a run of M1).
%     take   (n+1)x1, the length each corner takes from the pieces beside it, 0 at the ends
%     r      (n-1)x1, the radii of the corners of n pieces, 0 for a mitre

STRAIGHT = 0.4;                                          % mm
v = diff(route);
L = vecnorm(v, 2, 2);
u = v ./ L;
n = numel(L);
turn = acos(min(max(sum(u(1:n - 1, :) .* u(2:n, :), 2), -1), 1));
take = [0; gbd.cad.oil.size('tube_bend') * D * tan(turn / 2); 0];
for k = 1:n
    over = (take(k) + take(k + 1)) / max(L(k) - max(0.02 * L(k), STRAIGHT), L(k) / 2);
    if over > 1
        take([k, k + 1]) = take([k, k + 1]) / over;
    end
end
r = zeros(n - 1, 1);
on = turn > 1e-6;
r(on) = take([false; on; false]) ./ tan(turn(on) / 2);
r(r < D / 2) = 0;                                        % cut to a mitre and welded
end
