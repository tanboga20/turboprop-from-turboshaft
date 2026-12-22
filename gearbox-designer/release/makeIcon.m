function file = makeIcon(file)
%MAKEICON The icon of the app: a planetary stage with the teeth of the app's 3-D view.
%   file = makeIcon() writes release/icon.png, 512 x 512 pixels with a transparent
%   background; makeIcon(file) writes to file. The gears have the profile of the 3-D view,
%   r + m tanh(3 sin(z theta)), in its colours, with few teeth so that they can be told
%   apart in a small icon: sun 12, three planets of 15, ring 42 (42 = 12 + 2 * 15, and
%   12 + 42 is a multiple of 3, so the three planets mesh at equal spacing). Run it again
%   only when the drawing changes; make_release reads the file.

if nargin < 1
    file = fullfile(fileparts(mfilename('fullpath')), 'icon.png');
end
n = 512;                                    % pixels of the icon
q = 4;                                      % points per pixel in each direction
zs = 12;  zp = 15;  zr = 42;
rim = 1.13 * zr / 2 + 1;                    % outer radius of the ring, module 1
s = ((1:n * q) - 0.5) / (n * q) * 2 - 1;
[y, z] = meshgrid(s * rim * 1.02, -s * rim * 1.02);
ink = zeros(n * q, n * q, 3);
cover = false(n * q);
[ink, cover] = paint(ink, cover, hypot(y, z) <= rim, [0.114 0.153 0.200]);
phi = pi / 2;                               % the first planet stands at the top
ringPhase = mod(-zs * phi - zp * pi, 2 * pi);           % sin of the ring at phi: that of the planet
inside = hypot(y, z) < zr / 2 + tanh(3 * sin(zr * (atan2(z, y) - phi) + ringPhase));
[ink, cover] = paint(ink, cover, inside, [1 1 1]);
for k = 0:2
    a = phi + 2 * pi * k / 3;
    c = (zs + zp) / 2 * [cos(a), sin(a)];
    % a tooth of the sun faces a space of the planet: opposite phases at the pitch point
    turn = a + pi + zs * a / zp;
    [ink, cover] = paint(ink, cover, gear(y, z, c, zp, turn), [0.40 0.62 0.88]);
    [ink, cover] = paint(ink, cover, hypot(y - c(1), z - c(2)) < 0.30 * zp / 2, [0.114 0.153 0.200]);
end
[ink, cover] = paint(ink, cover, gear(y, z, [0 0], zs, 0), [0.90 0.70 0.30]);
[ink, cover] = paint(ink, cover, hypot(y, z) < 0.34 * zs / 2, [0.114 0.153 0.200]);
alpha = average(double(cover), q);
rgb = zeros(n, n, 3);
for k = 1:3
    rgb(:, :, k) = average(ink(:, :, k) .* cover, q) ./ max(alpha, eps);
end
imwrite(uint8(round(255 * rgb)), file, 'Alpha', alpha);
end

function in = gear(y, z, c, teeth, turn)
% The points within a gear of module 1 with its centre c, turned by the angle turn.
th = atan2(z - c(2), y - c(1));
in = hypot(y - c(1), z - c(2)) < teeth / 2 + tanh(3 * sin(teeth * (th - turn)));
end

function [ink, cover] = paint(ink, cover, where, colour)
for k = 1:3
    layer = ink(:, :, k);
    layer(where) = colour(k);
    ink(:, :, k) = layer;
end
cover = cover | where;
end

function b = average(a, q)
% The mean of each square of q x q points.
n = size(a, 1) / q;
b = reshape(mean(reshape(a, q, n, q * n), 1), n, q, n);
b = reshape(mean(b, 2), n, n);
end
