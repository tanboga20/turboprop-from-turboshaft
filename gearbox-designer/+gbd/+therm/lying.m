function u = lying(F, gap)
%LYING How far loose outer rings let a shaft move in its seats.
%   u = gbd.therm.lying(F, gap): F, 2xS, holds the force [N] each bearing puts on the housing, across the
%   shaft; gap, 1xS, how loose its outer ring sits in the bore, on the diameter [µm] (gbd.therm.play, outer.gap).
%   u, 2xS, is the way the shaft moves there [mm]. A loose ring lies against the bore where the force presses
%   it: half the gap away from the middle of the bore, in the direction of the force. A bearing without a force
%   stays in the middle (assumption of the app).
%   Only what the two bearings of a shaft move differently tilts the shaft and its gears (ISO 6336-1:2019, 7.5.6);
%   ISO 6336-1:2019, 7.5.1 c adds this tilt to the misalignment of the mesh.

way = vecnorm(F(1:2, :));
u = zeros(2, size(F, 2));
on = way > 0;
u(:, on) = F(1:2, on) ./ way(on) .* reshape(gap(on), 1, []) / 2000;
end
