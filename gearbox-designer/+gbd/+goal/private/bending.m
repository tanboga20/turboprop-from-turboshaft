function y = bending(in, d, F, L)
%BENDING How far a shaft of diameter d [mm] bends under the load F [N] midway between two
%   bearings L [mm] apart [mm]: gbd.calc.shaft.deflection as the checks of a design take it
%   (gbd.arch.parts: F_r and crit). 0 where d is Inf: there is no such shaft.

y = F .* L.^3 ./ (48 * in.shaft_E * pi / 64 * d.^4 * (1 - in.shaft_bore^4));
end
