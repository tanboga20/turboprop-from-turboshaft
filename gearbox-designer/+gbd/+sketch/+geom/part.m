function Q = part(P, a, b)
%PART The stretch from a to b of each piece, its places as lengths from its start [mm].
%   Q = gbd.sketch.geom.part(P, a, b), a and b one number per row of P or one for all; a
%   below 0 or b beyond the end makes the piece longer: a straight one along its line, an
%   arc along its circle. An end within 1e-9 mm of an end of the piece is that end, to the
%   last bit.

SAME = 1e-9;
L = gbd.sketch.geom.lengths(P);
a = a + zeros(size(L));
b = b + zeros(size(L));
a(abs(a) <= SAME) = 0;
b(abs(b - L) <= SAME) = L(abs(b - L) <= SAME);
Q = P;
moved = {a ~= 0, b ~= L};
at = {a, b};
for side = 1:2
    j = moved{side} & P(:, 7) == 0;
    u = (P(j, 3:4) - P(j, 1:2)) ./ L(j, 1);
    Q(j, 2 * side + [-1 0]) = P(j, 1:2) + u .* at{side}(j, 1);
end
turned = @(j, s) tidy(P(j, 8) + sign(P(j, 9)) .* s(j, 1) ./ P(j, 7) * (180 / pi));
j = moved{1} & P(:, 7) > 0;
angle = turned(j, a);
Q(j, 1:2) = P(j, 5:6) + P(j, 7) .* [cosd(angle), sind(angle)];
Q(j, 8) = angle;
k = (moved{1} | moved{2}) & P(:, 7) > 0;
last = P(:, 8) + P(:, 9);
j = moved{2} & P(:, 7) > 0;
last(j) = turned(j, b);
Q(j, 3:4) = P(j, 5:6) + P(j, 7) .* [cosd(last(j, 1)), sind(last(j, 1))];
Q(k, 9) = last(k, 1) - Q(k, 8);
end

function a = tidy(a)
% An angle that differs from one of six decimals by rounding only is that one.
r = round(a * 1e6) / 1e6;
near = abs(a - r) < 1e-12 * max(1, abs(r) / 100);
a(near) = r(near);
end
