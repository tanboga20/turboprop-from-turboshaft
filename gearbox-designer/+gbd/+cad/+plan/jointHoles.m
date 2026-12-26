function at = jointHoles(h, bolt)
%JOINTHOLES Where the bolts of the housing joint stand, without drawing the housing.
%   at = gbd.cad.plan.jointHoles(h, bolt): rows [x y] [mm], the middles of the feature 'FlangeHoles' of
%   the parts that gbd.cad.plan.housingParts(h) draws with these bolts. h needs its fields circles, zones
%   and joint, bolt has thread and class.

TOL = 1e-6;                                 % as gbd.cad.part.housing
ends = h.zones(h.zones(:, 1) <= h.joint(1) + TOL & h.zones(:, 2) >= h.joint(1) - TOL, 3);
circles = repmat({h.circles}, 1, numel(ends));
for k = find(~isnan(ends)).'
    circles{k} = [0 0 ends(k)];             % a nose
end
[~, at] = gbd.cad.part.jointRing(circles, gbd.cad.plan.jointSize(bolt));
end
