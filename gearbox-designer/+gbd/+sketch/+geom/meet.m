function [x, y, sa, sb] = meet(A, B)
%MEET Where the lines and circles of pieces cross, the pieces taken without their ends.
%   [x, y, sa, sb] = gbd.sketch.geom.meet(A, B): row k of A with row k of B
%   (gbd.sketch.geom.pieces), each output Kx2, NaN where there is no first or second
%   point; sa and sb are the places of the points on A and B (gbd.sketch.geom.place).
%   Lines that differ by less than 1e-9 rad are parallel. A line and a circle, or two
%   circles, that touch within 1e-9 mm have one point in common; the same line or circle
%   twice has none.

TOUCH = 1e-9;
K = size(A, 1);
x = NaN(K, 2);
y = x;
sa = x;
sb = x;
straight = [A(:, 7) == 0, B(:, 7) == 0];

k = find(all(straight, 2));
if ~isempty(k)
    d = A(k, 3:4) - A(k, 1:2);
    e = B(k, 3:4) - B(k, 1:2);
    w = B(k, 1:2) - A(k, 1:2);
    det = cross2(d, e);
    ok = abs(det) > 1e-9 * hypot(d(:, 1), d(:, 2)) .* hypot(e(:, 1), e(:, 2));
    t = cross2(w(ok, :), e(ok, :)) ./ det(ok, 1);
    k = k(ok, 1);
    x(k, 1) = A(k, 1) + t .* d(ok, 1);
    y(k, 1) = A(k, 2) + t .* d(ok, 2);
end

k = find(straight(:, 1) & ~straight(:, 2));
[x(k, :), y(k, :)] = lineCircle(A(k, :), B(k, :), TOUCH);
k = find(~straight(:, 1) & straight(:, 2));
[x(k, :), y(k, :)] = lineCircle(B(k, :), A(k, :), TOUCH);

k = find(~any(straight, 2));
if ~isempty(k)
    r = A(k, 7);
    q = B(k, 7);
    u = B(k, 5:6) - A(k, 5:6);
    d = hypot(u(:, 1), u(:, 2));
    u = u ./ d;
    outside = abs(d - (r + q)) <= TOUCH;
    inside = abs(d - abs(r - q)) <= TOUCH & d > TOUCH & ~outside;
    two = d > TOUCH & ~outside & ~inside & d < r + q & d > abs(r - q);
    a = (d + (r - q) .* (r + q) ./ d) / 2;          % from the centre of A to the common chord
    a(outside) = r(outside);
    a(inside) = r(inside) .* sign(r(inside) - q(inside));
    h = zeros(size(d));
    h(two) = sqrt(max(0, (r(two) - a(two)) .* (r(two) + a(two))));
    any1 = outside | inside | two;
    x(k(any1, 1), 1) = A(k(any1, 1), 5) + a(any1, 1) .* u(any1, 1) - h(any1, 1) .* u(any1, 2);
    y(k(any1, 1), 1) = A(k(any1, 1), 6) + a(any1, 1) .* u(any1, 2) + h(any1, 1) .* u(any1, 1);
    x(k(two, 1), 2) = A(k(two, 1), 5) + a(two, 1) .* u(two, 1) + h(two, 1) .* u(two, 2);
    y(k(two, 1), 2) = A(k(two, 1), 6) + a(two, 1) .* u(two, 2) - h(two, 1) .* u(two, 1);
end

for j = 1:2
    k = ~isnan(x(:, j));
    sa(k, j) = gbd.sketch.geom.place(A(k, :), x(k, j), y(k, j));
    sb(k, j) = gbd.sketch.geom.place(B(k, :), x(k, j), y(k, j));
end
end

function [x, y] = lineCircle(A, C, TOUCH)
% The points a line and a circle have in common, the one along the line last.
K = size(A, 1);
x = NaN(K, 2);
y = x;
u = A(:, 3:4) - A(:, 1:2);
u = u ./ hypot(u(:, 1), u(:, 2));
w = C(:, 5:6) - A(:, 1:2);
t = sum(w .* u, 2);
foot = A(:, 1:2) + t .* u;
off = cross2(u, w);                                 % the centre is this far left of the line
r = C(:, 7);
touch = abs(abs(off) - r) <= TOUCH;
n = [-u(:, 2), u(:, 1)];
x(touch, 1) = C(touch, 5) - sign(off(touch, 1)) .* r(touch, 1) .* n(touch, 1);
y(touch, 1) = C(touch, 6) - sign(off(touch, 1)) .* r(touch, 1) .* n(touch, 2);
two = ~touch & abs(off) < r;
h = sqrt((r(two, 1) - off(two, 1)) .* (r(two, 1) + off(two, 1)));
x(two, :) = foot(two, 1) + [-h, h] .* u(two, 1);
y(two, :) = foot(two, 2) + [-h, h] .* u(two, 2);
end

function c = cross2(a, b)
c = a(:, 1) .* b(:, 2) - a(:, 2) .* b(:, 1);
end
