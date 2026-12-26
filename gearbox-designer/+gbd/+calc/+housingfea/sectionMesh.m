function s = sectionMesh(curves, h, thin, n_arc, sides)
%SECTIONMESH Triangles of the half x >= 0 of a plane section that holds a set of curves.
%   s = gbd.calc.housingfea.sectionMesh(curves, h, thin, n_arc) meshes everything the closed convex
%   curves enclose with triangles of the side h [mm]; no triangle crosses a curve. curves is
%   a cell of paths as gbd.cad.hullOutline gives them, each symmetric to the line x = 0 or
%   wholly on one side of it, the most important first: where curves come closer than h/9,
%   or a quarter of the thinnest wall thin [mm] if that is less, the later one gives way by
%   that much. Whole circles about one centre stay apart from the room round a ring that stands
%   free (gbd.cad.plan.ringGap): its bore is that much wider than that of the roller bearing on
%   the same axis, and made one with it the wall round it would be too thick. s has the fields
%     P       Kx2 points [mm]
%     T       Mx3 triangles
%     inside  MxN, whether a triangle lies within curve k
%   Curves become chains of points. Arcs about one centre with radii within 15 % of each
%   other are divided alike, so that thin rings between them get regular triangles. The
%   corners of an arc lie so far outside it that the polygon keeps the area of the arc. A quarter
%   of a circle has at least n_arc sides (default 3).
%   s = gbd.calc.housingfea.sectionMesh(curves, h, thin, n_arc, sides): the lines sides (Kx4, rows [x1 y1 x2 y2]) that
%   curves have stay straight. A point of another curve that lies as close as that moves onto the line. Any other line
%   bends to the point: a rib of 5 mm would get a side up to 1.2 mm out of place. Two rings close together, one that
%   stands free in its bore, keep their points: on one line the edge of one ring would run through a point of the other.
%   Error gbd:calc:housingfea:section when the curves cannot be meshed.

if nargin < 4
    n_arc = 3;
end
if nargin < 5
    sides = zeros(0, 4);
end
tol = min(h / 9, thin / 4);
[P, chains] = settle(curves, h, tol, n_arc, sides);

% ---- the line x = 0, from its lowest to its highest point
on = find(P(:, 1) == 0);
used = unique([chains{:}]);
on = intersect(on, used);
[~, order] = sort(P(on, 2));
on = on(order);
axisLine = on(1);
for k = 2:numel(on)
    gap = P(on(k), 2) - P(on(k - 1), 2);
    n = ceil(gap / h - 0.2);
    y = P(on(k - 1), 2) + (1:n - 1).' * gap / n;
    P = [P; zeros(numel(y), 1), y]; %#ok<AGROW>
    axisLine = [axisLine, size(P, 1) - numel(y) + 1:size(P, 1), on(k)]; %#ok<AGROW>
end
C = edgesOf([chains, {axisLine}]);

% ---- points between the curves, spread evenly
lo = min(P);
hi = max(P);
[gx, gy] = meshgrid(lo(1):h:hi(1) + h, lo(2):h * sqrt(3) / 2:hi(2) + h);
gx(2:2:end, :) = gx(2:2:end, :) + h / 2;
Q = [gx(:), gy(:)];
in = false(size(Q, 1), 1);
for k = find(~cellfun(@isempty, chains))
    in = in | inpolygon(Q(:, 1), Q(:, 2), P(chains{k}, 1), P(chains{k}, 2));
end
Q = Q(in, :);
Q = Q(distance(Q, P, C) > 0.6 * h, :);
keep = unique(C(:));
map = zeros(size(P, 1), 1);
map(keep) = 1:numel(keep);
fixed = P(keep, :);
C = map(C);
free = numel(keep) + (1:size(Q, 1));
Q = [fixed; Q];
for pass = 1:4
    dt = triangulate(Q, C);
    if pass == 4 || isempty(free)
        break
    end
    E = edges(dt);
    n = size(Q, 1);
    A = sparse([E(:, 1); E(:, 2)], [E(:, 2); E(:, 1)], 1, n, n);
    mean4 = (A * Q) ./ sum(A, 2);
    Q(free, :) = mean4(free, :);
end
T = dt.ConnectivityList;
mid = (Q(T(:, 1), :) + Q(T(:, 2), :) + Q(T(:, 3), :)) / 3;
s.P = Q;
s.inside = false(size(T, 1), numel(chains));
for k = 1:numel(chains)
    q = P(chains{k}, :);
    if ~isempty(q)
        s.inside(:, k) = inpolygon(mid(:, 1), mid(:, 2), q(:, 1), q(:, 2));
    end
end
keep = any(s.inside, 2);
s.T = T(keep, :);
s.inside = s.inside(keep, :);
end

function dt = triangulate(Q, C)
state = warning('off', 'MATLAB:delaunayTriangulation:ConsSplitPtWarnId');
restore = onCleanup(@() warning(state));
dt = delaunayTriangulation(Q, C);
if size(dt.Points, 1) ~= size(Q, 1)
    error('gbd:calc:housingfea:section', 'Two curves of the section cross where they should not.');
end
end

% ---------------------------------------------------------------- curves as chains of points

function [P, chains] = settle(curves, h, tol, n_arc, sides)
% The curves as rows of point numbers, with a common point wherever two of them meet.
arcs = zeros(0, 3);
for k = 1:numel(curves)
    for s = curves{k}(strcmp({curves{k}.type}, 'arc'))
        arcs(end + 1, :) = [s.c, norm(s.p(1, :) - s.c)]; %#ok<AGROW>
    end
end
P = zeros(0, 2);
least = gbd.cad.plan.ringGap('qj') - 1e-6;
circle = nan(numel(curves), 3);                   % centre and radius of the whole circles
of = nan(0, 3);                                   % the circle a point comes from
chains = cell(1, numel(curves));
for k = 1:numel(curves)
    q = sampled(curves{k}, arcs, h, n_arc);
    if isscalar(curves{k}) && strcmp(curves{k}.type, 'arc')
        circle(k, :) = [curves{k}.c, norm(curves{k}.p(1, :) - curves{k}.c)];
    end
    chains{k} = size(P, 1) + (1:size(q, 1));
    P = [P; q]; %#ok<AGROW>
    of = [of; repmat(circle(k, :), size(q, 1), 1)]; %#ok<AGROW>
end
P(P(:, 1) < tol, 1) = 0;
twin = false(numel(curves), 1);                   % rings with another one close beside them keep their points
for k = 1:numel(curves)
    twin(k) = any(apart(circle, circle(k, :), least) & abs(circle(:, 3) - circle(k, 3)) < 2 * tol);
end
for pass = 1:25
    % points closer than tol become one, the earlier one
    before = chains;
    count = size(P, 1);
    map = 1:count;
    used = unique([chains{:}]);
    taken = zeros(1, 0);
    for i = used
        d = hypot(P(taken, 1) - P(i, 1), P(taken, 2) - P(i, 2));
        j = find(d < tol & (P(taken, 1) == 0 | P(i, 1) > 0) & ~apart(of(taken, :), of(i, :), least), 1);
        if isempty(j)
            taken(end + 1) = i; %#ok<AGROW>
        else
            map(i) = taken(j);
        end
    end
    for k = find(~cellfun(@isempty, chains))
        c = map(chains{k});
        chains{k} = c([true, diff(c) ~= 0]);
    end
    % a point closer than tol to an edge becomes a point of it, and moves onto a line that stays straight
    used = unique([chains{:}]);
    for q = sides.'
        P = onto(P, q(1:2).', q(3:4).', used(~ismember(of(used, :), circle(twin, :), 'rows')), tol);
    end
    for k = 1:numel(chains)
        chains{k} = withPoints(chains{k}, P, used(~apart(of(used, :), circle(k, :), least)), tol);
    end
    % crossings of two chains
    [P, chains] = crossed(P, chains);
    of(end + 1:size(P, 1), :) = NaN;
    if isequal(before, chains) && size(P, 1) == count
        return
    end
end
error('gbd:calc:housingfea:section', 'The curves of the section cannot be told apart.');
end

function no = apart(circles, c, least)
% Whether the circle c and each of circles have one centre and radii that differ by least or more.
no = hypot(circles(:, 1) - c(1), circles(:, 2) - c(2)) < 1e-6 ...
    & abs(circles(:, 3) - c(3)) >= least;
end

function q = sampled(seg, arcs, h, n_arc)
% The part of a closed path in x >= 0 as points; a path on both sides starts and ends on x = 0.
pieces = cell(1, 0);
for s = seg
    if strcmp(s.type, 'line')
        p = s.p;
        t = [0, 1];
        if p(1, 1) * p(2, 1) < 0
            t = [0, p(1, 1) / (p(1, 1) - p(2, 1)), 1];
        end
        for i = 1:numel(t) - 1
            a = p(1, :) + t(i) * diff(p);
            b = p(1, :) + t(i + 1) * diff(p);
            if a(1) + b(1) > 1e-9 && norm(b - a) > 1e-9
                n = max(1, ceil(norm(b - a) / h - 1e-6));
                pieces{end + 1} = a + (0:n).' / n * (b - a); %#ok<AGROW>
            end
        end
        continue
    end
    v = s.p - s.c;
    R = norm(v(1, :));
    a0 = atan2(v(1, 2), v(1, 1));
    turn = mod(atan2(v(2, 2), v(2, 1)) - a0, 2 * pi);
    if isscalar(seg)
        turn = 2 * pi;                           % a whole circle
    elseif min(turn, 2 * pi - turn) < 1e-9
        continue                                 % an arc of no length
    end
    step = pi / 2 / max(n_arc, ceil(pi / 2 * reference(s.c, R, arcs) / h - 1e-6));
    cut = [];
    if abs(s.c(1)) < R
        z = acos(-s.c(1) / R);
        cut = mod([z, -z] - a0, 2 * pi);
        cut = cut(cut > 1e-9 & cut < turn - 1e-9);
    end
    cut = [0, sort(cut), turn];
    for i = 1:numel(cut) - 1
        w = cut(i + 1) - cut(i);
        if s.c(1) + R * cos(a0 + cut(i) + w / 2) < 0
            continue
        end
        n = max(1, ceil(w / step - 1e-6));
        a = a0 + cut(i) + (0:n).' * w / n;
        r = R * sqrt(w / n / sin(w / n));        % the polygon has the area of the sector
        pieces{end + 1} = s.c + r * [cos(a), sin(a)]; %#ok<AGROW>
    end
end
if isempty(pieces)
    q = zeros(0, 2);
    return
end
first = find(cellfun(@(p) abs(p(1, 1)) < 1e-6, pieces), 1);
if ~isempty(first)
    pieces = pieces([first:end, 1:first - 1]);
end
q = pieces{1};
for i = 2:numel(pieces)
    q = [q; pieces{i}(2:end, :)]; %#ok<AGROW>
end
end

function R = reference(c, R, arcs)
% The largest radius about the centre c that a chain of steps of 15 % leads to from R.
r = sort(arcs(hypot(arcs(:, 1) - c(1), arcs(:, 2) - c(2)) < 1e-6, 3));
for x = r.'
    if x > R && x <= R / 0.85
        R = x;
    end
end
end

function P = onto(P, a, b, used, tol)
% The points used that lie closer than tol to the line from a to b, moved onto it. Those on the line x = 0 stay there.
v = b - a;
w = P(used, :) - a;
t = w * v.' / (v * v.');
d = vecnorm(w - t * v, 2, 2);
hit = d < tol & d > 1e-9 & t > 0 & t < 1 & P(used, 1) > 0;
P(used(hit), :) = a + t(hit) * v;
end

function c = withPoints(c, P, used, tol)
% The chain c with the points of used that lie on its edges.
if numel(c) < 2
    return
end
out = c(1);
for i = 1:numel(c) - 1
    a = P(c(i), :);
    v = P(c(i + 1), :) - a;
    L = norm(v);
    w = P(used, :) - a;
    t = w * v.' / L^2;
    d = abs(w * [-v(2); v(1)]) / L;
    hit = find(d < tol & t > 0 & t < 1 & used(:) ~= c(i) & used(:) ~= c(i + 1) & ~ismember(used(:), c));
    [~, order] = sort(t(hit));
    out = [out, reshape(used(hit(order)), 1, []), c(i + 1)]; %#ok<AGROW>
end
c = out;
end

function [P, chains] = crossed(P, chains)
% A new point where edges of two chains cross; one per edge and call.
E = zeros(0, 4);                                  % chain, place, ends
for k = 1:numel(chains)
    c = chains{k}(:);
    n = numel(c) - 1;
    E = [E; repmat(k, n, 1), (1:n).', c(1:end - 1), c(2:end)]; %#ok<AGROW>
end
add = zeros(0, 3);
busy = false(size(E, 1), 1);
x = reshape(P(E(:, 3:4), 1), [], 2);                 % the box of each edge: only edges whose boxes meet can cross
y = reshape(P(E(:, 3:4), 2), [], 2);
box = [min(x, [], 2) - 1e-6, max(x, [], 2) + 1e-6, min(y, [], 2) - 1e-6, max(y, [], 2) + 1e-6];
for i = 1:size(E, 1)
    if busy(i)
        continue
    end
    j = find(box(:, 1) <= box(i, 2) & box(:, 2) >= box(i, 1) & box(:, 3) <= box(i, 4) & box(:, 4) >= box(i, 3));
    j = j(E(j, 1) > E(i, 1) & ~busy(j) & ~any(E(j, 3:4) == E(i, 3) | E(j, 3:4) == E(i, 4), 2));
    if isempty(j)
        continue
    end
    a = P(E(i, 3), :);
    u = P(E(i, 4), :) - a;
    b = P(E(j, 3), :);
    v = P(E(j, 4), :) - b;
    D = u(1) * v(:, 2) - u(2) * v(:, 1);
    w = b - a;
    t = (w(:, 1) .* v(:, 2) - w(:, 2) .* v(:, 1)) ./ D;
    r = (w(:, 1) * u(2) - w(:, 2) * u(1)) ./ D;
    m = find(t > 0 & t < 1 & r > 0 & r < 1, 1);
    if ~isempty(m)
        P(end + 1, :) = a + t(m) * u; %#ok<AGROW>
        busy([i, j(m)]) = true;
        add = [add; E(i, 1:2), size(P, 1); E(j(m), 1:2), size(P, 1)]; %#ok<AGROW>
    end
end
add = sortrows(add, [1 -2]);
for q = add.'
    c = chains{q(1)};
    chains{q(1)} = [c(1:q(2)), q(3), c(q(2) + 1:end)];
end
end

function C = edgesOf(chains)
C = zeros(0, 2);
for k = 1:numel(chains)
    c = chains{k}(:);
    C = [C; c(1:end - 1), c(2:end)]; %#ok<AGROW>
end
C = unique(sort(C(C(:, 1) ~= C(:, 2), :), 2), 'rows');
end

function d = distance(Q, P, C)
% The distance of the points Q from the nearest edge C.
d = inf(size(Q, 1), 1);
for k = 1:size(C, 1)
    a = P(C(k, 1), :);
    v = P(C(k, 2), :) - a;
    w = Q - a;
    t = min(max(w * v.' / (v * v.'), 0), 1);
    d = min(d, hypot(w(:, 1) - t * v(1), w(:, 2) - t * v(2)));
end
end
