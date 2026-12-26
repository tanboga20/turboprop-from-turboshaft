function a = hobRun(h, D, d, beta)
%HOBRUN How far a hob has to run past the end of the teeth.
%   a = gbd.prod.hobRun(h, D, d, beta): h the depth the hob cuts below a cylinder of the
%   diameter d, D the outside diameter of the hob [mm] and beta the helix angle of the gear
%   [deg]. a [mm] is the distance along the axis of the gear from the place where the hob
%   first meets this cylinder to the place where it has reached the depth h:
%     a = sqrt(h ((D + d - h)/cos²(beta) - d)), for spur teeth sqrt(h (D - h))
%   With the tip diameter of the gear and its tooth depth it is the approach of R. Endoy,
%   Gear Technology 07-08/1989, pp. 36-37, formulas (3) and (4), without clearance. With the
%   diameter of a shoulder beside the teeth and its height over the root circle it is the
%   distance from the teeth at which the hob just clears the shoulder. A shoulder higher
%   than the axis of the hob is as high as half of it.

h = min(h, D / 2);
a = sqrt(h .* ((D + d - h) / cosd(beta)^2 - d));
end
