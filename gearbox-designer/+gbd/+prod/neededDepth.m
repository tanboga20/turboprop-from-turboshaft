function [d, z, bH] = neededDepth(p0, R, E, k)
%NEEDEDDEPTH The case depth the contact of two teeth or of a roller asks for.
%   d = gbd.prod.neededDepth(p0, R, E, k)
%   [d, z, bH] = gbd.prod.neededDepth(p0, R, E, k)
%
%   p0 the Hertz pressure [MPa], R the relative radius of curvature [mm], E the modulus of the
%   pair, 1/((1 - nu1²)/E1 + (1 - nu2²)/E2) [MPa]. The shear stress is largest below the
%   surface, at z = 0.786 bH with the half-width of the contact bH = 2 p0 R/E. The hard layer
%   must reach k times as deep: d = k z [mm].
%   k = 2 is an assumption of the app, the value of the earlier project (mf_inputs.m).
%   Source: earlier project, calc/manufacturing/mf_casedepth.m.

bH = 2 * p0 .* R ./ E;
z = 0.786 * bH;
d = k * z;
end
