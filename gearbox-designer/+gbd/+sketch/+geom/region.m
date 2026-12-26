function [g, msg] = region(M, p)
%REGION The closed area of a drawing around a point: what a hatch fills.
%   [g, msg] = gbd.sketch.geom.region(M, p), p [x y], looks at every line, polyline, circle
%   and arc on a visible layer and has the fields p, b, loop, at and from of an entity
%   'hatch' (gbd.sketch.entity): the outline of the smallest area around p first, then the
%   outlines of what lies in it. The entities need not be cut at the corners of the area and
%   may cross each other; ends within TOL of each other meet. msg (gbd.sketch.refusal) says
%   when nothing closed lies around p; g is [] then.
%   g = gbd.sketch.geom.region(M, p) with several points, one to a row, is a cell with the area
%   around each, [] for none.
%
%   The pieces are cut wherever they cross or touch, loose ends are dropped, and the areas
%   between them are walked around, keeping each on the left: at a corner the way goes on
%   along the next piece clockwise. Of pieces that leave a corner in the same direction the
%   one that bends more to the left lies further round.

TOL = 1e-6;                                         % mm, as gbd.sketch.geom.join takes it
msg = gbd.sketch.refusal();
g = [];
[P, own] = gbd.sketch.geom.scene(M);
id = [M.entities.id];
if ~isempty(P)
    [P, own] = edges(P, own, TOL);
end
if ~isempty(P)
    [node, P, own] = nodes(P, own, TOL);
end
several = size(p, 1) > 1;
if isempty(P)
    msg = gbd.sketch.refusal('hatch_open');
    if several
        g = cell(size(p, 1), 1);
    end
    return
end
n = size(P, 1);
H = [P; flipud(gbd.sketch.geom.reversed(P))];       % each piece both ways, row n + k back
from = [node(:, 1); node(:, 2)];
to = [node(:, 2); node(:, 1)];
follows = around(H, from, to);
[face, count] = cycles(follows);
area = zeros(count, 1);
for k = 1:count
    area(k) = gbd.sketch.geom.area(H(face == k, :));
end
part = conncomp(graph(node(:, 1), node(:, 2))).';   % which pieces hang together
part = part(from);
if several
    g = arrayfun(@(k) at(p(k, :)), (1:size(p, 1)).', 'UniformOutput', false);
    return
end
g = at(p);
if isempty(g)
    msg = gbd.sketch.refusal('hatch_open');
end

    function g = at(p)
    % The area around one point.
        g = [];
        best = 0;
        for k = find(area > 1e-9).'
            if (best == 0 || area(k) < area(best)) && within(H(face == k, :), p)
                best = k;
            end
        end
        if best == 0
            return
        end
        outer = H(face == best, :);
        holes = zeros(1, 0);
        for k = find(area < 0).'                            % the outside of each part of the drawing
            row = find(face == k, 1);
            if part(row) ~= part(find(face == best, 1)) && within(outer, middle(H(row, :)))
                holes(end + 1) = k; %#ok<AGROW>
            end
        end
        inside = false(size(holes));                        % a hole in a hole is none of this area
        for i = 1:numel(holes)
            q = middle(H(find(face == holes(i), 1), :));
            for j = holes([1:i - 1, i + 1:end])
                inside(i) = inside(i) || within(H(face == j, :), q);
            end
        end
        loops = [best, holes(~inside)];
        [corner, bulge, loop, ids] = deal(cell(1, numel(loops)));
        for k = 1:numel(loops)
            rows = walk(follows, find(face == loops(k), 1));
            Q = H(rows, :);
            corner{k} = Q(:, 1:2);
            bulge{k} = tand(Q(:, 9) / 4);
            loop{k} = repmat(k, numel(rows), 1);
            ids{k} = reshape(own(mod(rows - 1, n) + 1), [], 1);
        end
        g = struct('p', vertcat(corner{:}), 'b', vertcat(bulge{:}), 'loop', vertcat(loop{:}), ...
            'at', reshape(p, 1, 2), 'from', reshape(unique(id(vertcat(ids{:}))), 1, []));
    end
end

function [Q, own] = edges(P, own, TOL)
% The pieces cut where they cross, touch or run along each other, arcs to a third of a
% circle at most, so that each has two ends and one direction at each of them.
L = gbd.sketch.geom.lengths(P);
C = gbd.sketch.geom.crossings(P, P);
C = C(C(:, 1) ~= C(:, 2), :);
cuts = [C(:, 1), C(:, 3)];
X = [P(:, 1:2); P(:, 3:4)];                         % ends that lie on another piece
B = gbd.sketch.geom.boxes(P);
for k = 1:size(X, 1)
    near = find(B(:, 1) <= X(k, 1) + TOL & B(:, 3) >= X(k, 1) - TOL & B(:, 2) <= X(k, 2) + TOL & B(:, 4) >= X(k, 2) - TOL);
    [d, s] = gbd.sketch.geom.nearest(P(near, :), X(k, :));
    on = d <= TOL;
    cuts = [cuts; near(on), s(on)]; %#ok<AGROW>
end
found = cell(1, size(P, 1));
for k = 1:numel(found)
    n = max(1, ceil(abs(P(k, 9)) / 120));
    s = sort([cuts(cuts(:, 1) == k, 2); L(k) * (0:n).' / n]);
    s = s([true; diff(s) > TOL / 2]);
    if L(k) - s(end) <= TOL / 2 && numel(s) > 1
        s(end) = L(k);
    else
        s(end + 1) = L(k); %#ok<AGROW>
    end
    m = numel(s) - 1;
    found{k} = [gbd.sketch.geom.part(repmat(P(k, :), m, 1), s(1:end - 1), s(2:end)), repmat(own(k), m, 1)];
end
Q = vertcat(found{:});
own = Q(:, 10);
Q = Q(:, 1:9);
end

function [node, P, own] = nodes(P, own, TOL)
% The numbers of the two ends of each piece; pieces with a loose end or drawn twice go.
n = size(P, 1);
[~, ~, node] = uniquetol([P(:, 1:2); P(:, 3:4)], TOL, 'ByRows', true, 'DataScale', 1);
node = reshape(node, n, 2);
key = [sort(node, 2), round(middle(P) / (10 * TOL))];
[~, first] = unique(key, 'rows', 'stable');
keep = false(n, 1);
keep(first) = true;
keep(node(:, 1) == node(:, 2)) = false;
while true
    degree = accumarray(reshape(node(keep, :), [], 1), 1, [max(node(:)), 1]);
    loose = keep & any(reshape(degree(node), n, 2) == 1, 2);
    if ~any(loose)
        break
    end
    keep(loose) = false;
end
P = P(keep, :);
own = own(keep, 1);
[~, ~, node] = unique(node(keep, :));
node = reshape(node, [], 2);
end

function follows = around(H, from, to)
% The piece that follows each when an area is walked around with the area on the left.
n = size(H, 1) / 2;
bend = sign(H(:, 9)) ./ max(H(:, 7), eps) .* (H(:, 7) > 0);
way = atan2d(H(:, 4) - H(:, 2), H(:, 3) - H(:, 1)) - H(:, 9) / 2;     % at the start of a piece
way = mod(way, 360);
follows = zeros(2 * n, 1);
[~, order] = sort(from);
ends = [find(diff(from(order))); 2 * n];
start = 1;
for k = 1:numel(ends)
    out = order(start:ends(k));                     % the pieces that leave one corner
    start = ends(k) + 1;
    [a, i] = sort(way(out));
    out = out(i);
    [~, i] = max(diff([a(end) - 360; a]));          % begin after the widest gap, so that no
    out = out([i:end, 1:i - 1]);                    % direction is split at 0 = 360
    a = mod(a([i:end, 1:i - 1]) - a(i), 360);
    group = cumsum([1; diff(a) > 1e-5]);
    [~, i] = sortrows([group, bend(out)]);
    out = out(i);
    follows(mod(out - 1 + n, 2 * n) + 1) = out([end, 1:end - 1]);
end
assert(all(from(follows) == to), 'gbd:sketch:region', 'A way around an area is broken.');
end

function [face, count] = cycles(follows)
face = zeros(size(follows));
count = 0;
for k = 1:numel(face)
    if face(k) == 0
        count = count + 1;
        face(walk(follows, k)) = count;
    end
end
end

function rows = walk(follows, k)
rows = k;
while follows(rows(end)) ~= k
    rows(end + 1, 1) = follows(rows(end)); %#ok<AGROW>
end
end

function q = middle(P)
L = gbd.sketch.geom.lengths(P);
q = gbd.sketch.geom.part(P, L / 2, L);
q = q(:, 1:2);
end

function tf = within(P, p)
% A point inside a closed path: a ray to the right crosses it an odd number of times.
y = p(2) + 1.2345e-7;                               % a hair beside corners at its height
S = P(P(:, 7) == 0, :);
S = S((S(:, 2) > y) ~= (S(:, 4) > y), :);
x = S(:, 1) + (y - S(:, 2)) ./ (S(:, 4) - S(:, 2)) .* (S(:, 3) - S(:, 1));
C = P(P(:, 7) > 0 & abs(y - P(:, 6)) < P(:, 7), :);
w = sqrt(C(:, 7) .^ 2 - (y - C(:, 6)) .^ 2);
for side = [-1 1]
    q = C(:, 5) + side * w;
    s = gbd.sketch.geom.place(C, q, y + zeros(size(q)));
    x = [x; q(s <= gbd.sketch.geom.lengths(C))]; %#ok<AGROW>
end
tf = mod(nnz(x > p(1)), 2) == 1;
end
