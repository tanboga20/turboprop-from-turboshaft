function [id, d] = pick(M, p, tol)
%PICK The entity at a point.
%   [id, d] = gbd.sketch.geom.pick(M, p, tol) is the id of the entity on a visible layer
%   that is nearest to the point p [x y] and its distance d [mm], [] when none is within
%   tol. A text, a dimension or a sign is hit within the lines and texts it is drawn with
%   (a text within its box); of entities equally near the last drawn is taken, a hatch only
%   when nothing else is within tol.

id = [];
d = [];
p = reshape(double(p), 1, []);
[~, B] = gbd.sketch.geom.extent(M);
near = find(B(:, 1) <= p(1) + tol & B(:, 3) >= p(1) - tol & B(:, 2) <= p(2) + tol & B(:, 4) >= p(2) - tol).';
if isempty(near)
    return
end
D = Inf(1, numel(near));
[P, own] = gbd.sketch.geom.scene(M, near);
if ~isempty(P)
    away = gbd.sketch.geom.nearest(P, p);
    [~, at] = ismember(own, near);
    D = accumarray(at, away, [numel(near) 1], @min, Inf).';
end
for j = find(~ismember({M.entities(near).type}, {'line', 'polyline', 'circle', 'arc'}))
    for q = gbd.sketch.prims(M, M.entities(near(j)), 'tr')
        if strcmp(q.type, 'text')
            b = gbd.sketch.geom.bounds(q);
            one = norm(max(0, max(b(1:2) - p, p - b(3:4))));
        else
            one = min(gbd.sketch.geom.nearest(gbd.sketch.geom.pieces(q.type, q), p));
        end
        D(j) = min(D(j), one);
    end
end
hatch = strcmp({M.entities(near).type}, 'hatch');
if min(D(~hatch)) <= tol                            % its lines end on the outline that is meant
    D(hatch) = Inf;
end
least = min(D);
if least <= tol
    j = find(D <= least + 1e-9, 1, 'last');
    id = M.entities(near(j)).id;
    d = D(j);
end
end
