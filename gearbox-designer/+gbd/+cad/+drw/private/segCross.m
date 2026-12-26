function hit = segCross(P, Q, E)
%SEGCROSS Which lines cross: hit(i, j) for the lines [x1 y1 x2 y2] i of P and j of Q.
%   Lines that only meet within E of an end do not, 0.4 mm when it is left out; neither do
%   parallel ones.
if nargin < 3
    E = 0.4;
end
[px, py, qx, qy] = deal(P(:, 3) - P(:, 1), P(:, 4) - P(:, 2), (Q(:, 3) - Q(:, 1)).', (Q(:, 4) - Q(:, 2)).');
n = px .* qy - py .* qx;
[dx, dy] = deal(Q(:, 1).' - P(:, 1), Q(:, 2).' - P(:, 2));
t = (dx .* qy - dy .* qx) ./ n;
u = (dx .* py - dy .* px) ./ n;
a = E ./ hypot(px, py);
b = E ./ hypot(qx, qy);
hit = abs(n) > 1e-9 & t > a & t < 1 - a & u > b & u < 1 - b;
end
