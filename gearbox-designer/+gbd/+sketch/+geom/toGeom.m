function [type, g] = toGeom(P, closed, type)
%TOGEOM The entity a path makes: its type and its geom (gbd.sketch.entity).
%   [type, geom] = gbd.sketch.geom.toGeom(P, closed, from), P as gbd.sketch.geom.pieces
%   gives it. One piece is a line, an arc or a circle, unless it comes from a polyline
%   (from 'polyline'); more pieces are a polyline. An arc of more than 180° is two pieces
%   of a polyline, for its bulge stays exact then.

if nargin < 3
    type = '';
end
if size(P, 1) == 1 && ~strcmp(type, 'polyline')
    if P(7) == 0
        type = 'line';
        g = struct('p', [P(1:2); P(3:4)]);
    elseif closed || abs(P(9)) >= 360
        type = 'circle';
        g = struct('p', P(5:6), 'r', P(7));
    else
        type = 'arc';
        a = [P(8), P(8) + P(9)];
        if P(9) < 0
            a = a([2 1]);
        end
        out = a < 0 | a > 360;
        a(out) = mod(a(out), 360);
        g = struct('p', P(5:6), 'r', P(7), 'a0', a(1), 'a1', a(2));
    end
    return
end
type = 'polyline';
wide = find(abs(P(:, 9)) > 180);
for k = flipud(wide).'
    half = pi / 360 * abs(P(k, 9)) * P(k, 7);
    P = [P(1:k - 1, :); gbd.sketch.geom.part(P(k, :), 0, half); ...
        gbd.sketch.geom.part(P(k, :), half, 2 * half); P(k + 1:end, :)];
end
p = P(:, 1:2);
b = tand(P(:, 9) / 4);
if ~closed
    p = [p; P(end, 3:4)];
    b = [b; 0];
end
g = struct('p', p, 'b', b, 'closed', closed);
end
