function m = offsetModules(z1, z2, beta, modules, a_min, s)
%OFFSETMODULES The modules a parallel stage is sized from when it must reach a centre distance.
%   m = gbd.arch.stage.offsetModules(z1, z2, beta, modules, a_min)
%   m = gbd.arch.stage.offsetModules(z1, z2, beta, modules, a_min, s)
%
%   z1 and z2 are the tooth counts of the pinion and the gear, beta the helix angle [deg],
%   modules the list of the search (rgb_inputs.modules) [mm] and a_min the smallest centre
%   distance the stage must reach [mm] (offset_min_mm; NaN: none). m is the part of the
%   list whose centre distance a = m_n (z1 + z2)/(2 cos beta), as legacy gear_geometry
%   gives it, reaches a_min: m_n >= 2 a_min cos(beta)/(z1 + z2), the tail of the list from
%   the first such module (empty when none reaches it); the whole list when a_min is NaN.
%   gbd.arch.stage.parallelSize sizes a stage from it, and from the whole list when no
%   module of m passes. With s, the stage parallelSize gave (its module s.mn), m is the
%   list that stage was sized from: the tail when s.mn lies in it, else the whole list,
%   for the stage entries, whose module is the first of their list that passes.

if isnan(a_min)
    m = modules;
    return
end
mt = modules / cos(deg2rad(beta));
m = modules((z1 * mt + z2 * mt) / 2 >= a_min);   % a as gear_geometry gives it
if nargin > 5 && (isempty(m) || s.mn < m(1))
    m = modules;
end
end
