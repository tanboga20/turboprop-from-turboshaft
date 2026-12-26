function [at, way] = alongPath(P, r, step, far)
%ALONGPATH Points along a line with rounded corners, and the direction of the line at each.
%   [at, way] = alongPath(P, r, step)
%   [at, way] = alongPath(P, r, step, true)
%   P the corners in rows [mm], r the radius at each corner
%   between the ends [mm], 0 for a sharp one, step the largest turn between two points of a
%   bend [degree]. With true the points of each bend that lie farthest along X, Y and Z are there
%   too: between them and its ends a bent bar reaches no farther, when r is larger than its radius.

[at, way] = deal(P(1, :), P(2, :) - P(1, :));
for k = 2:size(P, 1) - 1
    u = (P(k, :) - P(k - 1, :)) / norm(P(k, :) - P(k - 1, :));
    v = (P(k + 1, :) - P(k, :)) / norm(P(k + 1, :) - P(k, :));
    turn = acos(min(max(u * v.', -1), 1));
    n = (v - (v * u.') * u);
    if norm(n) < 1e-9 || r(k - 1) <= 0
        at = [at; P(k, :); P(k, :)]; %#ok<AGROW>
        way = [way; u; v]; %#ok<AGROW>
        continue
    end
    n = n / norm(n);                       % towards the inside of the bend
    a = linspace(0, turn, max(2, ceil(rad2deg(turn) / step) + 1)).';
    if nargin > 3 && far
        q = atan2(n, u) + pi / 2 * [-1; 1; 3];         % where the bend runs square to an axis
        a = sort([a; q(q > 0 & q < turn)]);
    end
    from = P(k, :) - r(k - 1) * tan(turn / 2) * u;
    at = [at; from + r(k - 1) * (sin(a) .* u + (1 - cos(a)) .* n)]; %#ok<AGROW>
    way = [way; cos(a) .* u + sin(a) .* n]; %#ok<AGROW>
end
at(end + 1, :) = P(end, :);
way(end + 1, :) = P(end, :) - P(end - 1, :);
end
