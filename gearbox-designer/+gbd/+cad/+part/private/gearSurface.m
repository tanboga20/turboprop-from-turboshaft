function s = gearSurface(id, type, d, z0, z1)
%GEARSURFACE A surface of a part about its Z axis.
%   s = gearSurface(id, type, d, z0, z1): one element of the surfaces of gbd.cad.newPart,
%   d [mm] its diameter, NaN for a plane, from z0 to z1 [mm].

s = struct('id', id, 'type', type, 'd', d, 'z0', z0, 'z1', z1, 'center', [0 0]);
end
