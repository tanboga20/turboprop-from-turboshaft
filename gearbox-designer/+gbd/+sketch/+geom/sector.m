function [from, sweep] = sector(e)
%SECTOR The angle an angular dimension shows: where it starts and how far it goes [deg].
%   [from, sweep] = gbd.sketch.geom.sector(e): anticlockwise from one leg to the other, on
%   the side of the corner where the dimension stands (e.geom.at); 0 < sweep < 360.

p = e.geom.p;
angle = @(q) atan2d(q(2) - p(1, 2), q(1) - p(1, 1));
from = angle(p(2, :));
sweep = mod(angle(p(3, :)) - from, 360);
if mod(angle(e.geom.at) - from, 360) > sweep
    from = from + sweep;
    sweep = 360 - sweep;
end
end
