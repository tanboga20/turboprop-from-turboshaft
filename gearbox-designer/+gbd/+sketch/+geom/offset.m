function [M, msg, made] = offset(M, a)
%OFFSET A parallel curve beside a line, polyline, arc or circle.
%   [M, msg, made] = gbd.sketch.geom.offset(M, a), M a drawing (gbd.sketch.empty):
%     a.id        the entity; it stays
%     a.at        a point [x y] on the side the new curve goes to
%     a.distance  the distance [mm]; when left out, the curve goes through a.at
%   made are the ids of the new entities, on the layer of the old one: a polyline may give
%   several, or fall apart. Straight pieces of a polyline meet in a corner on its outer
%   side, an arc and its neighbour with an arc about their corner, as does a narrow place. What would lie nearer to
%   the old curve than the distance is left out. msg (gbd.sketch.refusal) says why nothing
%   was done: a point on the curve itself, or a distance at which nothing is left.

made = zeros(1, 0);
[k, P, closed, ~, i, msg] = pathAt(M, a);
if ~isempty(msg)
    return
end
SAME = 1e-9;
at = pointsOf(a, 'at', 1);
[d, on, q] = gbd.sketch.geom.nearest(P, at(1, :));
gap = d(i);
d = numberOf(a, 'distance', gap);
if gap <= SAME
    msg = gbd.sketch.refusal('offset_side');
    return
elseif ~(d > SAME)
    msg = gbd.sketch.refusal('distance');
    return
end
t = heading(P(i, :), on(i));
L = gbd.sketch.geom.lengths(P);
K = size(P, 1);
if on(i) >= L(i) - SAME && (i < K || closed)        % at a corner: the mean of its directions
    t = t + heading(P(mod(i, K) + 1, :), 0);
elseif on(i) <= SAME && (i > 1 || closed) && K > 1
    j = mod(i - 2, K) + 1;
    t = t + heading(P(j, :), L(j));
end
side = sign(t(1) * (at(1, 2) - q(i, 2)) - t(2) * (at(1, 1) - q(i, 1)));
if side == 0
    msg = gbd.sketch.refusal('offset_side');
    return
end

if K == 1
    C = struct('P', moved(P, side * d), 'closed', closed);
    if isempty(C.P)
        C = C([]);
    end
else
    C = parallel(P, closed, side, d);
end
if isempty(C)
    msg = gbd.sketch.refusal('offset_vanishes');
    return
end
e = M.entities(k);
type = e.type;
E = M.entities([]);
for j = 1:numel(C)
    [e.type, e.geom] = gbd.sketch.geom.toGeom(C(j).P, C(j).closed, type);
    [f, bad] = gbd.sketch.geom.checked(e);
    if isempty(bad)
        E(end + 1) = f; %#ok<AGROW>
    end
end
[M, made] = gbd.sketch.geom.put(M, E);
end

function t = heading(P, s)
% The direction [x y] of a piece at the place s.
if P(7) == 0
    t = (P(3:4) - P(1:2)) / norm(P(3:4) - P(1:2));
else
    a = P(8) + sign(P(9)) * (s / P(7) * (180 / pi) + 90);
    t = [cosd(a), sind(a)];
end
end

function Q = moved(P, d)
% Each piece at the distance d to its left; an arc that shrinks to nothing is left out.
Q = P;
k = P(:, 7) == 0;
u = (P(k, 3:4) - P(k, 1:2)) ./ gbd.sketch.geom.lengths(P(k, :));
n = d * [-u(:, 2), u(:, 1)];
Q(k, 1:4) = P(k, 1:4) + [n, n];
k = ~k;
r = P(k, 7) - sign(P(k, 9)) * d;
a0 = P(k, 8);
a1 = P(k, 8) + P(k, 9);
Q(k, 1:4) = P(k, [5 6 5 6]) + r .* [cosd(a0), sind(a0), cosd(a1), sind(a1)];
Q(k, 7) = r;
Q(Q(:, 7) < 0 | (P(:, 7) > 0 & Q(:, 7) <= 1e-9), :) = [];
end

function C = parallel(P, closed, side, d)
% The parallel curve of a path of several pieces: every piece moved over, the gaps at its
% outer corners filled with arcs, all of it cut where it crosses itself or comes nearer to
% the path than d, and the stretches that lie at the distance d put together again. An arc
% that is left whole between two straight pieces gives way to their corner.
SAME = 1e-9;
NEAR = 1e-7;
K = size(P, 1);
L = gbd.sketch.geom.lengths(P);
raw = cell(K, 1);
for i = 1:K
    raw{i} = moved(P(i, :), side * d);
end
fill = zeros(0, 9);
for i = 1:K - ~closed
    j = mod(i, K) + 1;
    t = heading(P(i, :), L(i));
    u = heading(P(j, :), 0);
    turn = atan2d(t(1) * u(2) - t(2) * u(1), t * u.');
    v = P(i, 3:4);
    if side * turn > -1e-7 && abs(turn) < 180 - 1e-7       % smooth, or the inner side
        [raw{i}, raw{j}] = met(raw{i}, raw{j}, v);
    else                                            % the outer side: an arc about the corner
        turn = -side * abs(turn);
        a = atan2d(side * t(1), -side * t(2));
        fill(end + 1, :) = [v + d * [cosd(a), sind(a)], v + d * [cosd(a + turn), sind(a + turn)], ...
            v, d, a, turn]; %#ok<AGROW>
    end
end
raw = [vertcat(raw{:}); fill];
if isempty(raw)
    C = [];
    return
end

corners = [P(:, 1:2); P(end, 3:4)];                 % where the distance can pass through d
n = size(corners, 1);
round1 = [corners + [d 0], corners + [d 0], corners, repmat([d 0 360], n, 1)];
cutters = [raw; moved(P, -side * d); round1];
X = gbd.sketch.geom.crossings(raw, cutters);
X(X(:, 1) == X(:, 2), :) = [];
Lr = gbd.sketch.geom.lengths(raw);
kept = cell(size(raw, 1), 1);
for i = 1:numel(kept)
    s = sort([0; min(max(X(X(:, 1) == i, 3), 0), Lr(i)); Lr(i)]);
    s(diff([-Inf; s]) <= SAME) = [];
    s(end) = Lr(i);
    if numel(s) < 2
        continue
    end
    Q = gbd.sketch.geom.part(repmat(raw(i, :), numel(s) - 1, 1), s(1:end - 1), s(2:end));
    middle = gbd.sketch.geom.part(Q, gbd.sketch.geom.lengths(Q) / 2, gbd.sketch.geom.lengths(Q));
    ok = false(size(Q, 1), 1);
    for j = 1:numel(ok)
        ok(j) = min(gbd.sketch.geom.nearest(P, middle(j, 1:2))) >= d - NEAR;
    end
    kept{i} = Q(ok, :);
end
kept = vertcat(kept{:});
C = gbd.sketch.geom.chain(kept, NEAR, false);
flat = false(1, numel(C));
for j = 1:numel(C)
    C(j).P = mitred(joined(C(j).P, C(j).closed), C(j).closed, P, d);
    long = sum(gbd.sketch.geom.lengths(C(j).P));
    flat(j) = long <= 1e-6 || (closed && ~C(j).closed) ...
        || (C(j).closed && abs(gbd.sketch.geom.area(C(j).P)) <= 1e-6 * long);
end
C(flat) = [];
end

function [A, B] = met(A, B, v)
% Two moved pieces that cross beside their corner v, each up to the crossing.
if isempty(A) || isempty(B)
    return
end
[x, y, sa, sb] = gbd.sketch.geom.meet(A, B);
La = gbd.sketch.geom.lengths(A);
Lb = gbd.sketch.geom.lengths(B);
far = hypot(x - v(1), y - v(2));
far(~(sa > 1e-9 & sa <= La & sb >= 0 & sb < Lb - 1e-9)) = Inf;
[least, k] = min(far);
if ~isinf(least)
    A = gbd.sketch.geom.part(A, 0, sa(k));
    B = gbd.sketch.geom.part(B, sb(k), Lb);
    A(3:4) = [x(k), y(k)];
    B(1:2) = [x(k), y(k)];
end
end

function Q = mitred(Q, closed, P, d)
% Straight neighbours of a whole arc about a corner of the path P lengthened to their own
% corner, unless that comes nearer to the path than d.
n = size(Q, 1);
gone = false(n, 1);
L = gbd.sketch.geom.lengths(Q);
for k = find(abs(Q(:, 7) - d) <= 1e-9 & abs(Q(:, 9)) < 180 - 1e-6).'
    i = mod(k - 2, n) + 1;
    j = mod(k, n) + 1;
    c = Q(k, 5:6);
    if (~closed && (k == 1 || k == n)) || n < 3 || Q(i, 7) > 0 || Q(j, 7) > 0 ...
            || min(vecnorm([P(:, 1:2); P(end, 3:4)] - c, 2, 2)) > 1e-9 ...
            || norm(heading(Q(i, :), L(i)) - heading(Q(k, :), 0)) > 1e-6 ...
            || norm(heading(Q(j, :), 0) - heading(Q(k, :), L(k))) > 1e-6
        continue
    end
    a = (Q(k, 1:2) - c) / d;
    b = (Q(k, 3:4) - c) / d;
    tip = c + d * (a + b) / (1 + a * b.');
    test = [tip; (tip + Q(k, 1:2)) / 2; (tip + Q(k, 3:4)) / 2];
    if all(arrayfun(@(m) min(gbd.sketch.geom.nearest(P, test(m, :))), 1:3) >= d - 1e-7)
        Q(i, 3:4) = tip;
        Q(j, 1:2) = tip;
        gone(k) = true;
    end
end
Q(gone, :) = [];
end

function P = joined(P, closed)
% Neighbouring stretches of one line or circle as one piece again, over the start too.
k = 1;
while k < size(P, 1) + (closed && size(P, 1) > 2)
    after = mod(k, size(P, 1)) + 1;
    a = P(k, :);
    b = P(after, :);
    if a(7) == 0 && b(7) == 0
        d = a(3:4) - a(1:2);
        e = b(3:4) - b(1:2);
        same = abs(d(1) * e(2) - d(2) * e(1)) <= 1e-9 * norm(d) * norm(e) && d * e.' > 0;
        one = [a(1:2), b(3:4), a(5:9)];
    else
        same = a(7) > 0 && b(7) > 0 && norm(a(5:7) - b(5:7)) <= 1e-9 && sign(a(9)) == sign(b(9)) ...
            && abs(a(9) + b(9)) <= 360;
        one = [a(1:2), b(3:4), a(5:8), a(9) + b(9)];
    end
    if same
        P(k, :) = one;
        P(after, :) = [];
        k = min(k, size(P, 1));
    else
        k = k + 1;
    end
end
end
