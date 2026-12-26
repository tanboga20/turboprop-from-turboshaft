function p = splineParams(p, K)
%SPLINEPARAMS The teeth of a crowned spline as parameters of the part that carries them.
%   p = gbd.cad.plan.splineParams(p, K): K of gbd.cad.plan.crownedSpline. Adds spline_m [mm],
%   spline_z, spline_L [mm], and crown_R [mm], the radius of the crown along the teeth. Under the hub
%   of a coupling with diaphragms the teeth have no crown. The
%   teeth themselves are not modelled.

s = 'calc:gbd.cad.plan.crownedSpline';
rows = {'spline_m', K.m, 'mm', 'rule:coupling_module'; 'spline_z', K.z, '–', s; 'spline_L', K.L, 'mm', s; ...
    'crown_R', K.crown_R, 'mm', 'rule:coupling_crown_shift'};
if isfield(K, 'type') && strcmp(K.type, 'diaphragm')                   % the hub sits fast: no crown
    rows(end, :) = [];
end
for k = 1:size(rows, 1)
    p.params(end + 1) = cell2struct(rows(k, :), {'name', 'value', 'unit', 'source'}, 2);
end
end
