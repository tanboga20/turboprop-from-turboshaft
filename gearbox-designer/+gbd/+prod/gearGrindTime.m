function [t, strokes] = gearGrindTime(z, x, b, Qw, C)
%GEARGRINDTIME The time of grinding a gear, tooth space by tooth space with a profile wheel.
%   t = gbd.prod.gearGrindTime(z, x, b, Qw) = z x b/(60 Qw) [min], the wheel in the metal only
%     z    number of teeth
%     x    the whole radial infeed of the wheel [mm]: the stock of a flank over sin(alpha_n)
%     b    length of a tooth [mm]
%     Qw   specific removal rate, radial infeed times feed speed [mm³/(mm s)]
%   [t, strokes] = gbd.prod.gearGrindTime(z, x, b, Qw, C) with what the strokes add:
%     t = z n (L/v + idle)/60 + dressing,  n = ceil(x/(Qw/v)) + last,  L = b + 2 sqrt(x D)
%     C.speed     speed v of a stroke [mm/min]
%     C.idle      idle time of a stroke [s]: acceleration, braking and infeed
%     C.last      finishing strokes and strokes without infeed
%     C.wheel     diameter D of the wheel [mm]. It has left the space sqrt(x D) past the end
%                 of the tooth, as a hob does (gbd.prod.hobRun with x small beside D)
%     C.dressing  the time of dressing the wheel for one gear [min]
%   strokes is n, the strokes in each space.
%   The wheel grinds both flanks of a space at once.
%   Source: A. Türich and others, "Innovative Concepts for Grinding Wind Power Energy Gears",
%   Gear Technology 06/2009, Figure 2 and Table 1 (3 mm, 278 mm at 10 mm³/(mm s) and 4000
%   mm/min: 20 strokes, 83.4 s of grinding and 9 s of idle time per space),
%   https://ik.imagekit.io/agmamedia/gt/issues/0609x/turich.pdf (read 2026-12-22).

if nargin < 5
    t = z * x * b / (60 * Qw);
    strokes = NaN;
    return
end
v = C.speed / 60;                          % [mm/s]
strokes = ceil(x * v / Qw - 1e-9) + C.last;
L = b + 2 * sqrt(x * C.wheel);
t = z * strokes * (L / v + C.idle) / 60 + C.dressing;
end
