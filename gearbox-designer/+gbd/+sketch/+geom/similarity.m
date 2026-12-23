function A = similarity(kind, varargin)
%SIMILARITY A shift, turn, scaling or mirroring of the plane.
%   A = gbd.sketch.geom.similarity('move', d)            by d [dx dy] mm
%   A = gbd.sketch.geom.similarity('rotate', c, angle)   about c, anticlockwise [deg]
%   A = gbd.sketch.geom.similarity('scale', c, factor)   from c
%   A = gbd.sketch.geom.similarity('mirror', p, q)       about the line through p and q
%   A = gbd.sketch.geom.similarity('block', g, base)     from a block to its place g in the
%                                                        drawing (geom of a 'block' entity)
%   A has m (2x2) and t (1x2), so that points, one to a row, go to p * m.' + t, and scale,
%   angle [deg] and flip: a direction a goes to angle + a, with flip to angle - a.

switch kind
    case 'move'
        A = made(1, 0, false);
        A.t = varargin{1};
    case 'rotate'
        A = about(made(1, varargin{2}, false), varargin{1});
    case 'scale'
        A = about(made(varargin{2}, 0, false), varargin{1});
    case 'mirror'
        d = varargin{2} - varargin{1};
        A = about(made(1, 2 * atan2d(d(2), d(1)), true), varargin{1});
    case 'block'
        g = varargin{1};
        A = made(g.scale, g.angle, g.flip);
        A.t = g.p - varargin{2} * A.m.';
end
end

function A = made(scale, angle, flip)
side = 1 - 2 * flip;
A = struct('m', scale * [cosd(angle), -side * sind(angle); sind(angle), side * cosd(angle)], ...
    't', [0 0], 'scale', scale, 'angle', angle, 'flip', flip);
end

function A = about(A, c)
A.t = c - c * A.m.';
end
