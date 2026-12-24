function [M, msg, made] = fillet(M, a)
%FILLET Round the corner between two lines, arcs, circles or pieces of polylines.
%   [M, msg, made] = gbd.sketch.geom.fillet(M, a), M a drawing (gbd.sketch.empty):
%     a.ids    the two entities; one polyline for a corner of its own
%     a.at     where they were clicked, [x y; x y]: of the four corners at a crossing the
%              one between the two clicks is rounded and the parts with the clicks stay. For
%              one polyline a single point: the corner nearest to it
%     a.r      the radius [mm]; 0 lets the two end in the point where they cross
%     a.trim   true (default): the two are cut or lengthened to the ends of the arc; false:
%              only the arc is added. A circle always stays whole
%   made is the id of the arc, a new entity on the layer of the first one; in a polyline the
%   arc is a piece of it and made is empty. msg (gbd.sketch.refusal) says why nothing was
%   done: parallel lines, a radius for which nothing of an entity would stay, ...
%   The centre is a crossing of the curves at the distance r from both; the arc touches both.

[M, msg, made] = gbd.sketch.geom.corner(M, a, 'fillet');
end
