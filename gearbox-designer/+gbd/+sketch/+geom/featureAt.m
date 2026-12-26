function [q, r] = featureAt(e, n)
%FEATUREAT A numbered place of an entity, the one a dimension or a constraint refers to.
%   [q, r] = gbd.sketch.geom.featureAt(e, n): n from 1 the ends of a line or an arc (the
%   start of an arc first), the corners of a polyline, the points of a leader; 1 for a
%   point, a text or a sign; 0 the centre of a circle or an arc; below 0 the centre of the
%   arc piece -n of a polyline. r is the radius at a centre, else 0. q is [] when the entity
%   has no such place.

q = [];
r = 0;
g = e.geom;
switch e.type
    case {'circle', 'arc'}
        if n == 0
            q = g.p;
            r = g.r;
        elseif strcmp(e.type, 'arc') && any(n == [1 2])
            a = [g.a0, g.a1];
            q = g.p + g.r * [cosd(a(n)), sind(a(n))];
        end
    case 'polyline'
        if n >= 1 && n <= size(g.p, 1)
            q = g.p(n, :);
        elseif n < 0
            P = gbd.sketch.geom.pieces(e.type, g);
            if -n <= size(P, 1) && P(-n, 7) > 0
                q = P(-n, 5:6);
                r = P(-n, 7);
            end
        end
    otherwise
        if n >= 1 && n <= size(g.p, 1) && ~strcmp(e.type, 'dim')
            q = g.p(n, :);
        end
end
end
