function s = place(P, x, y)
%PLACE Where points of the lines and circles of pieces lie, as lengths from their starts.
%   s = gbd.sketch.geom.place(P, x, y), one point per row of P: along a straight piece a
%   length below 0 or beyond its own for a point outside it; along an arc, in its own
%   direction, from 0 to a full turn (a point a rounding error before the start is at 0).

s = zeros(size(x));
k = P(:, 7) == 0;
if any(k)
    d = P(k, 3:4) - P(k, 1:2);
    s(k) = ((x(k, 1) - P(k, 1)) .* d(:, 1) + (y(k, 1) - P(k, 2)) .* d(:, 2)) ./ hypot(d(:, 1), d(:, 2));
end
k = ~k;
if any(k)
    r = P(k, 7);
    turn = mod(sign(P(k, 9)) .* (atan2d(y(k, 1) - P(k, 6), x(k, 1) - P(k, 5)) - P(k, 8)), 360);
    t = turn * (pi / 180) .* r;
    t((360 - turn) * (pi / 180) .* r <= 1e-9) = 0;
    s(k) = t;
end
end
