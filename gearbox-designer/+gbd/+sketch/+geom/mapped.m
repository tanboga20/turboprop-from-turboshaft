function e = mapped(e, A)
%MAPPED An entity after a shift, turn, scaling or mirroring (gbd.sketch.geom.similarity).
%   e = gbd.sketch.geom.mapped(e, A), e an entity of gbd.sketch.entity. Lengths measured in
%   the drawing scale with it; of the heights of the letters only those of a text do, the
%   signs and dimensions keep theirs. A text turns with the drawing and stays readable from
%   below or from the right: where it would stand on its head or run backwards, its anchor
%   changes its side instead.

g = e.geom;
for f = {'p', 'at', 'leader'}
    if isfield(g, f{1}) && ~isempty(g.(f{1}))
        g.(f{1}) = g.(f{1}) * A.m.' + A.t;
    end
end
if isfield(g, 'r')
    g.r = g.r * A.scale;
end
side = 1 - 2 * A.flip;
switch e.type
    case 'polyline'
        g.b = g.b * side;
    case 'arc'
        if A.flip
            a = A.angle - [g.a1, g.a0];
        else
            a = A.angle + [g.a0, g.a1];
        end
        if A.angle ~= 0 || A.flip
            sweep = mod(a(2) - a(1), 360);
            g.a0 = mod(a(1), 360);
            g.a1 = g.a0 + sweep + 360 * (sweep == 0);
            if g.a1 > 360
                g.a1 = g.a1 - 360 * (sweep > 0);
            end
        end
    case 'dim'
        if A.angle ~= 0 || A.flip
            g.dir = mod(A.angle + side * g.dir, 180);
        end
        if e.props.driving && strcmp(e.props.kind, 'angle') == 0
            e.props.target = e.props.target * A.scale;
        end
    case 'hatch'
        g.b = g.b * side;
        g.angle = mod(A.angle + side * g.angle, 180);
    case 'datum'
        if A.angle ~= 0 || A.flip
            g.dir = mod(A.angle + side * g.dir, 360);
        end
    case 'text'
        g.h = g.h * A.scale;
        way = [cosd(g.dir), sind(g.dir); -sind(g.dir), cosd(g.dir)] * A.m.';     % along it, up from it
        dir = gbd.sketch.geom.readable(round(atan2d(way(1, 2), way(1, 1)), 9));
        a = e.props.anchor;
        if way(1, :) * [cosd(dir); sind(dir)] < 0
            a(1) = swapped(a(1), 'lr');
        end
        if way(2, :) * [-sind(dir); cosd(dir)] < 0
            a(2) = swapped(a(2), 'bt');
        end
        e.props.anchor = a;
        if A.angle ~= 0 || A.flip
            g.dir = dir;
        end
    case 'block'
        g.scale = g.scale * A.scale;
        g.angle = mod(A.angle + side * g.angle, 360);
        g.flip = xor(g.flip, A.flip);
end
e.geom = g;
end

function c = swapped(c, pair)
k = find(pair == c);
if ~isempty(k)
    c = pair(3 - k);
end
end
