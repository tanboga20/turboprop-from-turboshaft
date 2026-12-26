function s = station(z0, z1, role)
%STATION A length of a shaft, as gbd.cad.part.shaft takes it.
%   s = gbd.cad.plan.station(z0, z1, role)            role 'seat', 'spline', 'teeth' or 'free'
%   s = gbd.cad.plan.station(b)                       the journals of the bearings b
%                                                     (gbd.cad.plan.bearingRow), a row
%   z0, z1 [mm] in the frame of the assembly; the plan moves them into that of the shaft.

if nargin == 1
    b = z0;
    s = struct('z0', {b.z}, 'z1', num2cell([b.z] + [b.B]), 'role', 'journal', 'D_brg', {b.D_shaft});
    return
end
s = struct('z0', z0, 'z1', z1, 'role', role, 'D_brg', NaN);
end
