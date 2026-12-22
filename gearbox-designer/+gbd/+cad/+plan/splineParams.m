function p = splineParams(p, K)
%SPLINEPARAMS The teeth of a crowned spline as parameters of the part that carries them.
%   p = gbd.cad.plan.splineParams(p, K): K of gbd.cad.plan.crownedSpline. Adds spline_m [mm],
%   spline_z, spline_L [mm], and crown_R [mm], the radius of the crown along the teeth. The
%   teeth themselves are not modelled.

s = 'calc:gbd.cad.plan.crownedSpline';
rows = {'spline_m', K.m, 'mm', 'rule:coupling_module'; 'spline_z', K.z, '–', s; 'spline_L', K.L, 'mm', s; ...
    'crown_R', K.crown_R, 'mm', 'rule:coupling_crown_shift'};
for k = 1:size(rows, 1)
    p.params(end + 1) = cell2struct(rows(k, :), {'name', 'value', 'unit', 'source'}, 2);
end
end
