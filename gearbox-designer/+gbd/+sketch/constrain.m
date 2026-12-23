function [M, msg, made] = constrain(M, op, a)
%CONSTRAIN Tie entities to each other, or let a dimension set what it measures.
%   [M, msg, made] = gbd.sketch.constrain(M, op, a), M a drawing (gbd.sketch.empty):
%     'constrain'    a new constraint of the type a.type between the places a.refs; made is
%                    its id, and the entities are moved until every constraint holds
%       'coincident'                  two places are one point
%       'on'                          a place lies on a piece (its line or circle)
%       'horizontal', 'vertical'      a straight piece, or two places beside or above each
%                                     other
%       'parallel', 'perpendicular'   two straight pieces
%       'tangent'                     a straight and a round piece, or two round ones
%       'equal'                       two straight pieces as long, two round ones of a radius
%       'concentric'                  two round pieces
%       'fixed'                       an entity that does not move and cannot be changed
%       'auto'                        what the entities a.ids show already: ends that meet
%                                     within 1e-6 mm, horizontal and vertical lines, smooth
%                                     joints and common centres; nothing moves
%     'unconstrain'  the constraints a.ids are taken away; the id of an entity stands for all
%                    the constraints of the entity
%     'drive'        the dimension a.id gets the value a.value [mm, deg] and keeps it: the
%                    entities it measures change; an empty a.value sets it free
%   A row of a.refs is [id n]: n a place (gbd.sketch.geom.featureAt) or a piece
%   (gbd.sketch.geom.pieces, 1 for a line, an arc and a circle). Instead of a.refs, a.ids
%   and a.at will do: the entities and the points [x y] clicked on them, one to a row; the
%   nearest place or piece is taken. For two entities the first gives way less.
%   msg (gbd.sketch.refusal) says why nothing was done, for example when the constraints
%   contradict each other. The constraints of a drawing: M.constraints, id, type and refs.

made = zeros(1, 0);
msg = gbd.sketch.refusal();
switch op
    case 'constrain'
        if strcmp(a.type, 'auto')
            [M, msg, made] = automatic(M, a);
            return
        end
        [refs, msg] = refsOf(M, a);
        if isempty(msg)
            msg = gbd.sketch.fits(M, a.type, refs);
        end
        if ~isempty(msg)
            return
        end
        [N, made] = tied(M, a.type, refs);
        if isempty(made)
            msg = gbd.sketch.refusal('constraint_exists');
            return
        end
        heavy = refs(1, :);
        if size(refs, 1) == 1 || refs(1, 1) == refs(2, 1)
            heavy = zeros(0, 2);
        else
            heavy(2) = 0;
        end
        [N, ok] = gbd.sketch.geom.solve(N, refs(:, 1).', heavy);
    case 'unconstrain'
        C = M.constraints;
        gone = false(size(C));
        if isfield(a, 'ids') && isnumeric(a.ids)    % no entity has the id of a constraint
            gone = arrayfun(@(c) any(ismember([c.id; c.refs(:, 1)], a.ids)), C);
        end
        if ~any(gone)
            msg = gbd.sketch.refusal('constraint_none');
            return
        end
        M.constraints = C(~gone);
        return
    case 'drive'
        [N, msg, ref] = driven(M, a);
        if ~isempty(msg) || isempty(ref)
            if isempty(msg)
                M = N;
            end
            return
        end
        [N, ok] = gbd.sketch.geom.solve(N, unique(ref(:, 1)).', ref(1, :));
end
if ~ok
    made = zeros(1, 0);
    msg = gbd.sketch.refusal('constraint_conflict');
    return
end
M = N;
end

function [M, id] = tied(M, type, refs)
% A constraint added; id is [] when there is one like it already.
id = zeros(1, 0);
for c = M.constraints
    if strcmp(c.type, type) && (isequal(c.refs, refs) || isequal(c.refs, flipud(refs)))
        return
    end
end
id = M.next;
M.constraints(end + 1) = struct('id', id, 'type', type, 'refs', refs);
M.next = id + 1;
end

function [refs, msg] = refsOf(M, a)
% The places or pieces a constraint is between, from a.refs or from what was clicked.
msg = gbd.sketch.refusal();
refs = [];
if isfield(a, 'refs')
    refs = a.refs;
    if isnumeric(refs) && numel(refs) == 2
        refs = reshape(refs, 1, 2);
    end
    if ~isnumeric(refs) || size(refs, 2) ~= 2 || isempty(refs) || ~all(isfinite(refs(:)))
        msg = gbd.sketch.refusal('select');
        refs = [];
    end
    refs = double(refs);
    return
end
if ~isfield(a, 'ids') || ~isnumeric(a.ids) || isempty(a.ids)
    msg = gbd.sketch.refusal('select');
    return
end
ids = double(a.ids(:));
at = NaN(numel(ids), 2);
if isfield(a, 'at') && isnumeric(a.at) && isequal(size(a.at), size(at))
    at = double(a.at);
end
refs = [ids, ones(size(ids))];
for k = 1:numel(ids)
    e = M.entities([M.entities.id] == ids(k));
    if isempty(e)
        msg = gbd.sketch.refusal('gone');
        return
    end
    P = gbd.sketch.geom.pieces(e.type, e.geom);
    if any(isnan(at(k, :)))
        continue
    elseif strcmp(a.type, 'coincident') || (strcmp(a.type, 'on') && k == 1) ...
            || (any(strcmp(a.type, {'horizontal', 'vertical'})) && numel(ids) == 2)
        S = placesOf(e);
        [~, j] = min(vecnorm(S(:, 2:3) - at(k, :), 2, 2));
        refs(k, 2) = S(j, 1);
    elseif ~isempty(P)
        [~, refs(k, 2)] = min(gbd.sketch.geom.nearest(P, at(k, :)));
    end
end
end

function S = placesOf(e)
% The numbered places of an entity, rows [n x y].
S = zeros(0, 3);
K = size(e.geom.p, 1);
for n = [1:max(K, 2), 0, -(1:K)]
    q = gbd.sketch.geom.featureAt(e, n);
    if ~isempty(q)
        S(end + 1, :) = [n, q]; %#ok<AGROW>
    end
end
end

function [M, msg, ref] = driven(M, a)
% The dimension a.id with the value it is to have; ref the places it measures, [] when it
% is set free.
ref = [];
id = [];
if isfield(a, 'id')
    id = a.id;
elseif isfield(a, 'ids')
    id = a.ids;
end
[k, msg] = gbd.sketch.geom.editable(M, id);
if ~isempty(msg)
    return
end
if numel(k) ~= 1 || ~strcmp(M.entities(k).type, 'dim')
    msg = gbd.sketch.refusal('drive_dimension');
    return
end
e = M.entities(k);
value = [];
if isfield(a, 'value')
    value = a.value;
end
if isempty(value)
    M.entities(k).props.driving = false;
    M.entities(k).props.target = NaN;
    return
end
angle = strcmp(e.props.kind, 'angle');
if ~isnumeric(value) || ~isscalar(value) || ~isreal(value) || ~(value > 1e-6) || value > 1e6 || (angle && value >= 360)
    msg = gbd.sketch.refusal('drive_value');
    return
end
ref = e.geom.ref(1 + angle:end, :);
if angle
    ref(:, 2) = 0;                                  % the whole first leg gives way less
end
if ~all(ref(:, 1))
    ref = [];
    msg = gbd.sketch.refusal('drive_free');
    return
end
M.entities(k).props.driving = true;
M.entities(k).props.target = double(value);
M.entities(k).props.text = '';
end

function [M, msg, made] = automatic(M, a)
% The constraints that the entities a.ids fulfil already.
NEAR = 1e-6;
made = zeros(1, 0);
ids = [];
if isfield(a, 'ids')
    ids = a.ids;
end
[rows, msg] = gbd.sketch.geom.editable(M, ids);
if ~isempty(msg)
    return
end
X = zeros(0, 4);                                    % ends: x y id n
R = zeros(0, 5);                                    % arcs and circles: x y r id n
new = cell(0, 2);
for i = rows
    e = M.entities(i);
    [P, ~] = gbd.sketch.geom.pieces(e.type, e.geom);
    n = size(P, 1);
    if any(strcmp(e.type, {'line', 'arc'}))
        X = [X; P(1, 1:2), e.id, 1; P(1, 3:4), e.id, 2]; %#ok<AGROW>
    elseif strcmp(e.type, 'polyline')
        X = [X; e.geom.p, repmat(e.id, size(e.geom.p, 1), 1), (1:size(e.geom.p, 1)).']; %#ok<AGROW>
    elseif strcmp(e.type, 'point')
        X = [X; e.geom.p, e.id, 1]; %#ok<AGROW>
    end
    for k = 1:n
        if P(k, 7) > 0
            R = [R; P(k, 5:7), e.id, k]; %#ok<AGROW>
        elseif abs(P(k, 4) - P(k, 2)) <= NEAR
            new(end + 1, :) = {'horizontal', [e.id k]}; %#ok<AGROW>
        elseif abs(P(k, 3) - P(k, 1)) <= NEAR
            new(end + 1, :) = {'vertical', [e.id k]}; %#ok<AGROW>
        end
    end
end
if size(X, 1) > 1
    [~, ~, group] = uniquetol(X(:, 1:2), NEAR, 'ByRows', true, 'DataScale', 1);
    [group, order] = sort(group);
    X = X(order, :);
    first = 1;
    for k = 2:size(X, 1)
        if group(k) ~= group(first)
            first = k;
        elseif X(k, 3) ~= X(first, 3)
            new(end + 1, :) = {'coincident', [X(first, 3:4); X(k, 3:4)]}; %#ok<AGROW>
            new = [new; smooth(M, X(first, :), X(k, :))]; %#ok<AGROW>
        end
    end
end
for k = 2:size(R, 1)
    j = find(vecnorm(R(1:k - 1, 1:2) - R(k, 1:2), 2, 2) <= NEAR & R(1:k - 1, 4) ~= R(k, 4), 1);
    if ~isempty(j)
        new(end + 1, :) = {'concentric', [R(j, 4:5); R(k, 4:5)]}; %#ok<AGROW>
    end
end
N = M;
for k = 1:size(new, 1)
    [N, id] = tied(N, new{k, :});
    made = [made, id]; %#ok<AGROW>
end
if isempty(made)
    msg = gbd.sketch.refusal('constraint_auto');
    return
end
[N, ok] = gbd.sketch.geom.solve(N, [M.entities(rows).id], zeros(0, 2));    % the last 1e-6 mm
if ok
    M = N;
else
    made = zeros(1, 0);
    msg = gbd.sketch.refusal('constraint_conflict');
end
end

function new = smooth(M, a, b)
% A tangent constraint where two ends meet without a corner and one of them is of an arc.
new = cell(0, 2);
at = [a; b];
t = zeros(2);
ref = zeros(2);
round1 = [false false];
for k = 1:2
    e = M.entities([M.entities.id] == at(k, 3));
    [P, closed] = gbd.sketch.geom.pieces(e.type, e.geom);
    n = at(k, 4);
    if strcmp(e.type, 'point') || (strcmp(e.type, 'polyline') && (closed || (n > 1 && n <= size(P, 1))))
        return
    end
    start = n == 1;
    i = n - ~start;
    ref(k, :) = [e.id, i];
    round1(k) = P(i, 7) > 0;
    t(k, :) = P(i, 3:4) - P(i, 1:2);
    if round1(k)
        s = P(i, 8) + ~start * P(i, 9);
        t(k, :) = [-sind(s), cosd(s)];
    end
    t(k, :) = t(k, :) / norm(t(k, :));
end
if any(round1) && abs(t(1, 1) * t(2, 2) - t(1, 2) * t(2, 1)) <= 1e-6
    new = {'tangent', ref};
end
end
