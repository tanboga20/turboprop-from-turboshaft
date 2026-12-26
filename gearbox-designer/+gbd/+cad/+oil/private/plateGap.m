function g = plateGap(a, b, r, plates, need)
%PLATEGAP The least distance of a round bar to the ribs that tie the noses to their walls.
%   g = plateGap(a, b, r, plates): the bar of the radius r from a to b [mm], plates the rows
%   [angle t r_in r_wall r_tip z_wall z_tip] of private/bodies, the args of
%   gbd.cad.part.gussetAt. Inf without one, below 0 where the two run into each other.
%   Taken at points 1 mm apart along the bar. Beyond the sloping edge the distance is that to
%   the height the edge has there, never more than the true one.
%   g = plateGap(a, b, r, plates, need) for the question whether g >= need: ribs that are so far
%   away by their edges alone are left out. g is then right wherever it is below need, and need
%   or more elsewhere.

g = Inf;
if isempty(plates)
    return
end
if nargin > 4
    [c, s] = deal(cosd(plates(:, 1)), sind(plates(:, 1)));
    u = [a(1) * c + a(2) * s, b(1) * c + b(2) * s];
    v = [a(2) * c - a(1) * s, b(2) * c - b(1) * s];
    z = sort(plates(:, 6:7), 2);
    slope = hypot(1, (plates(:, 5) - plates(:, 4)) ./ (plates(:, 7) - plates(:, 6)));
    out = max(max((min(u, [], 2) - max(plates(:, 4:5), [], 2)) ./ slope, plates(:, 3) - max(u, [], 2)), 0);
    side = max(min(abs(v), [], 2) .* (v(:, 1) .* v(:, 2) > 0) - plates(:, 2) / 2, 0);
    up = max(max(z(:, 1) - max(a(3), b(3)), min(a(3), b(3)) - z(:, 2)), 0);
    plates = plates(~(sqrt(side.^2 + out.^2 + up.^2) - r > need + 1e-6), :);
    if isempty(plates)
        return
    end
end
n = max(2, ceil(norm(b - a)) + 1);
X = a + linspace(0, 1, n).' * (b - a);
for q = plates.'
    u = X(:, 1) * cosd(q(1)) + X(:, 2) * sind(q(1));
    side = max(abs(X(:, 2) * cosd(q(1)) - X(:, 1) * sind(q(1))) - q(2) / 2, 0);
    z = min(max(X(:, 3), min(q(6:7))), max(q(6:7)));
    edge = q(4) + (z - q(6)) / (q(7) - q(6)) * (q(5) - q(4));
    slope = hypot(1, (q(5) - q(4)) / (q(7) - q(6)));
    out = max(max((u - edge) / slope, q(3) - u), 0);
    g = min(g, min(sqrt(side.^2 + out.^2 + (X(:, 3) - z).^2)) - r);
end
end
