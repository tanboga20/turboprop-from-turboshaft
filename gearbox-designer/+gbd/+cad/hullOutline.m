function [seg, A, P] = hullOutline(circles)
%HULLOUTLINE The convex outline around a set of circles, in lines and arcs.
%   [seg, A, P] = gbd.cad.hullOutline(circles), circles Kx3 with the rows [x y D] (centre and
%   diameter, mm), gives the belt that runs once around them:
%     seg   the closed path as gbd.cad.profileArea takes it, [x y] in place of [r z],
%           anticlockwise; the outline of one circle is one arc whose ends coincide
%     A     the area inside [mm²], P the length of the path [mm], both in closed form
%   A larger diameter of every circle by 2w moves the whole outline outwards by w.
%
%   A line of the outline touches two circles with every circle on its inner side. Its
%   outward normal n at the angle phi has c_i n + R_i = c_j n + R_j, so phi = psi ±
%   acos((R_i - R_j)/d) for the centre line of length d at the angle psi. The lines, taken in
%   the order of phi, are joined by the arcs of the circles they share; circles that touch
%   the same line from inside leave no arc. A circle inside another one is left out.
%   Error gbd:cad:hull for an empty list, a number that is not finite or a diameter not
%   above zero.

if isempty(circles) || size(circles, 2) ~= 3 || ~all(isfinite(circles(:))) || any(circles(:, 3) <= 0)
    error('gbd:cad:hull', 'An outline needs circles [x y D] with diameters above zero.');
end
circles = sortrows(circles, -3);
c = circles(:, 1:2);
R = circles(:, 3) / 2;
span = max(abs([c(:); R]));
keep = true(size(R));
for i = 2:numel(R)
    d = hypot(c(i, 1) - c(1:i - 1, 1), c(i, 2) - c(1:i - 1, 2));
    keep(i) = ~any(d <= R(1:i - 1) - R(i) + 1e-9 * span);
end
c = c(keep, :);
R = R(keep);
if isscalar(R)
    seg = struct('type', 'arc', 'p', [1; 1] * (c + [R 0]), 'c', c, 'ccw', true);
    A = pi * R^2;
    P = 2 * pi * R;
    return
end

T = zeros(0, 3);                           % normal angle, first and last circle of a line
for i = 1:numel(R) - 1
    for j = i + 1:numel(R)
        v = c(j, :) - c(i, :);
        turn = acos((R(i) - R(j)) / hypot(v(1), v(2)));
        for phi = atan2(v(2), v(1)) + [turn, -turn]
            n = [cos(phi); sin(phi)];
            if all(c * n + R <= c(i, :) * n + R(i) + 1e-11 * span)
                ij = [i j];
                if v * [-n(2); n(1)] < 0
                    ij = [j i];
                end
                T(end + 1, :) = [mod(phi, 2 * pi), ij]; %#ok<AGROW>
            end
        end
    end
end
SAME = 1e-7;                               % rad, lines of one direction
T(T(:, 1) > 2 * pi - SAME, 1) = 0;
T = sortrows(T, 1);
first = [true; diff(T(:, 1)) > SAME];
group = cumsum(first);
L = T(first, :);
for k = 1:size(L, 1)                       % several circles on one line: from end to end
    on = unique(T(group == k, 2:3));
    along = c(on, :) * [-sin(L(k, 1)); cos(L(k, 1))];
    [~, a] = min(along);
    [~, b] = max(along);
    L(k, 2:3) = on([a b]);
end

m = size(L, 1);
seg = struct('type', {}, 'p', {}, 'c', {}, 'ccw', {});
P = 0;
for k = 1:m
    n = [cos(L(k, 1)), sin(L(k, 1))];
    q = L(mod(k, m) + 1, 1);
    [i, j] = deal(L(k, 2), L(k, 3));
    line = [c(i, :) + R(i) * n; c(j, :) + R(j) * n];
    seg(end + 1) = struct('type', 'line', 'p', line, 'c', [], 'ccw', false); %#ok<AGROW>
    seg(end + 1) = struct('type', 'arc', 'p', [line(2, :); c(j, :) + R(j) * [cos(q), sin(q)]], ...
        'c', c(j, :), 'ccw', true); %#ok<AGROW>
    P = P + hypot(line(2, 1) - line(1, 1), line(2, 2) - line(1, 2)) + R(j) * mod(q - L(k, 1), 2 * pi);
end
A = gbd.cad.profileArea(seg);
end
