function [C, B, F, was] = clamps(Y, V, P, lube, other)
%CLAMPS What holds the oil tubes outside the housing: loop clamps on posts of the housing.
%   [C, B, F] = gbd.cad.oil.clamps(Y, V, P, lube): Y the oil system with its branches, manifold,
%   ports and equipment, V of private/bodies, P the part plan, lube the oil of its parts.
%   Lengths in mm in the frame of the assembly.
%   [C, B, F, was] = clamps(Y, V, P, lube, other): a tube that no set of places holds may go
%   another way round the housing, other the ways of gbd.cad.oil.routes. The first free one that
%   can be held is taken, without one the best of TRIES. was is [] while every tube stays where it
%   is; else how far the tubes were over their limit before, summed as shares of it.
%
%   A tube is held by the manifold, by its boss in the housing and by its clamps. No piece between
%   two of them may be longer than gbd.cad.oil.span, for two ends that are held. A clamp is a
%   bought loop of steel with a rubber cushion (MS21919, data/cad/oil_clamps.csv). Its screw
%   stands beside the tube, square to the housing, in a wire insert in a round post cast on the
%   housing. The post is at least as high as its blind hole is deep, so that the wall below stays
%   whole, and so short that it is stiffer than f_need asks of the tube. Where the housing lies
%   farther away than clamp_post allows, the post is thicker, up to twice.
%   A post may stand on the metal round an oilway; the hole of its screw stays outside of it. It
%   may also grow into a rib of the housing beside it (private/besideRibs).
%   Places are tried every STEP mm on the straight pieces, on both sides of the tube. The posts of
%   a piece all stand the way its middle needs. A tube that stays too long gets more places: with
%   the post square to the wall under each, on the end wall of a part, and up to 12° slanted. Of all the
%   sets of free places the one with the least excess over the limit is taken, then the one with
%   the fewest clamps, then the most even one. A tube takes its places before the next one, the
%   longest first.
%
%   C   struct array of the clamps:
%         id, branch   'clamp_1' and the id of its tube
%         at, u        the middle of the clamp on the axis of the tube, and the way of the tube
%         in, side     unit vectors from the tube towards the housing and towards the screw
%         part         id of the part of the housing its post stands on
%         top, foot    ends of the post on its axis: below the clamp, and where all of it is in
%                      the metal of the housing
%         D            diameter of the post
%         od, bore, width, reach, hole, band   the tube and the clamp: its size, its width along
%                      the tube, from the tube to the screw, the hole for the screw, its steel
%         R            the outer radius of the loop
%         screw        struct thread, class, d, P, L, insert, tap, depth, head, s, F_M, pull and M_A
%   B   Y.branches with the fields more
%         spans_mm     the free lengths outside, along the tube
%         span_mm      the longest one allowed
%   F   the findings: tube_clamp for a tube that stays too long somewhere

TRIES = 40;                                                 % each takes about 0.3 s, and only for a tube that is too long
C = struct('id', {}, 'branch', {}, 'at', {}, 'u', {}, 'in', {}, 'side', {}, 'part', {}, 'top', {}, 'foot', {}, ...
    'D', {}, 'od', {}, 'bore', {}, 'width', {}, 'reach', {}, 'hole', {}, 'band', {}, 'R', {}, 'screw', {});
F = struct('code', {}, 'msg_tr', {}, 'msg_en', {});
B = Y.branches;
f_need = gbd.cad.oil.size('tube_margin') * lube.n_max / 60;
if isempty(B)
    [B.spans_mm, B.span_mm] = deal([]);
    return
end
[B.spans_mm] = deal([]);
[B.span_mm] = deal(NaN);
was = 0;
moved = false;
Z = obstacles(Y, V);
own = size(Z.bars, 1);                                      % what follows are the clamps placed here
cast = gbd.mat.physics(P.parts(find(strcmp({P.parts.kind}, 'housing'), 1)));      % the posts are of the housing
screw = clampScrew(cast);
len = arrayfun(@(b) sum(vecnorm(diff(b.outer), 2, 2)), B);
[~, order] = sort(len, 'descend');
for k = order
    b = B(k);
    most = gbd.cad.oil.span(b.tube_mm, b.bore_mm, false, lube.jet.rho, f_need);
    c = clampFor(b.tube_mm);
    [q, B(k).spans_mm] = held(B, k);
    over = max(max(B(k).spans_mm) / most - 1, 0);
    was = was + over;
    if over > 1e-8 && nargin > 4 && ~isempty(c)
        left = TRIES;
        next = other(k, B);
        while left > 0 && over > 1e-8
            way = next();
            if isempty(way)
                break
            end
            if ~passes(way, b.tube_mm / 2)
                continue
            end
            left = left - 1;
            N = B;
            N(k) = along(b, way);
            [p, s] = held(N, k);
            if max(s) / most - 1 < over - 0.02
                [B, q, moved] = deal(N, p, true);
                B(k).spans_mm = s;
                over = max(max(s) / most - 1, 0);
            end
        end
    end
    B(k).span_mm = most;
    for i = 1:numel(q)
        n = numel(C) + 1;
        s = q(i);
        C(n) = struct('id', sprintf('clamp_%d', n), 'branch', b.id, 'at', s.at, 'u', s.u, 'in', s.in, 'side', s.side, ...
            'part', s.part, 'top', s.top, 'foot', s.top + s.h * s.in, 'D', s.D, 'od', b.tube_mm, 'bore', c.bore, ...
            'width', c.width, 'reach', c.reach, 'hole', c.hole, 'band', c.band, 'R', s.R, 'screw', screw);
        Z.bars = [Z.bars; barsOf(s, c, screw, s.h)];
    end
    if max(B(k).spans_mm) > most + 1e-6
        F(end + 1) = gbd.cad.oil.finding('tube_clamp', nameOf(b), round(max(B(k).spans_mm)), floor(most)); %#ok<AGROW>
    end
end
if ~moved
    was = [];
end

    function [q, spans] = held(B, k)
        % The clamps of tube k and its free lengths, with as few kinds of places as it needs.
        total = sum(vecnorm(diff(B(k).outer), 2, 2));
        [q, spans] = deal([], total);
        if total <= most || isempty(c)
            return
        end
        all_ = [];
        for kind = 1:4
            all_ = placesOf(k, B, c, screw, P, Z, f_need, cast, kind, all_);
            [q, spans] = choose(all_, total, most, c);
            if max(spans) <= most + 1e-6
                break
            end
        end
    end

    function ok = passes(path, r)
        % Whether a way keeps clear of the clamps and posts that stand already.
        ok = true;
        for j = 1:size(path, 1) - 1
            ok = ok && all(barGap(path(j, :), path(j + 1, :), r, Z.bars(own + 1:end, :)) >= Z.gap);
        end
    end
end

function b = along(b, path)
% A tube on another way round the housing; inside nothing changes.
n = size(b.outer, 1);
long = @(x) sum(vecnorm(diff(x), 2, 2));
b.length_mm = b.length_mm + long(path) - long(b.outer);
b.bends = b.bends + size(path, 1) - n;
[b.route, b.outer] = joined(path, b.route(n:end, :));
end

function Z = obstacles(Y, V)
% What a clamp keeps clear of. bars: rows [x1 y1 z1 x2 y2 z2 R], round bars that stand; upright:
% rows [x y z0 z1 R], upright cylinders that stand; blocks: prisms (poly, z0, z1). ways: rows as in
% bars, the metal round the oilways. A post may stand on it; the hole of its screw may not enter it.
w = V.metal;
size_ = @(id) gbd.cad.oil.size(id);
Z.bars = zeros(0, 7);
ways = [Y.branches.drills];
ends = [vertcat(ways.from), vertcat(ways.to), [ways.d_mm].'];
if ~isempty(Y.drains)
    ends = [ends; vertcat(Y.drains.from), vertcat(Y.drains.to), [Y.drains.d_mm].'];
end
Z.ways = zeros(0, 7);
for x = ends.'                                             % the tool and the plug of an oilway come from outside
    q = struct('from', x(1:3).', 'to', x(4:6).', 'd_mm', x(7));
    if norm(q.to - q.from) > 1e-6
        u = (q.to - q.from) / norm(q.to - q.from);
        r = q.d_mm / 2 + w;
        Z.ways(end + 1, :) = [q.from, q.to, r];
        Z.bars = [Z.bars; q.from - 2 * w * u, q.from, r; q.to, q.to + 2 * w * u, r]; %#ok<AGROW>
    end
end
for b = Y.branches                                         % the bosses the tubes end in
    u = b.outer(end, :) - b.outer(end - 1, :);
    Z.bars(end + 1, :) = [b.outer(end, :), b.outer(end, :) + size_('entry_boss') * u / norm(u), bossOf(b.tube_mm)];
end
for q = Y.ports(startsWith({Y.ports.in}, 'housing'))       % with the fitting of the line that follows
    Z.bars(end + 1, :) = [q.at, q.at + (size_('entry_boss') + 3 * q.d_mm) * q.dir, q.d_mm / 2 + w];
end
for q = Y.equipment([Y.equipment.mounted])
    Z.bars(end + 1, :) = [q.at, q.at + q.L * q.dir, q.D / 2];
end
d = 2 * V.bolts(:, 5);                                     % nut, washer and thread end of a flange bolt
Z.upright = [V.holds; V.washers; boltRoom(V, [Z.ways; Z.bars]); V.bolts(:, 1:2), V.bolts(:, 3) - 1.5 * d, V.bolts(:, 4) + 1.5 * d, d];
for s = V.bores
    Z.upright(end + 1, :) = [s.xy, s.z0, s.z1, s.D / 2 + w];
end
Z.turning = V.turning;
Z.plates = V.plates;
Z.blocks = V.keep;
M = Y.manifold;
if ~isempty(M)
    e = [M.inner, -M.W / 2; M.outer, -M.W / 2; M.outer, M.W / 2; M.inner, M.W / 2];
    block = struct('poly', M.at(1:2) + e * [M.n; M.t], 'z0', M.z0, 'z1', M.z1);
    if isempty(Z.blocks)
        Z.blocks = block;
    else
        Z.blocks = [reshape(struct('poly', {Z.blocks.poly}, 'z0', {Z.blocks.z0}, 'z1', {Z.blocks.z1}), 1, []), block];
    end
end
[z0, z1] = deal([V.zones.z0], [V.zones.z1]);               % before the end walls stand posts as well
z0(z0 == min(z0)) = -Inf;
z1(z1 == max(z1)) = Inf;
Z.zones = struct('z0', num2cell(z0), 'z1', num2cell(z1), 'line', cellfun(@outlineOf, {V.zones.shell}, 'UniformOutput', false));
Z.gap = size_('tube_gap');
Z.run = gbd.cad.rule('running_clearance');
end

function q = placesOf(k, B, c, screw, P, Z, f_need, cast, kind, q)
% The free places of clamps along the outer tube k, one side of the tube each, in their order,
% with those in q. kind: 1 the posts of a piece stand the way its middle needs, 2 each square to
% the wall under it, or on an end wall, 3 slanted by 6°, 4 by 12°.
STEP = 5;
if isempty(q)
    q = struct('s', {}, 'at', {}, 'u', {}, 'in', {}, 'side', {}, 'part', {}, 'top', {}, 'h', {}, 'D', {}, 'R', {});
end
path = B(k).outer;
r = B(k).tube_mm / 2;
R = r + gbd.cad.oil.size('clamp_cushion') + c.band;
D = 2 * gbd.cad.rule('hold_edge') * screw.d;
take = bendsOf(path, B(k).tube_mm) + c.width / 2 + gbd.cad.oil.size('clamp_bend');
from = [0; cumsum(vecnorm(diff(path), 2, 2))];
bars = Z.bars;
for j = setdiff(1:numel(B), k)
    o = B(j).outer;
    bars = [bars; o(1:end - 1, :), o(2:end, :), repmat(B(j).tube_mm / 2, size(o, 1) - 1, 1)]; %#ok<AGROW>
end
houses = P.parts(strcmp({P.parts.kind}, 'housing'));
for t = [repelem(1:size(path, 1) - 1, numel(Z.zones)); repmat(1:numel(Z.zones), 1, size(path, 1) - 1)]
    i = t(1);                                              % this piece, where it runs over this zone of the housing
    L = from(i + 1) - from(i);
    s = take(i):STEP:L - take(i + 1);
    if isempty(s)
        continue
    end
    s = s + (L - take(i + 1) - s(end)) / 2;
    u = (path(i + 1, :) - path(i, :)) / L;
    s = s(path(i, 3) + s * u(3) > Z.zones(t(2)).z0 & path(i, 3) + s * u(3) <= Z.zones(t(2)).z1);
    if isempty(s)
        continue
    end
    at = path(i, :) + s.' * u;
    own = [path(1:end - 1, :), path(2:end, :), repmat(r, size(path, 1) - 1, 1)];
    [ins, which] = towards(at, path(i, :) + L / 2 * u, u, Z.zones(t(2)).line, kind);
    for way = [repelem(1:size(ins, 1), 2); repmat([1 -1], 1, size(ins, 1))]
        in = ins(way(1), :);
        beside = way(2) * cross(u, in);
        here = which{way(1)};
        p = struct('s', num2cell(from(i) + s(here)), 'at', num2cell(at(here, :), 2).', 'u', u, 'in', in, 'side', beside, ...
            'part', '', 'top', num2cell(at(here, :) + c.reach * beside + R * in, 2).', 'h', NaN, 'D', D, 'R', R);
        p = p(~ismember([p.s], [q.s]));
        ok = true(1, numel(p));
        for n = 1:numel(p)
            ok(n) = isClear(p(n), c, screw, Z, bars, own([1:i - 1, i + 1:end], :));
        end
        p = p(ok);
        if isempty(p)
            continue
        end
        for wide = [1, 4/3, 5/3, 2]                        % a taller post is a thicker one
            [p.D] = deal(wide * D);
            if wide > 1
                p = p(arrayfun(@(x) isClear(x, c, screw, Z, bars, own([1:i - 1, i + 1:end], :)), p));
            end
            if isempty(p)
                break
            end
            [p, ok, tall] = stands(p, houses, screw, f_need, Z, bars, cast);
            q = [q, p(ok)]; %#ok<AGROW>
            p = p(tall);
        end
    end
end
[~, order] = sort([q.s]);
q = q(order);
end

function [ins, which] = towards(at, mid, u, shell, kind)
% The directions in which posts can stand under a straight piece of a tube, unit vectors square
% to it, and the places of each. at: the places, mid: the middle of the piece, u: its way.
which = {1:size(at, 1)};
if kind == 1
    at = mid;
end
in = zeros(size(at));
for n = 1:size(at, 1)
    [far, near] = min(vecnorm(shell - at(n, 1:2), 2, 2));
    v = [shell(near, :) - at(n, 1:2), 0];
    v = v - (v * u.') * u;
    if norm(v) >= 0.5 * far && far > 0                     % else the tube goes straight into the housing
        in(n, :) = v / norm(v);
    end
end
if kind == 1
    ins = in(any(in, 2), :);
    which = which(any(in, 2));
    return
end
if kind > 2
    turn = 6 * (kind - 2);                                 % degrees; the foot allows 14
    in = [in * cosd(turn) + cross(repmat(u, size(in, 1), 1), in, 2) * sind(turn); ...
        in * cosd(turn) - cross(repmat(u, size(in, 1), 1), in, 2) * sind(turn)];
elseif abs(u(3)) < 1e-6
    in = [in; repmat([0 0 -1; 0 0 1], size(at, 1), 1)];
end
n = repmat((1:size(at, 1)).', size(in, 1) / size(at, 1), 1);
if kind == 2 && abs(u(3)) < 1e-6
    n = [(1:size(at, 1)).'; reshape([1; 1] * (1:size(at, 1)), [], 1)];
end
use = any(in, 2);
[~, first, j] = unique(round(in(use, :), 4), 'rows', 'stable');
in = in(use, :);
n = n(use);
ins = in(first, :);
which = arrayfun(@(k) n(j == k).', 1:numel(first), 'UniformOutput', false);
end

function ok = isClear(p, c, screw, Z, bars, own)
% Whether the clamp, its screw and the top of its post touch nothing.
ok = true;
i = 0;
for x = barsOf(p, c, screw, screw.depth).'
    [a, b, r] = deal(x(1:3).', x(4:6).', x(7));
    i = i + 1;
    others = [bars; Z.ways];
    if i > 1                                               % the loop is wrapped round its own tube
        others = [bars; own; Z.ways(1:end * (i < 4), :)];
    end
    ok = ok && all(barGap(a, b, r, others) >= Z.gap) && all(bodyGap(a, b, r, Z.upright, Z.gap) >= Z.gap) ...
        && all(bodyGap(a, b, r, Z.turning, Z.run) >= Z.run) ...
        && prismGap(a, b, r, Z.blocks, Z.gap) >= Z.gap;
    if i < 4                                               % the post may grow into a rib (stands)
        ok = ok && plateGap(a, b, r, Z.plates, Z.gap) >= Z.gap;
    end
end
ok = ok && all(barGap(p.top, p.top + screw.depth * p.in, screw.tap / 2, Z.ways) >= 0);
end

function [p, ok, tall] = stands(p, houses, screw, f_need, Z, bars, cast)
% The places at which a post stands on the housing: with its whole foot on one part of it, no
% shorter than its hole is deep, and stiff enough. tall: those where only the height is too much.
FAR = 200;
e = null(p(1).in).';
t = 2 * pi * (0:15).' / 16;
rim = p(1).D / 2 * (cos(t) * e(1, :) + sin(t) * e(2, :));
n = numel(t) + 1;
A = zeros(n * numel(p), 3);
for i = 1:numel(p)
    A((i - 1) * n + (1:n), :) = p(i).top + [rim; 0 0 0];
end
hit = Inf(n, numel(p), numel(houses));
for j = 1:numel(houses)
    f = houses(j).features;                                % a rib beside the post is not its foot
    [x, on] = metalOn(f(~arrayfun(@(q) isfield(q.args, 'angle'), f)), A, p(1).in, FAR);
    for i = find(any(on, 2)).'
        hit(i + (j - 1) * n * numel(p)) = x(i, find(on(i, :), 1));
    end
end
[ok, tall] = deal(false(1, numel(p)));
for i = 1:numel(p)
    h = squeeze(hit(:, i, :));
    h = reshape(h, n, []);
    [~, first] = min(h, [], 2);
    [lo, hi] = bounds(min(h, [], 2));
    if any(first ~= first(1)) || lo < screw.depth || hi - lo > p(i).D / 4
        continue
    end
    if hi > min(longest(p(i).D, f_need, cast), gbd.cad.oil.size('clamp_post') * p(i).D)
        tall(i) = isfinite(hi);
        continue
    end
    p(i).h = hi;
    p(i).part = houses(first(1)).id;
    a = p(i).top;
    ok(i) = all(barGap(a, a + hi * p(i).in, p(i).D / 2, bars) >= Z.gap) ...
        && all(bodyGap(a, a + lo * p(i).in, p(i).D / 2, Z.upright, Z.gap) >= Z.gap) ...
        && besideRibs(a, a + lo * p(i).in, p(i).D / 2, Z.plates, Z.gap);
end
end

function h = longest(D, f_need, cast)
% The height of a post whose own lowest natural frequency is f_need, as a cantilever with its
% mass: f = 3.516/(2 pi h²) sqrt(E I/m). What the clamp weighs is a few grams and left out; the
% tube holds the post from the side as well.
h = sqrt(3.516 / (2 * pi * f_need) * sqrt(cast.E * 1e6 * (D / 1e3)^2 / 16 / cast.rho)) * 1e3;
end

function Q = barsOf(p, c, screw, h)
% A clamp as round bars [x1 y1 z1 x2 y2 z2 R]: its loop, the screw head, the room for the tool,
% and the first h mm of its post.
a = p.at - (c.width / 2 - 1) * p.u;
b = p.at + (c.width / 2 - 1) * p.u;
top = p.top - 2 * c.band * p.in;                           % the seat of the head
Q = [a, b, p.R; ...
    top, top - screw.head * p.in, 0.58 * screw.s; ...
    top - screw.head * p.in, top - (screw.head + gbd.cad.oil.size('clamp_tool')) * p.in, 0.8 * screw.s; ...
    p.top, p.top + h * p.in, p.D / 2];
end

function xy = outlineOf(seg)
% Points on an outline, about 1 mm apart.
L = pathLength(seg);
s = linspace(0, L, ceil(L) + 1);
xy = zeros(numel(s), 2);
for k = 1:numel(s)
    xy(k, :) = pathAt(seg, s(k));
end
end

function [q, spans] = choose(q, len, most, c)
% The clamps of a tube out of its free places, and the free lengths between its supports. The
% cheapest way from one end to the other over the places: excess first, then their number, then
% the squares of the lengths.
s = 0;
if ~isempty(q)
    s = [0, [q.s]];
end
s = [s, len];
n = numel(s);
cost = [0, Inf(1, n - 1)];
back = zeros(1, n);
for j = 2:n
    for i = 1:j - 1
        gap = s(j) - s(i);
        if i > 1 && j < n && gap < 2 * c.width
            continue
        end
        new = cost(i) + 1e4 * max(gap / most - 1, 0) + (j < n) + 0.1 * (gap / most)^2;
        if new < cost(j) - 1e-12
            [cost(j), back(j)] = deal(new, i);
        end
    end
end
way = n;
while way(1) > 1
    way = [back(way(1)), way]; %#ok<AGROW>
end
spans = diff(s(way));
if ~isempty(q)
    q = q(way(2:end - 1) - 1);
end
end

function t = nameOf(b)
% What a tube feeds, {tr, en}.
key = b.serves{1};
if startsWith(b.id, 'carrier')
    key = [key '_brg'];
end
t = gbd.cad.oil.label(key);
end
