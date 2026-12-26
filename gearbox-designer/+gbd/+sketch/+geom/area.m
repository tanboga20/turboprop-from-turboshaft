function A = area(P)
%AREA The area a closed path encloses [mm²], above zero when it runs anticlockwise.
%   A = gbd.sketch.geom.area(P), P the pieces of the path (gbd.sketch.geom.pieces).
A = sum(P(:, 1) .* P(:, 4) - P(:, 3) .* P(:, 2)) / 2 ...
    + sum(P(:, 7) .^ 2 / 2 .* (P(:, 9) * (pi / 180) - sind(P(:, 9))));
end
