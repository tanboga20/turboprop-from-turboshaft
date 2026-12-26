function [t, zone] = wallAt(cast, z)
%WALLAT How thick the housing is where a wall of it stands.
%   [t, zone] = gbd.cad.plan.wallAt(cast, z): cast is P.layout.cast of gbd.cad.partPlan, z [mm] the middle
%   or an outer face of a wall. t [mm] and its zone in gbd.cad.plan.thickness: the end wall of a nose, the
%   rear or the front wall of the housing, the middle plate, and the shell for a wall between them.
k = find(isnan(cast.zones(:, 3)), 1);                      % the wide part has no radius of its own
if isempty(k)
    [~, k] = max(cast.zones(:, 3));
end
L = cast.zones(k, 1:2);
zone = 'shell';
if z < L(1) - 1e-6 || z > L(2) + 1e-6
    zone = 'nose';
elseif z <= L(1) + cast.thick.rear + 1e-6
    zone = 'rear';
elseif z >= L(2) - cast.thick.front - 1e-6
    zone = 'front';
elseif cast.joint(end) > cast.joint(1) && z >= cast.joint(1) - 1e-6 && z <= cast.joint(end) + 1e-6
    zone = 'plate';
end
t = cast.thick.(zone);
end
