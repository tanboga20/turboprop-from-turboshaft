function [r, zone] = reach(H, m)
%REACH How close to an inner corner the stress is read at the corner nodes of a mesh.
%   [r, zone] = gbd.calc.housingfea.reach(H, m): 1xK [mm] for the corner nodes of the mesh m
%   (gbd.calc.housingfea.solidMesh) of the housing H, the thickness of the zone they lie in (gbd.calc.housingfea.wallAt). It
%   is what gbd.calc.housingfea.readable takes. zone is the number of the zone. For a rib it is the distance of
%   gbd.calc.housingfea.ribRead, and Inf (never read) where the wall or the nose is nearer than that.

X = m.X(:, 1:m.n_corner);
[r, zone] = gbd.calc.housingfea.wallAt(H, X);
if isempty(H.ribs)
    return
end
d = gbd.calc.housingfea.ribRead(H) - max(m.merged, m.moved);         % the mesh may have moved its planes and lines by so much
rib = zone == find(strcmp(gbd.calc.housingfea.zoneNames(), 'rib'));
r(rib) = d;
off = min(max(X(3, :) - H.L, -X(3, :)), hypot(X(1, :), X(2, :)) - H.nose_d / 2 - H.thick.nose);
r(rib & off < d * (1 - 1e-6)) = Inf;
end
