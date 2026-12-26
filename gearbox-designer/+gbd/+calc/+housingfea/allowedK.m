function K = allowedK(KHb, SH, SF, SH_min, SF_min)
%ALLOWEDK The face load factor K_Hβ that uses up what the rating of a mesh has left.
%   K = gbd.calc.housingfea.allowedK(KHb, SH, SF, SH_min, SF_min): KHb the one the teeth were sized with, SH and SF
%   the safety factors they have with it, SH_min and SF_min those asked for. The pitting safety falls with
%   1/sqrt(K_Hβ), the root safety with 1/K_Hβ (ISO 6336-2:2019; ISO 6336-3:2019, with K_Fβ = K_Hβ on the safe
%   side). Arrays go element by element. Without safety factors (NaN) it is KHb.

K = KHb .* min((SH / SH_min) .^ 2, SF / SF_min);
none = ~isfinite(SH + SF + SH_min + SF_min);
K(none) = KHb(none);
end
