function [M, msg, made] = chamfer(M, a)
%CHAMFER Cut off the corner between two lines or two straight pieces of a polyline.
%   [M, msg, made] = gbd.sketch.geom.chamfer(M, a), M a drawing (gbd.sketch.empty):
%     a.ids, a.at, a.trim   as for gbd.sketch.geom.fillet
%     a.d      the length cut off each line, measured from the corner [mm]; two numbers for
%              two lengths, in the order of a.ids (in a polyline: along its direction)
%     a.angle  instead of a second length: the angle [deg] between the new edge and the
%              first line, so 2 x 30° is d = 2 and angle = 30
%   made is the id of the new line; in a polyline it is a piece of it and made is empty. msg
%   (gbd.sketch.refusal) says why nothing was done.

[M, msg, made] = gbd.sketch.geom.corner(M, a, 'chamfer');
end
