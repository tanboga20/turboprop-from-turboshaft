function s = snap(M, p, modes, tol, opts)
%SNAP The snap point nearest to the cursor.
%   s = gbd.sketch.geom.snap(M, p, modes, tol, opts): p the cursor [x y], tol how far the
%   point may be [mm] (Inf for any), modes the kinds looked for (a cellstr):
%     'endpoint'       ends of lines and arcs, corners of polylines, points
%     'midpoint'       of a line, an arc or a piece of a polyline
%     'centre'         of a circle or an arc
%     'intersection'   where two entities, or two pieces of one, cross or touch
%     'quadrant'       the points of a circle or an arc right, above, left and below
%     'perpendicular'  the foot of the perpendicular from opts.from on an entity
%     'tangent'        where a line from opts.from touches a circle or an arc
%     'nearest'        the nearest point of an entity
%     'grid'           the points of a grid through the origin, opts.grid mm apart (10)
%   Without opts.from, the point the new line starts at, 'perpendicular' and 'tangent' find
%   nothing. Entities on hidden layers are left out, the contents of blocks are not.
%   s has type, p, d (its distance from the cursor), id (the entity, for an intersection
%   both, [] on the grid) and ref ([id n], the place of the entity as a dimension refers to
%   it, gbd.sketch.entity; [0 0] when it is none); [] when nothing is within tol. A point
%   of the grid counts only when no other is found, 'nearest' only when no other kind but
%   the grid is. Of kinds at the same place the first in the list above is taken.

ORDER = {'endpoint', 'midpoint', 'centre', 'intersection', 'quadrant', 'perpendicular', 'tangent', ...
    'nearest', 'grid'};
s = [];
if nargin < 5
    opts = struct();
end
modes = ORDER(ismember(ORDER, cellstr(modes)));
p = reshape(double(p), 1, []);
if numel(p) ~= 2 || ~all(isfinite(p)) || ~(tol >= 0)
    return
end
S = gbd.sketch.geom.snapPoints(M, setdiff(modes, {'perpendicular', 'tangent', 'nearest', 'grid'}, 'stable'), p, tol);
if any(ismember({'perpendicular', 'tangent', 'nearest'}, modes))
    [P, own] = near(M, p, tol);
    from = pointsOf(opts, 'from', 1);
    id = [M.entities.id];
    if ~isempty(from) && ~isempty(P)
        if any(strcmp(modes, 'perpendicular'))
            add('perpendicular', feet(P, own, from(1, :)));
        end
        if any(strcmp(modes, 'tangent'))
            add('tangent', touches(P, own, from(1, :)));
        end
    end
end
best = pickFrom(S, p, tol, ORDER);
if ~isempty(best)
    s = best;
elseif any(strcmp(modes, 'nearest')) && ~isempty(P)
    [d, ~, q] = gbd.sketch.geom.nearest(P, p);
    [d, k] = min(d);
    if d <= tol
        s = struct('type', 'nearest', 'p', q(k, :), 'd', d, 'id', id(own(k)), 'ref', [0 0]);
    end
end
if isempty(s) && any(strcmp(modes, 'grid'))
    step = numberOf(opts, 'grid', 10);
    if step > 0
        q = round(p / step) * step;
        if norm(q - p) <= tol
            s = struct('type', 'grid', 'p', q, 'd', norm(q - p), 'id', zeros(1, 0), 'ref', [0 0]);
        end
    end
end

    function add(type, X)
    % Rows [x y entity] as snap points of a type.
        for j = 1:size(X, 1)
            S(end + 1) = struct('type', type, 'p', X(j, 1:2), 'id', id(X(j, 3)), 'ref', [0 0]);
        end
    end
end

function s = pickFrom(S, p, tol, ORDER)
% The nearest of the points S, the first of the order where several are one.
s = [];
if isempty(S)
    return
end
d = vecnorm(vertcat(S.p) - p, 2, 2);
least = min(d);
if least > tol
    return
end
k = find(d <= least + 1e-9);
[~, rank] = ismember({S(k).type}, ORDER);
[~, j] = min(rank);
one = S(k(j));
s = struct('type', one.type, 'p', one.p, 'd', d(k(j)), 'id', one.id, 'ref', one.ref);
end

function [P, own] = near(M, p, tol)
% The pieces of the visible entities whose boxes reach to within tol of p.
[P, own] = gbd.sketch.geom.scene(M);
B = gbd.sketch.geom.boxes(P);
k = B(:, 1) <= p(1) + tol & B(:, 3) >= p(1) - tol & B(:, 2) <= p(2) + tol & B(:, 4) >= p(2) - tol;
P = P(k, :);
own = own(k, 1);
end

function X = feet(P, own, from)
% The feet [x y entity] of the perpendiculars from a point that lie on the pieces.
k = P(:, 7) == 0;
u = (P(k, 3:4) - P(k, 1:2)) ./ gbd.sketch.geom.lengths(P(k, :));
q = P(k, 1:2) + sum((from - P(k, 1:2)) .* u, 2) .* u;
X = onPiece(P(k, :), own(k, 1), q);
k = ~k & vecnorm(P(:, 5:6) - from, 2, 2) > 1e-9;
u = (from - P(k, 5:6)) ./ vecnorm(from - P(k, 5:6), 2, 2);
for side = [1 -1]
    X = [X; onPiece(P(k, :), own(k, 1), P(k, 5:6) + side * P(k, 7) .* u)]; %#ok<AGROW>
end
end

function X = touches(P, own, from)
% Where the lines from a point touch the arcs and circles, as rows [x y entity].
X = zeros(0, 3);
d = vecnorm(P(:, 5:6) - from, 2, 2);
k = P(:, 7) > 0 & d > P(:, 7) + 1e-9;
a = atan2d(from(2) - P(k, 6), from(1) - P(k, 5));
w = acosd(P(k, 7) ./ d(k, 1));
for side = [1 -1]
    q = P(k, 5:6) + P(k, 7) .* [cosd(a + side * w), sind(a + side * w)];
    X = [X; onPiece(P(k, :), own(k, 1), q)]; %#ok<AGROW>
end
end

function X = onPiece(P, own, q)
% Those of the points q, one per piece on its line or circle, that lie on the piece.
s = gbd.sketch.geom.place(P, q(:, 1), q(:, 2));
k = s >= -1e-9 & s <= gbd.sketch.geom.lengths(P) + 1e-9;
X = [q(k, :), own(k, 1)];
end
