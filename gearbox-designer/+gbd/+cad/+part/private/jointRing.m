function [flange, bolts, dowels] = jointRing(circles)
%JOINTRING The joint of two housing parts: its outline, bolts and dowels.
%   [flange, bolts, dowels] = jointRing(circles): circles the outline of the housing at the
%   joint, rows [x y D] [mm]. flange is that outline housing_flange_width larger all round.
%   bolts, rows [x y], stand on the middle line of the flange, evenly spaced and at most
%   housing_bolt_pitch apart. dowels, two rows, stand midway between two bolts, the second
%   one bolt off the opposite side, so that the parts fit together one way only.

width = gbd.cad.rule('housing_flange_width');
flange = gbd.cad.hullOutline(movedCircles(circles, 2 * width));
[middle, ~, P] = gbd.cad.hullOutline(movedCircles(circles, width));
n = ceil(P / gbd.cad.rule('housing_bolt_pitch'));
at = pointsAlong(middle, 2 * n);
bolts = at(1:2:end, :);
dowels = at([2, min(2 * floor(n / 2) + 4, 2 * n)], :);
end
