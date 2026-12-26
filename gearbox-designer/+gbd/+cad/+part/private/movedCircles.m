function circles = movedCircles(circles, by)
%MOVEDCIRCLES The circles of an outline with diameters larger by the given length.
%   circles = movedCircles(circles, by): rows [x y D] [mm]; the outline of
%   gbd.cad.hullOutline moves outwards by half of by. A circle too small to shrink is left
%   out where it does not touch the outline.
%   Error gbd:cad:housing where the outline itself has such a circle.

A = areaOf(circles);
circles(:, 3) = circles(:, 3) + by;
gone = circles(:, 3) <= 0;
if any(gone)
    kept = circles(~gone, :) - [0 0 by];
    if isempty(kept) || areaOf(kept) < A * (1 - 1e-9)
        error('gbd:cad:housing', ['The specification makes no housing: a circle of the ' ...
            'outline is smaller than the walls.']);
    end
    circles = circles(~gone, :);
end
end

function A = areaOf(circles)
[~, A] = gbd.cad.hullOutline(circles);
end
