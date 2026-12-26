function [M, msg, made] = corner(M, a, kind)
%CORNER Round a corner or cut it off: the common part of fillet and chamfer.
%   [M, msg, made] = gbd.sketch.geom.corner(M, a, kind), kind 'fillet' or 'chamfer', the
%   arguments and results as gbd.sketch.geom.fillet and gbd.sketch.geom.chamfer give them.

made = zeros(1, 0);
no = @gbd.sketch.refusal;
if ~isfield(a, 'ids') || ~isnumeric(a.ids)
    a.ids = [];
end
ids = unique(double(a.ids(:)).', 'stable');
[~, msg] = gbd.sketch.geom.editable(M, ids);
at = pointsOf(a, 'at', 1);
size1 = sizesOf(a, kind);
if ~isempty(msg)
    return
elseif numel(ids) > 2 || isempty(at) || (numel(ids) == 2 && size(at, 1) ~= 2)
    msg = no('two');
    return
elseif isempty(size1)
    msg = no('size');
    return
end
[~, rows] = ismember(ids, [M.entities.id]);
path = struct('P', {}, 'closed', {}, 'i', {});
for k = 1:numel(rows)
    e = M.entities(rows(k));
    if strcmp(e.type, 'block')
        msg = no('block_first');
        return
    end
    [P, closed] = gbd.sketch.geom.pieces(e.type, e.geom);
    if isempty(P)
        msg = no('curve_only');
        return
    end
    [~, i] = min(gbd.sketch.geom.nearest(P, at(k, :)));
    path(k) = struct('P', P, 'closed', closed, 'i', i);
end

if isscalar(rows)                                   % a corner of one polyline
    [i, j, click, msg] = cornerOf(path, at);
    if ~isempty(msg)
        return
    end
    P = path.P;
    S = joint(P(i, :), P(j, :), click, size1, kind, false);
    if ~strcmp(S.state, 'ok')
        msg = no(S.state, S.limit{:});
        return
    end
    A = gbd.sketch.geom.part(P(i, :), 0, S.s(1));
    B = gbd.sketch.geom.part(P(j, :), S.s(2), gbd.sketch.geom.lengths(P(j, :)));
    A(3:4) = S.t(1, :);
    B(1:2) = S.t(2, :);
    P([i j], :) = [A; B];
    used = false(size(P, 1), 1);                    % a piece the new one uses up goes
    used([i j]) = [S.s(1) <= 1e-9, S.s(2) >= sum(gbd.sketch.geom.lengths(path.P(j, :))) - 1e-9];
    new = [P(1:i, :); S.bridge; P(i + 1:end, :)];
    drop = [used(1:i); false; used(i + 1:end)];
    e = M.entities(rows);
    [e.type, e.geom] = gbd.sketch.geom.toGeom(new(~drop, :), path.closed, 'polyline');
    [e, msg] = gbd.sketch.geom.checked(e);
    if isempty(msg)
        M.entities(rows) = e;
    end
    return
end

E = [path(1).P(path(1).i, :); path(2).P(path(2).i, :)];
S = joint(E(1, :), E(2, :), at, size1, kind, true);
if ~strcmp(S.state, 'ok')
    msg = no(S.state, S.limit{:});
    return
end
if ~(isfield(a, 'trim') && isscalar(a.trim) && a.trim == 0)
    for k = 1:2
        [Q, msg] = cutBack(path(k), S.s(k), S.keep(k), S.t(k, :));
        if ~isempty(msg)
            return
        end
        if ~isempty(Q)
            e = M.entities(rows(k));
            [e.type, e.geom] = gbd.sketch.geom.toGeom(Q, false, e.type);
            [e, msg] = gbd.sketch.geom.checked(e);
            if ~isempty(msg)
                return
            end
            path(k).e = e;
        end
    end
    if isfield(path, 'e')
        for k = 1:2
            if ~isempty(path(k).e)
                M.entities(rows(k)) = path(k).e;
            end
        end
    end
end
if ~isempty(S.bridge)
    [type, g] = gbd.sketch.geom.toGeom(S.bridge, false);
    [M, made] = gbd.sketch.geom.put(M, gbd.sketch.entity(type, g, struct(), M.entities(rows(1)).layer));
end
end

function v = sizesOf(a, kind)
% The radius of a fillet, or the two lengths of a chamfer ([length, angle] as [d NaN; ...]):
% [] for values that make none.
v = [];
if strcmp(kind, 'fillet')
    r = numberOf(a, 'r', NaN);
    if r >= 0
        v = r;
    end
    return
end
d = [];
if isfield(a, 'd') && isnumeric(a.d) && any(numel(a.d) == [1 2])
    d = double(a.d(:)).';
end
angle = numberOf(a, 'angle', 0);
if isempty(d) || ~all(isfinite(d)) || any(d < 0) || ~(angle >= 0 && angle < 180)
    return
end
if angle > 0
    v = [d(1), NaN, angle];
else
    v = [d(1), d(end), 0];
end
end

function [i, j, click, msg] = cornerOf(path, at)
% The two neighbouring pieces i and j of a polyline whose corner was meant, and a point on
% each: one click goes to the nearest corner, two to the pieces they are on.
msg = gbd.sketch.refusal();
P = path.P;
n = size(P, 1);
i = 0;
j = 0;
click = zeros(0, 2);
if n < 2
    msg = gbd.sketch.refusal('no_corner');
    return
end
if size(at, 1) == 1
    v = P(:, 3:4);
    if ~path.closed
        v(end, :) = [];
    end
    [~, i] = min(vecnorm(v - at, 2, 2));
else
    [~, i1] = min(gbd.sketch.geom.nearest(P, at(1, :)));
    [~, i2] = min(gbd.sketch.geom.nearest(P, at(2, :)));
    pair = sort([i1 i2]);
    if diff(pair) == 1
        i = pair(1);
    elseif path.closed && isequal(pair, [1 n]) && n > 2
        i = n;
    else
        msg = gbd.sketch.refusal('no_corner');
        return
    end
end
j = mod(i, n) + 1;
M2 = gbd.sketch.geom.part(P([i j], :), gbd.sketch.geom.lengths(P([i j], :)) / 2, gbd.sketch.geom.lengths(P([i j], :)));
click = M2(:, 1:2);
end

function S = joint(A, B, click, size1, kind, free)
% How the pieces A and B are joined: state 'ok' or the key of the reason; the points t where
% they end, their places s, which side of them stays (keep -1 the part before, 1 the part
% after) and the bridge between them (0x9 for a sharp corner). free: A and B may be made
% longer, and either side of them may stay; otherwise A stays before and B after the corner.
S = struct('state', 'ok', 'limit', {{}}, 't', NaN(2), 's', [NaN NaN], 'keep', [-1 1], 'bridge', zeros(0, 9));
SAME = 1e-9;
E = [A; B];
L = gbd.sketch.geom.lengths(E).';
[~, c1] = gbd.sketch.geom.nearest(A, click(1, :));
[~, c2] = gbd.sketch.geom.nearest(B, click(2, :));
c = [c1, c2];
straight = E(:, 7).' == 0;
round1 = 2 * pi * E(:, 7).';                        % 0 for a straight piece
whole = abs(E(:, 9).') >= 360;
[x, y, sa, sb] = gbd.sketch.geom.meet(A, B);
X = [x(:), y(:)];
sX = [sa(:), sb(:)];
sX(isnan(X(:, 1)), :) = [];
X(isnan(X(:, 1)), :) = [];
if ~free
    [~, k] = min(vecnorm(X - A(3:4), 2, 2));        % the corner of the polyline itself
    X = A(3:4);
    sX = [L(1), 0];
    if isempty(k) && all(straight)
        S.state = 'parallel';
        return
    end
elseif ~isempty(X)
    [~, k] = min(vecnorm(X - click(1, :), 2, 2) + vecnorm(X - click(2, :), 2, 2));
    X = X(k, :);
    sX = sX(k, :);
elseif all(straight)
    S.state = 'parallel';
    return
end
side = [0 0];                                       % of the clicks, seen from the crossing
if ~free
    side = [-1 1];
elseif ~isempty(X)
    for k = 1:2
        d = nearTo(c(k), sX(k), round1(k) * whole(k)) - sX(k);
        if ~straight(k) && ~whole(k) && sX(k) > L(k) + SAME     % beyond an arc: its nearer end
            d = -1;
            if round1(k) - sX(k) < sX(k) - L(k)
                sX(k) = sX(k) - round1(k);
                d = 1;
            end
        elseif abs(d) <= SAME                       % on the crossing: the longer part
            d = L(k) / 2 - sX(k);
        end
        side(k) = sign(d) + (d == 0);
    end
end

if strcmp(kind, 'chamfer')
    if ~all(straight)
        S.state = 'chamfer_lines';
        return
    end
    d = size1(1:2);
    if size1(3) > 0
        u = [A(3:4) - A(1:2); B(3:4) - B(1:2)] ./ L.' .* side.';
        inner = acosd(max(-1, min(1, u(1, :) * u(2, :).')));
        if size1(3) + inner >= 180 - 1e-9
            S.state = 'chamfer_angle';
            S.limit = {180 - inner};
            return
        end
        d(2) = d(1) * sind(size1(3)) / sind(size1(3) + inner);
    end
    S.keep = side;
    S.s = sX + side .* d;
    S = pointsAt(S, E);
    if ~all(roomOf(S, L, SAME, free, whole))
        S.state = 'chamfer_large';
    elseif norm(S.t(2, :) - S.t(1, :)) > SAME
        S.bridge = [S.t(1, :), S.t(2, :), 0 0 0 0 0];
    elseif ~free
        S.state = 'size';
    end
    return
end

r = size1;
if r <= SAME                                        % the corner itself
    if isempty(X)
        S.state = 'fillet_none';
    elseif ~free
        S.state = 'size';
    else
        S.keep = side;
        S.s = sX;
        S = pointsAt(S, E);
        S.t = [X; X];
        if ~all(roomOf(S, L, SAME, free, whole))
            S.state = 'fillet_none';
        end
    end
    return
end
best = Inf;
large = false;
R1 = beside(A, r);
R2 = beside(B, r);
for m = 1:size(R1, 1)
    for n = 1:size(R2, 1)
        [x, y] = gbd.sketch.geom.meet(R1(m, :), R2(n, :));
        for q = find(~isnan(x))
            o = [x(q), y(q)];                       % a centre with both pieces at r
            t = [touching(A, o, r); touching(B, o, r)];
            s = [gbd.sketch.geom.place(A, t(1, 1), t(1, 2)), gbd.sketch.geom.place(B, t(2, 1), t(2, 2))];
            a = atan2d(t(:, 2) - o(2), t(:, 1) - o(1));
            turn = mod(a(2) - a(1), 360);
            if min(turn, 360 - turn) < 1e-9 / r * 180 / pi
                continue
            end
            turns = [turn, turn - 360];
            if turn > 180
                turns = turns([2 1]);
            end
            for w = turns                           % the short way round, then the long one
                T = S;
                T.t = t;
                T.s = s;
                T.keep = keepOf(E, t, o, sign(w));
                T.bridge = [t(1, :), t(2, :), o, r, a(1), w];
                far = 0;
                for k = 1:2
                    if isempty(X)                   % no crossing tells the sides: the clicks
                        if ~straight(k) && T.keep(k) > 0 && T.s(k) > L(k) + SAME
                            T.s(k) = T.s(k) - round1(k);
                        end
                        if T.keep(k) * (c(k) - T.s(k)) < 0
                            far = far + 1e3 * r;
                        end
                    else
                        T.s(k) = nearTo(T.s(k), sX(k), round1(k));
                        if T.keep(k) ~= side(k) || sign(T.s(k) - sX(k)) ~= side(k)
                            far = Inf;
                        end
                    end
                end
                far = far + norm(t(1, :) - click(1, :)) + norm(t(2, :) - click(2, :));
                if far < best
                    best = far;
                    large = ~all(roomOf(T, L, SAME, free, whole));
                    found = T;
                end
            end
        end
    end
end
if isinf(best)
    S.state = 'fillet_none';
elseif large
    S.state = 'fillet_large';
else
    S = found;
end
end

function s = nearTo(s, sX, round1)
% The place s on a circle as the length nearest to the place sX, less or more full turns;
% as it is on a line (round1 0).
if round1 > 0
    s = sX + mod(s - sX + round1 / 2, round1) - round1 / 2;
end
end

function R = beside(P, r)
% The lines or circles on which the centres of circles of the radius r lie that touch P.
if P(7) == 0
    u = (P(3:4) - P(1:2)) / norm(P(3:4) - P(1:2));
    n = r * [-u(2), u(1), -u(2), u(1)];
    R = [P(1:4) + n, P(5:9); P(1:4) - n, P(5:9)];
else
    q = [P(7) + r, abs(P(7) - r)];
    q(q <= 1e-9) = [];
    R = [P(5) + q(:), repmat(P(6), numel(q), 1), P(5) + q(:), repmat(P(6), numel(q), 1), ...
        repmat(P(5:6), numel(q), 1), q(:), zeros(numel(q), 1), repmat(360, numel(q), 1)];
end
end

function t = touching(P, o, r)
% Where the circle of the radius r about o touches the line or circle of P.
if P(7) == 0
    u = (P(3:4) - P(1:2)) / norm(P(3:4) - P(1:2));
    t = P(1:2) + ((o - P(1:2)) * u.') * u;
else
    u = (o - P(5:6)) / norm(o - P(5:6));
    t = P(5:6) + [P(7); -P(7)] * u;
    [~, k] = min(abs(vecnorm(t - o, 2, 2) - r));
    t = t(k, :);
end
end

function keep = keepOf(E, t, o, way)
% Which side of each piece the bridge (an arc about o, way 1 anticlockwise) runs on from.
keep = [0 0];
for k = 1:2
    v = way * [-(t(k, 2) - o(2)), t(k, 1) - o(1)];  % along the bridge, at its end k
    if E(k, 7) == 0
        u = E(k, 3:4) - E(k, 1:2);
    else
        u = sign(E(k, 9)) * [-(t(k, 2) - E(k, 6)), t(k, 1) - E(k, 5)];
    end
    ahead = sign(u * v.');
    if k == 1
        keep(k) = -ahead;
    else
        keep(k) = ahead;
    end
end
end

function S = pointsAt(S, E)
% The points at the places S.s.
for k = 1:2
    Q = gbd.sketch.geom.part(E(k, :), S.s(k), S.s(k) + 1);
    S.t(k, :) = Q(1:2);
end
end

function room = roomOf(S, L, SAME, free, whole)
% Whether something of each piece stays; a circle always does. The corner of a polyline
% may use a piece up, and makes none longer.
if free
    room = whole | (S.keep < 0 & S.s > SAME) | (S.keep > 0 & S.s < L - SAME);
else
    room = S.s >= -SAME & S.s <= L + SAME;
end
end

function [Q, msg] = cutBack(path, s, keep, t)
% A path that ends at the point t, at the place s of its piece path.i, and keeps the part
% before (-1) or after it (1); [] for a circle, which stays whole.
msg = gbd.sketch.refusal();
Q = [];
P = path.P;
i = path.i;
if path.closed
    if size(P, 1) > 1
        msg = gbd.sketch.refusal('fillet_closed');
    end
    return
end
if keep > 0                                         % the same from the other end
    P = gbd.sketch.geom.reversed(P);
    i = size(P, 1) + 1 - i;
    s = gbd.sketch.geom.lengths(P(i, :)) - s;
end
if s > gbd.sketch.geom.lengths(P(i, :)) + 1e-9 && i < size(P, 1)
    msg = gbd.sketch.refusal('fillet_inner');
    return
end
Q = [P(1:i - 1, :); gbd.sketch.geom.part(P(i, :), 0, s)];
Q(end, 3:4) = t;
if keep > 0
    Q = gbd.sketch.geom.reversed(Q);
end
end
