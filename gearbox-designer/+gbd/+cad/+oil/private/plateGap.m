function g = plateGap(a, b, r, plates)
%PLATEGAP The least distance of a round bar to the ribs that tie the noses to their walls.
%   g = plateGap(a, b, r, plates): the bar of the radius r from a to b [mm], plates the rows
%   [angle t r_in r_wall r_tip z_wall z_tip] of private/bodies, the args of
%   gbd.cad.part.gussetAt. Inf without one, below 0 where the two run into each other.
%   Taken at points 1 mm apart along the bar. Beyond the sloping edge the distance is that to
%   the height the edge has there, never more than the true one.

g = Inf;
if isempty(plates)
    return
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
