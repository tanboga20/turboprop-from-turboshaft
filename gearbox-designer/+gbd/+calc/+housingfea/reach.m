function [r, zone] = reach(H, X)
%REACH How close to an inner corner the stress at some points of the housing is read.
%   [r, zone] = gbd.calc.housingfea.reach(H, X): 1xN [mm] for the points X (3xN), the thickness of the zone
%   they lie in (gbd.calc.housingfea.wallAt). It is what gbd.calc.housingfea.readable takes. zone is the
%   number of the zone.

[r, zone] = gbd.calc.housingfea.wallAt(H, X);
end
