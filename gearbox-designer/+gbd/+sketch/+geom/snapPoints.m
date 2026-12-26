function S = snapPoints(M, modes, p, tol)
%SNAPPOINTS The snap points of a drawing that do not depend on the cursor.
%   S = gbd.sketch.geom.snapPoints(M, modes), modes a cellstr of 'endpoint', 'midpoint',
%   'centre', 'intersection' and 'quadrant' (gbd.sketch.geom.snap), is a 1xK struct array
%   with the fields type, p [x y], id (the entity; two at an intersection) and ref ([id n],
%   the place of the entity as a dimension refers to it; [0 0] when it is none). A canvas
%   keeps them, so that it need not ask while the cursor moves.
%   S = gbd.sketch.geom.snapPoints(M, modes, p, tol) has only those within tol of p.

modes = cellstr(modes);
S = reshape(struct('type', {}, 'p', {}, 'id', {}, 'ref', {}), 1, 0);
rows = gbd.sketch.geom.shown(M);
id = [M.entities.id];
[P, own, nr] = gbd.sketch.geom.scene(M, rows);
close1 = nargin > 2;
if close1 && ~isempty(P)                            % only what can be near the cursor
    B = gbd.sketch.geom.boxes(P);
    round1 = P(:, 7) > 0;                           % the centre may lie outside the box
    B(round1, :) = [min(B(round1, 1:2), P(round1, 5:6)), max(B(round1, 3:4), P(round1, 5:6))];
    k = B(:, 1) <= p(1) + tol & B(:, 3) >= p(1) - tol & B(:, 2) <= p(2) + tol & B(:, 4) >= p(2) - tol;
    P = P(k, :);
    own = own(k, 1);
    nr = nr(k, 1);
end
type = {M.entities.type};
whole = P(:, 7) > 0 & abs(P(:, 9)) >= 360;
at = {};
if any(strcmp(modes, 'endpoint'))
    k = reshape(find(~whole), [], 1);               % find of a single false is 0x0
    single = nr(k) > 0;                             % inside a block a place has no number
    X = [P(k, 1:2), own(k), nr(k); P(k, 3:4), own(k), (nr(k) + 1) .* single];
    closing = false(size(k));                       % the last piece of a closed polyline
    for j = find(reshape(strcmp(type(own(k)), 'polyline'), [], 1) & single).'
        g = M.entities(own(k(j))).geom;
        closing(j) = g.closed && nr(k(j)) == size(g.p, 1);
    end
    X([false(numel(k), 1); closing], 4) = 1;
    X = unique(X, 'rows', 'stable');
    dots = rows(strcmp(type(rows), 'point')).';
    for j = dots.'
        X(end + 1, :) = [M.entities(j).geom.p, j, 1]; %#ok<AGROW>
    end
    at(end + 1, :) = {'endpoint', X};
end
if any(strcmp(modes, 'midpoint'))
    k = ~whole;
    L = gbd.sketch.geom.lengths(P(k, :));
    Q = gbd.sketch.geom.part(P(k, :), L / 2, L);
    at(end + 1, :) = {'midpoint', [Q(:, 1:2), own(k, 1), zeros(nnz(k), 1)]};
end
if any(strcmp(modes, 'centre'))
    k = P(:, 7) > 0;
    n = nr(k, 1);
    n(~strcmp(type(own(k)), 'polyline')) = 0;
    n(nr(k, 1) == 0) = NaN;
    at(end + 1, :) = {'centre', [P(k, 5:6), own(k, 1), -n]};
end
if any(strcmp(modes, 'quadrant'))
    X = zeros(0, 4);
    for a = 0:90:270
        k = reshape(find(P(:, 7) > 0), [], 1);
        q = P(k, 5:6) + P(k, 7) .* [cosd(a), sind(a)];
        on = gbd.sketch.geom.place(P(k, :), q(:, 1), q(:, 2)) <= gbd.sketch.geom.lengths(P(k, :)) + 1e-9;
        X = [X; q(on, :), own(k(on, 1), 1), zeros(nnz(on), 1)]; %#ok<AGROW>
    end
    at(end + 1, :) = {'quadrant', X};
end
for j = 1:size(at, 1)
    S = [S, listed(at{j, 1}, at{j, 2})]; %#ok<AGROW>
end
if any(strcmp(modes, 'intersection'))
    C = gbd.sketch.geom.crossings(P, P);
    C = C(C(:, 1) < C(:, 2), :);
    same = own(C(:, 1)) == own(C(:, 2)) & nr(C(:, 1)) > 0;      % not the corners of a polyline
    L = gbd.sketch.geom.lengths(P);
    atEnd = @(s, k) s <= 1e-9 | s >= L(k) - 1e-9;
    C(same & atEnd(C(:, 3), C(:, 1)) & atEnd(C(:, 4), C(:, 2)), :) = [];
    if close1
        C(vecnorm(C(:, 5:6) - p, 2, 2) > tol, :) = [];
    end
    n = size(C, 1);
    if n > 0
        ids = reshape(id([own(C(:, 1)), own(C(:, 2))]), n, 2);
        S = [S, reshape(struct('type', 'intersection', 'p', num2cell(C(:, 5:6), 2), ...
            'id', num2cell(ids, 2), 'ref', [0 0]), 1, [])];
    end
end

    function T = listed(kind, X)
    % Rows [x y entity n] as snap points of a kind.
        if close1
            X(vecnorm(X(:, 1:2) - p, 2, 2) > tol, :) = [];
        end
        T = S([]);
        if isempty(X)
            return
        end
        of = reshape(id(X(:, 3)), [], 1);
        ref = [of, X(:, 4)];
        none = isnan(ref(:, 2)) | (ref(:, 2) == 0 & ~strcmp(kind, 'centre'));
        ref(none, :) = 0;
        T = reshape(struct('type', kind, 'p', num2cell(X(:, 1:2), 2), 'id', num2cell(of), ...
            'ref', num2cell(ref, 2)), 1, []);
    end
end
