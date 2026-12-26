function [use, kg] = sizingRate(M, T)
%SIZINGRATE What the conditions and the mass of a housing come to with other thicknesses.
%   [use, kg] = gbd.calc.housingfea.sizingRate(M, T): T kx9, one housing in each row, the thicknesses of its zones [mm].
%   use has a row for each housing and a column for each condition, as a part of what is allowed; kg is kx1.
%   M tells how solved housings answered (gbd.calc.housingfea.sizeHousing):
%     t, kg   a solved housing: its thicknesses and its mass
%     free    1x9 logical, the zones that may change
%     per_mm  1x9, the mass one millimetre more of a zone adds [kg/mm]
%     use     1xn, its conditions as a part of what is allowed; zone 1xn, the zone of a stress, otherwise NaN
%     e       nx9, the exponents about M.t: a stress goes with the product of (t/M.t)^e over the zones. The metal
%             that the casting tolerance may take from its zone comes on top (gbd.cad.castTolerance).
%             A tilt is the sum of what each zone gives way, and of what the walls do not change: the part
%             -e/P of it goes with (t/M.t)^-P. So a wall that is thick already takes no more from it.
%             P = 2 lies between a wall that is stretched, t^-1, and one that is bent, t^-3 (assumption). It
%             is larger where the exponents of the tilt add up to more
%     judged  1xn logical, the conditions that count
%     ratio   the most a rib may be thicker than the front wall it stands on

T(:, 5) = max(T(:, 4:5), [], 2);                     % without a ring the free end is as thick as the nose
M.t(5) = max(M.t(4:5));
step = log(T ./ M.t);
use = M.use .* exp(step * M.e.');
stress = find(isfinite(M.zone));
grow = gbd.calc.housingfea.thinGrowth(T) ./ gbd.calc.housingfea.thinGrowth(M.t);
use(:, stress) = use(:, stress) .* grow(:, M.zone(stress));
for k = find(isnan(M.zone))
    [part, P] = gbd.calc.housingfea.tiltParts(M.e(k, :));
    use(:, k) = M.use(k) * max(1 + ((T ./ M.t) .^ -P - 1) * part.', 0.02);
end
kg = M.kg + (T - M.t) * M.per_mm.';
end
