function [A, rc] = profileArea(seg)
%PROFILEAREA Area of a closed path of lines and arcs, and the radius of its centroid.
%   [A, rc] = gbd.cad.profileArea(seg) for the profile (r, z) of a revolved body: A [mm²]
%   and the r of its centroid rc [mm]; the volume of the body is 2 pi rc A (Pappus).
%
%   seg is a struct array, one element per edge in the order of the path, either way round:
%     type   'line' or 'arc'
%     p      [r1 z1; r2 z2], its start and end [mm]
%     c      the centre [r z] of an arc [mm], [] for a line
%     ccw    true for an arc that runs from the r axis towards the z axis (anticlockwise
%            with r to the right and z up); an arc whose ends coincide is a full circle,
%            so an arc of no length must be left out of the path
%   Each edge starts where the one before it ends. The area holds for any path in a
%   plane, [x y] in place of [r z].
%   By Green's theorem A is the integral of r dz and A rc that of r²/2 dz along the path,
%   both in closed form on lines and arcs.
%   Error gbd:cad:profile for a path that is open or an arc whose ends are not equally far
%   from its centre (tolerance 1e-9 of the size of the path).

p = cat(3, seg.p);
tol = 1e-9 * max(1, max(abs(p(:))));
A = 0;
M = 0;
n = numel(seg);
for k = 1:n
    p = seg(k).p;
    q = seg(mod(k, n) + 1).p;
    if norm(p(2, :) - q(1, :)) > tol
        error('gbd:cad:profile', 'The profile is open after edge %d of %d.', k, n);
    end
    if strcmp(seg(k).type, 'line')
        dz = p(2, 2) - p(1, 2);
        A = A + dz * (p(1, 1) + p(2, 1)) / 2;
        M = M + dz * (p(1, 1)^2 + p(1, 1) * p(2, 1) + p(2, 1)^2) / 6;
        continue
    end
    c = seg(k).c;
    v = p - c;
    R = hypot(v(1, 1), v(1, 2));
    if abs(hypot(v(2, 1), v(2, 2)) - R) > tol
        error('gbd:cad:profile', 'The ends of the arc of edge %d are not equally far from its centre.', k);
    end
    t = atan2(v(:, 2), v(:, 1));
    turn = t(2) - t(1);
    if seg(k).ccw
        t(2) = t(1) + turn + 2 * pi * (turn <= 0);
    else
        t(2) = t(1) + turn - 2 * pi * (turn >= 0);
    end
    % r = c + R cos(t), dz = R cos(t) dt
    I1 = diff(sin(t));
    I2 = diff(t / 2 + sin(2 * t) / 4);
    I3 = diff(sin(t) - sin(t).^3 / 3);
    A = A + R * (c(1) * I1 + R * I2);
    M = M + R * (c(1)^2 * I1 + 2 * c(1) * R * I2 + R^2 * I3) / 2;
end
rc = M / A;
A = abs(A);
end
