function [loss, part, at] = bearingsOf(B)
%BEARINGSOF The bearings of the temperature page, in its order.
%   [loss, part, at] = bearingsOf(B) for the bodies B of a design (gbd.therm.bodies): the key of each
%   bearing (gbd.arch.parts), the part of the CAD it is and its place.

[loss, part, at] = deal({B.bearing.loss}, {B.bearing.part}, {B.bearing.id});
if ~isempty(B.planet)
    [loss, part, at] = deal([loss, {B.planet.loss}], [part, {B.planet.rollers}], [at, {B.planet.rollers}]);
end
end
