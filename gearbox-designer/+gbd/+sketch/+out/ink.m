function rgb = ink(c)
%INK The colour of a layer on white paper, [r g b] from 0 to 1.
%   rgb = gbd.sketch.out.ink(c), c an AutoCAD colour number. The same colours the workspace
%   shows on its light sheet (sketch.js, ink): darker than AutoCAD's own, because yellow and
%   light green cannot be read on white. Assumption of the app.

OWN = [196 39 29; 143 106 0; 21 122 54; 11 114 133; 36 70 201; 163 33 155; 29 39 51; 91 102 117; 133 144 160];
if c >= 1 && c <= 9
    rgb = OWN(c, :) / 255;
elseif c >= 250
    rgb = [1 1 1] * round((c - 250) / 5 * 100) * 0.6 / 100;
else
    hue = (floor(c / 10) - 1) * 15;
    s = (95 - 40 * mod(c, 2)) / 100;
    v = (42 - 5 * floor(mod(c, 10) / 2)) / 100;     % the lightness of HSL
    a = s * min(v, 1 - v);
    k = mod([0 8 4] + hue / 30, 12);
    rgb = v - a * max(-1, min(min(k - 3, 9 - k), 1));
end
end
