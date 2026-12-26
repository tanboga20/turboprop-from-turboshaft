function M = follow(M0, M, made, cut)
%FOLLOW Dimensions after a change of the entities they measure.
%   M = gbd.sketch.geom.follow(M0, M, made, cut): M0 the drawing before an operation, M
%   after it, made the ids of its new entities, cut true when it cut entities into others
%   (trim, split, join, ...). A dimension follows the places it refers to
%   (gbd.sketch.entity, ref): its points are measured anew and its line and text keep their
%   distance. After a cut a place is looked for where it was, in the entity and the new
%   ones; when it is gone, or its entity is, the dimension keeps its point and loses the
%   link.

rows = find(strcmp({M.entities.type}, 'dim'));
for i = rows
    e = M.entities(i);
    ref = e.geom.ref;
    if ~any(ref(:, 1))
        continue
    end
    legs = strcmp(e.props.kind, 'angle');
    for j = find(ref(:, 1)).'
        ref(j, :) = gbd.sketch.geom.rebound(M0, M, made, cut, ref(j, :), legs);
    end
    f = remeasured(M, e, ref);
    [f, msg] = gbd.sketch.geom.checked(f);
    if ~isempty(msg)                                % nothing left to measure
        f = e;
        f.geom.ref(:) = 0;
    end
    if f.props.driving && ~all(f.geom.ref(1 + legs:end, 1))
        f.props.driving = false;                    % nothing it could set any more
        f.props.target = NaN;
    end
    M.entities(i) = f;
end
end

function e = remeasured(M, e, ref)
% The dimension with its points at the places ref.
g = e.geom;
p = g.p;
ids = [M.entities.id];
of = @(j) M.entities(ids == ref(j, 1));
switch e.props.kind
    case {'linear', 'aligned'}
        for j = find(ref(:, 1)).'
            q = gbd.sketch.geom.featureAt(of(j), ref(j, 2));
            p(j, :) = q;
        end
        g.at = g.at + mean(p - g.p, 1);
    case 'angle'
        if all(ref(2:3, 1))
            A = pieceAt(of(2), ref(2, 2));
            B = pieceAt(of(3), ref(3, 2));
            [x, y] = gbd.sketch.geom.meet(A, B);
            if isnan(x(1)) || A(7) > 0 || B(7) > 0
                ref(:) = 0;
            else
                p(1, :) = [x(1), y(1)];
                p(2, :) = legOf(A, p(1, :), g.p(2, :) - g.p(1, :));
                p(3, :) = legOf(B, p(1, :), g.p(3, :) - g.p(1, :));
                g.at = g.at + p(1, :) - g.p(1, :);
            end
        else
            ref(:) = 0;
        end
    otherwise
        if ref(1, 1) ~= 0
            [c, r] = gbd.sketch.geom.featureAt(of(1), ref(1, 2));
            if r > 0
                old = norm(p(2, :) - p(1, :));
                way = (p(2, :) - p(1, :)) / old;
                p = [c; c + r * way];
                d = g.at - g.p(1, :);
                if norm(d) > old
                    d = d * (1 + (r - old) / norm(d));
                else
                    d = d * r / old;
                end
                g.at = c + d;
            else
                ref(:) = 0;
            end
        else
            ref(:) = 0;
        end
end
g.p = p;
g.ref = ref;
e.geom = g;
end

function P = pieceAt(e, n)
P = gbd.sketch.geom.pieces(e.type, e.geom);
P = P(n, :);
end

function q = legOf(P, corner, way)
% The end of a line that lies furthest from the corner in the direction of the old leg.
ends = [P(1:2); P(3:4)];
[far, j] = max((ends - corner) * way.');
if far <= 1e-9
    [~, j] = max(vecnorm(ends - corner, 2, 2));
end
q = ends(j, :);
end
