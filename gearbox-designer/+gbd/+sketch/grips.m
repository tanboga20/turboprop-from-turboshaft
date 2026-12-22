function out = grips(e, n, q)
%GRIPS The points of an entity that can be dragged, and what dragging one gives.
%   G = gbd.sketch.grips(e) has a row [x y n] for each point of the entity e: its number n
%   and where it is. Ends, corners, centres; on a circle also its right, upper, left and
%   lower point (they set the radius); of a dimension the place of its line and text.
%   geom = gbd.sketch.grips(e, n, q) is the geometry of e with its point n moved to q
%   [x y] (gbd.sketch.apply, 'modify'). The end of an arc goes along its circle. A
%   tolerance frame takes the end of its leader with it.

g = e.geom;
p = g.p;
K = size(p, 1);
places = [p, (1:K).'];
switch e.type
    case 'circle'
        a = (0:90:270).';
        places = [p, 1; p + g.r * [cosd(a), sind(a)], (2:5).'];
    case 'arc'
        a = [g.a0; g.a1];
        places = [p, 1; p + g.r * [cosd(a), sind(a)], [2; 3]];
    case 'dim'
        places = [g.at, 1];
    case 'hatch'                                    % its outline is that of the lines around it
        places = zeros(0, 3);
end
if nargin == 1
    out = places;
    return
end
out = struct('p', p);
switch e.type
    case 'circle'
        out.p = q;
        if n > 1
            out = struct('r', norm(q - p));
        end
    case 'arc'
        d = q - p;
        if n == 1
            out.p = q;
        elseif n == 2
            out = struct('a0', mod(atan2d(d(2), d(1)), 360));
        else
            out = struct('a1', mod(atan2d(d(2), d(1)), 360));
        end
    case 'dim'
        out = struct('at', q);
        if any(strcmp(e.props.kind, {'radius', 'diameter'})) && norm(q - p(1, :)) > 1e-9
            c = p(1, :);                            % its point of the circle goes with it
            side = sign((p(2, :) - c) * (g.at - c).');
            side = side + (side == 0);
            out.p = [c; c + side * norm(p(2, :) - c) * (q - c) / norm(q - c)];
        end
    case 'gdt'
        out.p = q;
        if ~isempty(g.leader)
            out.leader = g.leader;
            out.leader(end, :) = out.leader(end, :) + q - p;
        end
    otherwise
        out.p(n, :) = q;
end
end
