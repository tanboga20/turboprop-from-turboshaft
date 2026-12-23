function [flange, bolts, dowels] = jointRing(circles, J)
%JOINTRING The joint of two housing parts: its outline, bolts and dowels.
%   [flange, bolts, dowels] = jointRing(circles, J): circles the outline of the housing at the
%   joint, rows [x y D] [mm], J what the bolts ask for (gbd.cad.plan.jointSize). flange is that
%   outline J.width larger all round. bolts, rows [x y], stand on the middle line of the flange,
%   evenly spaced and at most J.pitch apart. dowels, two rows, stand midway between two bolts, the second
%   one bolt off the opposite side, so that the parts fit together one way only.

flange = gbd.cad.hullOutline(movedCircles(circles, 2 * J.width));
[middle, ~, P] = gbd.cad.hullOutline(movedCircles(circles, J.width));
n = ceil(P / J.pitch);
at = pointsAlong(middle, 2 * n);
bolts = at(1:2:end, :);
dowels = at([2, min(2 * floor(n / 2) + 4, 2 * n)], :);
end
