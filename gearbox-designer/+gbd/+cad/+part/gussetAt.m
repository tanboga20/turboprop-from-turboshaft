function path = gussetAt(a, z)
%GUSSETAT The section of a gusset, a plate that stands on a wall and leans on a nose.
%   path = gbd.cad.part.gussetAt(a, z): a the args of a gusset, a feature of the type 'Pad'
%   that is not drawn along Z but across its own plane, z [mm] a height; path is the closed
%   rectangle there, anticlockwise, as gbd.cad.profileArea takes it, 1x0 where the gusset does
%   not reach.
%
%   args of a gusset: angle [deg], the direction from the Z axis in which it stands out; t,
%   its thickness; r [r_in r_wall r_tip] and z [z_wall z_tip], its outline in the plane through
%   the axis: from r_in out to r_wall at z_wall, sloping down to r_tip at z_tip [mm]; z0 and z1,
%   the smaller and the larger of the two heights; outline and circles, both empty. The field
%   angle tells it from the pads along Z.

path = struct('type', {}, 'p', {}, 'c', {}, 'ccw', {});
if z < a.z0 || z > a.z1
    return
end
r = interp1(a.z, a.r(2:3), z);
h = a.t / 2;
Q = [cosd(a.angle), sind(a.angle); -sind(a.angle), cosd(a.angle)];     % for points in rows
xy = [a.r(1), -h; r, -h; r, h; a.r(1), h] * Q;
next = circshift(xy, -1);
for k = 1:4
    path(k) = struct('type', 'line', 'p', [xy(k, :); next(k, :)], 'c', [], 'ccw', false);
end
end
