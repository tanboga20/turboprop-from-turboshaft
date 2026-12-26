function L = lengths(P)
%LENGTHS The lengths [mm] of the pieces of a path (gbd.sketch.geom.pieces), one per row.
L = hypot(P(:, 3) - P(:, 1), P(:, 4) - P(:, 2));
k = P(:, 7) > 0;
L(k) = P(k, 7) .* abs(P(k, 9)) * (pi / 180);
end
