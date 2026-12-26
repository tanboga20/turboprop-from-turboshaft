function t = hobTime(z, L, n, K, f)
%HOBTIME The cutting time of hobbing a gear.
%   t = gbd.prod.hobTime(z, L, n, K, f) = sum(z L/(n K f)) [min] over the cuts
%     z   number of teeth
%     L   travel of the hob along the gear, a value per cut: face width, approach, overrun
%         and clearances [mm]
%     n   speed of the hob, a value per cut [rpm]
%     K   number of starts of the hob
%     f   feed per turn of the gear, a value per cut [mm]
%   In a turn of the hob the gear turns by K teeth.
%   Source: R. Endoy, "Estimating Hobbing Times", Gear Technology 07-08/1989, eq. (1), (2),
%   https://ik.imagekit.io/agmamedia/gt/issues/0789x/endoy.pdf (read 2026-12-22).

t = sum(z .* L ./ (n .* K .* f));
end
