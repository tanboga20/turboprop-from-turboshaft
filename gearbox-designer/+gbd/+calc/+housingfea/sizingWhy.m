function why = sizingWhy(M, lo)
%SIZINGWHY Which condition keeps each zone of the housing from being thinner.
%   why = gbd.calc.housingfea.sizingWhy(M, lo): M how the housing answers to its walls (gbd.calc.housingfea.sizingRate),
%   lo 1x9 the least thicknesses [mm]. why 1x9 is the number of the condition that uses up the most of what it has
%   left when the zone gets half a millimetre thinner, 0 for a zone at its least thickness.
%   A condition near its limit that the walls do not touch, like the teeth of two shafts, is none.

STEP = 0.5;                                      % mm, as the search takes them
why = zeros(1, 9);
use = gbd.calc.housingfea.sizingRate(M, M.t);
for z = find(M.free & M.t - STEP >= lo - 1e-9)
    t = M.t;
    t(z) = t(z) - STEP;
    more = (gbd.calc.housingfea.sizingRate(M, t) - use) ./ max(1 - use, 1e-3);
    more(~M.judged) = -Inf;
    [most, k] = max(more);
    if most > 1e-6
        why(z) = k;
    end
end
end
