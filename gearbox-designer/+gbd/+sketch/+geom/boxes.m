function B = boxes(P)
%BOXES The box [xmin ymin xmax ymax] around each piece of a path (gbd.sketch.geom.pieces).
B = [min(P(:, [1 2]), P(:, [3 4])), max(P(:, [1 2]), P(:, [3 4]))];
k = find(P(:, 7) > 0);
if isempty(k)
    return
end
from = min(P(k, 8), P(k, 8) + P(k, 9));
to = from + abs(P(k, 9));
for q = 0:3                                         % the points right, above, left and below
    in = ceil((from - 90 * q) / 360 - 1e-12) <= floor((to - 90 * q) / 360 + 1e-12);
    j = k(in);
    x = P(j, 5) + P(j, 7) * cosd(90 * q);
    y = P(j, 6) + P(j, 7) * sind(90 * q);
    B(j, :) = [min(B(j, 1:2), [x y]), max(B(j, 3:4), [x y])];
end
end
