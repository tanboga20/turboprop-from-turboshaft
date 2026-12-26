function on = seatFaces(m, s)
%SEATFACES The faces of the mesh on the bore of a seat.
%   on = gbd.calc.housingfea.seatFaces(m, s): m the mesh of gbd.calc.housingfea.solidMesh, s a
%   seat with x, y, D, B and z0 [mm]. on is true for the faces m.F that look towards the axis of
%   the seat, stand along it and lie within its width.
%
%   A polygon stands for the circle of the bore. Its corners lie up to 2.4 % outside the
%   circle. Where another line of the housing crosses the bore, as the plane of symmetry or a
%   rib does, there are corners on the sides of the polygon as well, and these lie inside the
%   circle by up to as much. A side that gave way to the corner of another line, as a rib has,
%   lies m.moved farther. So the bound is the sum of both, the same on both sides.

x = @(k) m.X(:, m.F(k, :)) - [s.x; s.y; s.z0];
[a, b, c] = deal(x(1), x(2), x(3));
n = cross(b - a, c - a);
r = [hypot(a(1, :), a(2, :)); hypot(b(1, :), b(2, :)); hypot(c(1, :), c(2, :))] - s.D / 2;
z = [a(3, :); b(3, :); c(3, :)];
on = all(abs(r) < 0.024 * s.D / 2 + m.moved) & abs(n(3, :)) < 1e-6 * vecnorm(n) ...
    & sum(n(1:2, :) .* (a(1:2, :) + b(1:2, :) + c(1:2, :))) < 0 ...
    & min(z) > -m.merged - 1e-3 & max(z) < s.B + m.merged + 1e-3;
end
