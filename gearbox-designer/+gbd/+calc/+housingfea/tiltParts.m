function [part, P] = tiltParts(e)
%TILTPARTS What each zone of the housing has in a tilt.
%   [part, P] = gbd.calc.housingfea.tiltParts(e): e 1x9, how the tilt answers to the thickness of each zone, as exponents.
%   part 1x9 is the part of the tilt that goes with t^-P of a zone; what is left to 1 the walls do not change.
%   P is 2, between a wall that is stretched and one that is bent (gbd.calc.housingfea.sizingRate), and more where the
%   parts would come to more than the whole tilt.

P = max(2, -sum(min(e, 0)));
part = -e / P;
end
