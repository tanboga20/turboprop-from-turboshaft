function [b, half] = bulgeTo(from, to, way, via)
%BULGETO The arc from one point to another as the bulge of a polyline.
%   [b, half] = gbd.sketch.bulgeTo(from, to, way)        leaves from in the direction way [deg]
%   [b, half] = gbd.sketch.bulgeTo(from, to, [], via)    goes through the point via
%   b is the tangent of a quarter of the angle of the arc, above 0 when it turns left
%   (gbd.sketch.entity), NaN when there is no such arc: it would have to run straight back.
%   half is half of that angle [deg]; the arc ends in the direction of its chord plus half.

d = to - from;
if nargin < 4
    half = atan2d(d(2), d(1)) - way;
else
    a = via - from;                                 % the turn at via is half of the angle
    c = to - via;
    half = atan2d(c(2), c(1)) - atan2d(a(2), a(1));
end
half = mod(half + 180, 360) - 180;
b = tand(half / 2);
if abs(abs(half) - 180) < 1
    b = NaN;
elseif abs(b) < 1e-12
    b = 0;
end
end
