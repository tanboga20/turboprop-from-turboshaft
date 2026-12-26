function [path, A] = flatCut(xy, D, flat)
%FLATCUT What a flat cuts from a round disc.
%   [path, A] = gbd.cad.part.flatCut(xy, D, flat): the disc of the diameter D [mm] about xy ends
%   at a straight edge. flat = [angle f] has the direction from the axis to that edge [deg] and
%   its distance from the axis [mm]. path is the closed outline of the pocket, as
%   gbd.cad.hullOutline gives one. It goes 1 mm beyond the disc, so no thin skin is left.
%   A [mm²] is what the disc loses, 0 where it ends before the edge.

R = D / 2;
[beta, f] = deal(flat(1), flat(2));
over = R + 1;
h = sqrt(over^2 - f^2);
u = [cosd(beta), sind(beta)];
v = [-u(2), u(1)];
[low, high] = deal(xy + f * u - h * v, xy + f * u + h * v);
path = [struct('type', 'arc', 'p', [low; high], 'c', xy, 'ccw', true), ...
    struct('type', 'line', 'p', [high; low], 'c', [], 'ccw', false)];
A = 0;
if f < R
    A = R^2 * acos(f / R) - f * sqrt(R^2 - f^2);
end
end
