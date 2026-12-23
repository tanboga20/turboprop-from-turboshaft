function [B, M, F] = routes(T, V, lube, D, bars)
%ROUTES The lines that bring the oil from the manifold to the jets.
%   [B, M, F] = gbd.cad.oil.routes(T, V, lube, D, bars)
%
%   T: the jets (gbd.cad.oil.jets), V: the room of the parts (private/bodies), lube: the oil
%   (gbd.cad.oil.supply), D: down and up (gbd.cad.oil.down of the outside of the housing),
%   bars: rows [x1 y1 z1 x2 y2 z2 R] of what already stands outside of the housing. Lengths in
%   mm in the frame of the assembly.
%
%   Every group of jets has a branch: a tube outside the housing from the manifold to a boss,
%   and from there
%     to bearings   a straight drilling in the wall that holds them, a drilling along the
%                   axis over the bearings of the wall, and the jets from it to the rings
%     to a mesh     the tube itself goes on into the housing, straight or with one bend, or a
%                   drilling in the wall beside the stage ends in a short tube along the axis
%     to a carrier  a drilling in the wall, a transfer sleeve (private/transfer) and
%                   drillings in the carrier and the pins
%   The app tries the directions round the clock in steps of 2.5 degrees and takes the one
%   with the shortest way (outerWay weighs the tube outside against the drilling) that keeps running_clearance to everything that turns, a wall of material round every
%   drilling, and tube_gap between tubes. A drilling is no longer than drill_ratio times its
%   bore. The bores follow from the flow and v_line, in steps of 0.5 mm for drillings and
%   1 mm for tubes.
%   The manifold is a block along the housing on its left side, seen from the front with the
%   weight pulling down. The outer tubes leave its two long sides and go round the housing at
%   one distance, each in a plane of its own where two would meet.
%
%   B is a struct array of branches:
%     id, serves, rotating
%     route       rows [x y z]: the outer tube from the manifold to its end, [] without room
%     inner       rows [x y z]: a tube inside, from a wall to a jet; else []
%     bore_mm, tube_mm   bore and outer diameter of the tube
%     drills      struct array from, to [x y z], d_mm, in (part id), plug (true where the
%                 tool leaves an open end that has to be closed)
%     jets        struct array at, aim, d_mm, D_mm, L_mm, need_Lmin, nom_Lmin, serves, side, nozzle
%                 and, for gbd.calc.lube.circuit, drill_mm, drill_L_mm (the drillings to the
%                 jet as one of that bore with the same loss in slow flow) and r_mm
%     length_mm, bends, r_feed_mm, rpm   as gbd.calc.lube.circuit takes them
%     sleeve      the transfer sleeve of a carrier (private/transfer), else []
%     free_mm     length of tube inside the housing, up to the jet
%     pins        the hollow planet pins of a carrier, which carry the oil to its planets:
%                 bore, at (rows [x y]), z0, z1, and plug_t, the thickness of the plugs that
%                 close their ends
%   M is the manifold: at (its middle at z0), n (outwards), t (across), z0, z1, W, H, d_main
%   and level, the height of its gallery over the housing. F holds the findings.

B = struct('id', {}, 'serves', {}, 'rotating', {}, 'route', {}, 'inner', {}, 'bore_mm', {}, 'tube_mm', {}, ...
    'drills', {}, 'jets', {}, 'length_mm', {}, 'bends', {}, 'r_feed_mm', {}, 'rpm', {}, 'sleeve', {}, 'pins', {}, 'free_mm', {}, 'shared', {});
F = struct('code', {}, 'msg_tr', {}, 'msg_en', {});
X = struct('V', V, 'c', gbd.cad.rule('running_clearance'), 'w', V.w, 'gap', gbd.cad.oil.size('tube_gap'), ...
    'boss', gbd.cad.oil.size('entry_boss'), 'bars', bars, 'left', leftOf(V.shell, D.dir), ...
    'around', pathLength(V.shell), 'taken', zeros(0, 2), 'holes', zeros(0, 7));

% ---- inside: from each group of jets out to a boss on the housing
E = struct('at', {}, 'e', {}, 'z', {}, 's', {});
order = [find(strcmp({T.type}, 'mesh')), find(strcmp({T.type}, 'carrier')), find(strcmp({T.type}, 'seats'))];
for t = T(order)
    switch t.type
        case 'mesh'
            [b, entry, X, why] = toMesh(X, t);
        case 'seats'
            [b, entry, X, why] = toSeats(X, t);
        otherwise
            [b, entry, X, why] = toCarrier(X, t, lube);
    end
    if isempty(b)
        F(end + 1) = gbd.cad.oil.finding(['no_room_' why], nameOf(t)); %#ok<AGROW>
        continue
    end
    B(end + 1) = orderfields(b, B); %#ok<AGROW>
    E(end + 1) = entry; %#ok<AGROW>
end
M = [];
if isempty(B)
    B = rmfield(B, 'shared');
    return
end

% ---- outside: the manifold and the tubes round the housing
[B, M, f] = outside(B, E, X);
F = [F, f];
end

% ---------------------------------------------------------------- the ways inside

function [b, entry, X, why] = toSeats(X, t)
% The bearings of one wall: a drilling in the wall and one along the axis.
[b, entry, why] = deal([], [], 'bearing');
S = X.V.seats(t.data.seats);
wall = X.V.walls(S(1).wall);
Q = sum([t.jets.nom_Lmin]);
rj = [t.jets.at];
rj = reshape(rj, 2, []).';                 % r and z of each tip
Ln = t.jets(1).L_mm;
zs = sort(rj(:, 2));
if any(diff(zs) < max([t.jets.D_mm]) + 1)
    return
end
dg = drillFor(Q, 0);
for further = [0 10 20 30]                 % farther out where a gear beside the wall is in the way
    rg = max([S.D]) / 2 + Ln + dg / 2 + further;
    extra = @(e, z) [S(1).xy + rg * e, min([zs; z]), S(1).xy + rg * e, max([zs; z]), dg / 2];
    L = outwards(X, @(e) S(1).xy + rg * e, @(d) planeIn(X, wall, d), Q, extra);
    if ~isempty(L)
        break
    end
end
if isempty(L)
    return
end
[e, zf] = deal(L.e, L.z);
ends = [min([zs; zf]), max([zs; zf])];
drills = drillOf([L.at, zf] , [S(1).xy + rg * e, zf], L.d, wall.host, false);
if diff(ends) > 1e-6
    drills(end + 1) = drillOf([S(1).xy + rg * e, ends(1)], [S(1).xy + rg * e, ends(2)], dg, wall.host, true);
end
jets = t.jets;
for k = 1:numel(jets)
    [r, z] = deal(rj(k, 1), rj(k, 2));
    jets(k).at = [S(1).xy + r * e, z];
    jets(k).aim = [-e, 0];
    drills(end + 1) = drillOf([S(1).xy + rg * e, z], [S(1).xy + r * e, z], jets(k).D_mm, S(1).host, false); %#ok<AGROW>
    way = [L.length, L.d; abs(z - zf), dg; rg - r - Ln, jets(k).D_mm];
    jets(k) = withWay(jets(k), way, 0);
end
b = branchOf(t, Q, drills, jets);
[entry, X] = entered(X, L, zf, L.at, drills);
end

function [b, entry, X, why] = toCarrier(X, t, lube)
% A planet carrier: a drilling in the wall, the sleeve, and the drillings that turn.
[b, entry] = deal([]);
D = t.data;
Q = sum([t.jets.nom_Lmin]);
if isempty(t.jets)
    why = 'carrier';
    return
end
[S, why] = transfer(D, X.V, Q);
if isempty(S)
    return
end
wall = X.V.walls(S.wall);
zf = @(d) S.z_wall + S.side * (X.w + d / 2);
L = outwards(X, @(e) S.r_axial * e, zf, Q, @(e, z) []);
if isempty(L)
    why = 'sleeve';
    return
end
why = 'carrier';
if all(abs(X.V.joints - S.z_wall) > 1e-6)                  % no rib can stand under the sleeve either
    X.V.joints(end + 1) = S.z_wall;
end
z = zf(L.d);
e = L.e;
sleeve = ['oil_sleeve' D.tag];
drills = [drillOf([L.at, z], [S.r_axial * e, z], L.d, wall.host, false), ...
    drillOf([S.r_axial * e, z], [S.r_axial * e, S.z_wall], S.d_axial, wall.host, false), ...
    drillOf([S.r_axial * e, S.z_wall], [S.r_axial * e, S.z_groove], S.d_axial, sleeve, false), ...
    drillOf([S.r_axial * e, S.z_groove], [S.r_groove(1) * e, S.z_groove], S.d_axial, sleeve, S.side > 0)];
shared = [L.length, L.d; X.w + L.d / 2 + abs(S.z_groove - S.z_wall), S.d_axial; abs(S.r_axial - S.r_groove(1)), S.d_axial];

jets = t.jets;
dr = S.d_drill;
dp = min(dr, gbd.cad.oil.size('post_drill'));
zp = S.way(end, 2);
for f = D.feeds
    if isempty(f.jets)
        continue
    end
    r = norm(f.F);
    u = f.F / r;
    way = [S.way(:, 1) * u, S.way(:, 2)];
    for k = 2:size(way, 1)
        drills(end + 1) = drillOf(way(k - 1, :), way(k, :), dr, D.id, true); %#ok<AGROW>
    end
    inPin = ~isnan(f.z);
    stop = r;
    if inPin
        stop = D.a - D.r_pin;
    else
        along = D.a * cos(D.theta - atan2(u(2), u(1)));
        side = abs(D.a * sin(D.theta - atan2(u(2), u(1))));
        near = along > 0 & along - D.r_pin < r;
        if any(side(near) < D.r_pin + dr / 2 + gbd.cad.oil.size('steel_land'))
            return                                         % the drilling would run into a pin
        end
    end
    drills(end + 1) = drillOf(way(end, :), [stop * u, zp], dr, D.id, true); %#ok<AGROW>
    run = [vecnorm(diff(way), 2, 2); stop - norm(way(end, 1:2))];
    if inPin
        drills(end + 1) = drillOf([stop * u, zp], [(D.a - D.r_pinbore) * u, zp], dr, D.pin, false); %#ok<AGROW>
        run(end) = D.a - D.r_pinbore - norm(way(end, 1:2));
    else
        zj = arrayfun(@(j) j.at(3), jets(f.jets));
        [~, far] = max(abs(zj - zp));
        drills(end + 1) = drillOf([r * u, zp], [r * u, zj(far)], dp, D.id, true); %#ok<AGROW>
    end
    for j = f.jets
        q = jets(j);
        own = [run, repmat(dr, numel(run), 1)];
        if inPin
            % both from outside: a wide hole, and the bore of the jet at its bottom
            hole = max(3, 1.5 * q.d_mm);
            foot = [(D.a + D.r_pinbore) * u, q.at(3)];
            neck = [(D.a + D.r_pinbore + 2 * q.d_mm) * u, q.at(3)];
            drills(end + 1) = drillOf(q.at, neck, hole, D.pin, false); %#ok<AGROW>
            drills(end + 1) = drillOf(neck, foot, q.d_mm, D.pin, false); %#ok<AGROW>
            own(end + 1, :) = [D.r_pin - D.r_pinbore - 2 * q.d_mm, hole]; %#ok<AGROW>
        else
            base = q.at - q.L_mm * q.aim;
            foot = [r * u, q.at(3)];
            drills(end + 1) = drillOf(base, foot, dp, D.id, false); %#ok<AGROW>
            drills(end + 1) = drillOf(q.at, base, q.D_mm, D.id, false); %#ok<AGROW>
            own(end + 1:end + 2, :) = [abs(q.at(3) - zp), dp; norm(base - foot), dp];
        end
        jets(j) = withWay(q, own, norm(q.at(1:2)));
    end
end
b = branchOf(t, Q, drills, jets);
b.rotating = true;
b.r_feed_mm = S.r_feed;
b.rpm = lube.rpm.(t.serves{1});
b.sleeve = S;
b.pins = struct('bore', 2 * D.r_pinbore, 'at', D.a * [cos(D.theta), sin(D.theta)], 'z0', D.zpin, ...
    'z1', D.zpin + D.Lpin, 'plug_t', min(gbd.cad.oil.size('plug_t'), D.tc / 2 - dr / 2 - 0.5));
b.shared = shared;
[entry, X] = entered(X, L, z, L.at, drills(1:2));
end

function [b, entry, X, why] = toMesh(X, t)
% One jet at a mesh: the tube goes on to it, or a short tube comes from a wall beside it.
[b, entry, why] = deal([], [], 'mesh');
j = t.jets;
Q = j.nom_Lmin;
[bore, od] = tubeFor(Q);
bend = gbd.cad.oil.size('tube_bend') * od;
base = j.at - j.L_mm * j.aim;
out = -j.aim(1:2);
z = base(3);
best = Inf;

% ---- through the side of the housing
turns = [0, reshape([1; -1] * (10:10:110), 1, [])];
for option = [turns, repmat(turns(2:end), 1, 3); zeros(1, numel(turns)), repelem([10 25 50], 1, numel(turns) - 1)]
    [turn, further] = deal(option(1), option(2));
    knee = base;
    if turn ~= 0
        knee(1:2) = base(1:2) + (bend * tand(abs(turn) / 2) + 2 + further) * out;
    end
    e = out * [cosd(turn), sind(turn); -sind(turn), cosd(turn)];
    [hit, s, ok] = exitOf(X, knee(1:2), e, z, od / 2 + 2);
    free = norm(knee - base) + norm(hit - knee(1:2));
    cost = free + 15 * (turn ~= 0) + outerWay(X, s, z);
    if ~ok || cost >= best || any(abs(X.V.joints - z) - od / 2 < X.w)
        continue
    end
    at = [hit + X.boss * e, z];
    path = [base; knee; at];
    if clearTube(X, path(1 + (turn == 0):end, :), od / 2)
        best = cost;
        way = struct('type', 'side', 'path', path(1 + (turn == 0):end, :), 'e', e, 's', s, 'hit', hit, 'at', at);
    end
end

% ---- from a wall beside the stage
for option = [repmat(1:numel(X.V.walls), 1, 4); repelem([0 10 25 50], 1, numel(X.V.walls))]
    q = X.V.walls(option(1));
    further = option(2);
    ahead = q.z0 > z;
    face = q.z1;
    if ahead
        face = q.z0;
    end
    between = [X.V.walls.z0] > min(z, face) + 1e-6 & [X.V.walls.z1] < max(z, face) - 1e-6;
    if any(between)
        continue
    end
    knee = [base(1:2) + (bend + 2 + further) * out, z];
    foot = [knee(1:2), face];
    path = [base; knee; foot];
    if abs(face - z) < bend + 2 || abs(face - z) + 40 + further >= best || ~clearTube(X, path, od / 2)
        continue
    end
    L = outwards(X, @(e) knee(1:2), @(d) planeIn(X, q, d), Q, @(e, z) [], best - abs(face - z) - 40 - further);
    if isempty(L)
        continue
    end
    zf = L.z;
    cost = abs(face - z) + 40 + further + L.length + outerWay(X, L.s, zf);
    if cost < best
        best = cost;
        way = struct('type', 'wall', 'path', path, 'wall', q, 'zf', zf, 'L', L);
    end
end
if isinf(best)
    return
end

if strcmp(way.type, 'side')
    host = X.V.parts(hostAt(X.V, z)).id;
    [~, in] = pathHit(X.V.cavity, way.path(end - 1, 1:2), way.e);
    drills = drillOf(way.at, [in - od * way.e, z], od, host, false);      % clear of the wall at a slant
    b = branchOf(t, Q, drills, withWay(j, zeros(0, 2), 0));
    b.inner = [];
    b.route = flipud(way.path);            % the outer tube is put ahead of it
    L = struct('e', way.e, 's', way.s, 'at', way.at(1:2), 'd', od, 'length', NaN);
    [entry, X] = entered(X, L, z, way.at(1:2), drills);
    X.bars = [X.bars; pieces(way.path, od / 2)];
else
    L = way.L;
    foot = way.path(3, :);
    drills = [drillOf([L.at, way.zf], [foot(1:2), way.zf], L.d, way.wall.host, false), ...
        drillOf([foot(1:2), way.zf], foot, bore, way.wall.host, false)];
    b = branchOf(t, Q, drills, withWay(j, [L.length, L.d; abs(foot(3) - way.zf), bore; ...
        sum(vecnorm(diff(way.path), 2, 2)), bore], 0));
    b.inner = flipud(way.path);
    [entry, X] = entered(X, L, way.zf, L.at, drills);
    X.bars = [X.bars; pieces(way.path, od / 2)];
end
b.free_mm = sum(vecnorm(diff(way.path), 2, 2));
X.bars = [X.bars; base, j.at, j.D_mm / 2];
end

% ---------------------------------------------------------------- the search

function L = outwards(X, from, zOf, Q, extra, limit)
% The shortest drilling in a wall from a point out to a boss on the housing. from(e) is the
% point [x y] for the direction e, zOf(d) the height for the bore d, extra(e, z) a further
% drilling [x y z x y z r] that belongs to it, z the height. [] without room. L has e, d, z,
% length, s (where it leaves the housing) and at (the face of the boss). limit: what it may
% cost at most, Inf when left out.
V = X.V;
L = [];
best = Inf;
if nargin > 5
    best = limit;
end
bores = zeros(0, 5);
for s = V.seats
    bores(end + 1, :) = [s.xy, s.z0, s.z1, s.D / 2]; %#ok<AGROW>
end
for a = 0:2.5:357.5
    e = [cosd(a), sind(a)];
    p = from(e);
    [hit, s, ok] = exitOf(X, p, e, zOf(5), 5);
    len = norm(hit + X.boss * e - p);
    cost = len + outerWay(X, s, zOf(5));
    if ~ok || cost >= best
        continue
    end
    d = drillFor(Q, len);
    z = zOf(d);
    [hit, s, ok] = exitOf(X, p, e, z, d / 2 + X.w);
    at = hit + X.boss * e;
    way = [p, z, at, z, d / 2];
    more = [way; extra(e, z)];
    for k = 1:size(more, 1)
        if ~ok
            break
        end
        [q1, q2, r] = deal(more(k, 1:3), more(k, 4:6), more(k, 7));
        ok = all(bodyGap(q1, q2, r + X.w, V.turning) >= X.c - 1e-9) ...
            && all(bodyGap(q1, q2, r, bores) >= X.w - 1e-9) && all(bodyGap(q1, q2, r, V.rings) >= -1e-9) ...
            && all(bodyGap(q1, q2, r, V.bolts) >= X.w - 1e-9) && all(barGap(q1, q2, r, X.holes) >= X.gap) ...
            && all(barGap(q1, q2, r + X.w, X.bars) >= X.gap);
    end
    if ok
        best = cost;
        L = struct('e', e, 'd', d, 'z', z, 'length', norm(at - p), 's', s, 'at', at);
    end
end
end

function z = planeIn(X, wall, d)
% The plane in which a drilling of the bore d runs in a wall: its middle, or so far from a
% joint of the housing that one wall of material is left to it, as no rib can stand on that
% side. In a plate between two joints it stays in the middle.
z = (wall.z0 + wall.z1) / 2;
near = X.V.joints(abs(X.V.joints - z) - d / 2 < X.w - 1e-9);
if isscalar(near)
    z = near + (2 * (z > near) - 1) * (X.w + d / 2);
end
end

function [hit, s, ok] = exitOf(X, p, e, z, r)
% Where a line in the plane z leaves the housing, over the joint flange where the bar of the
% radius r meets it. ok is false where it leaves at too flat an angle to be drilled.
[~, k] = min(max([X.V.zones.z0] - z, z - [X.V.zones.z1]));
outline = X.V.zones(k).shell;
if any(z + r > X.V.flangeZ(:, 1) & z - r < X.V.flangeZ(:, 2))
    outline = X.V.flange;
end
[~, hit, n] = pathHit(outline, p, e);
s = pathHit(X.V.shell, p, e);
ok = ~isnan(s) && all(isfinite(hit)) && e * n.' >= cosd(50);
end

function ok = clearTube(X, path, r)
% Whether a tube inside the housing keeps its distance to all that turns, to the bosses and
% to the drillings, which have one wall of material round them.
bosses = X.V.rings;
for s = X.V.seats
    bosses(end + 1, :) = [s.xy, s.z0, s.z1, s.D / 2 + X.w]; %#ok<AGROW>
end
ok = true;
for q = pieces(path, r).'
    [a, b] = deal(q(1:3).', q(4:6).');
    ok = ok && all(bodyGap(a, b, r, X.V.turning) >= X.c - 1e-9) && all(bodyGap(a, b, r, bosses) >= X.gap) ...
        && all(bodyGap(a, b, r, X.V.bolts) >= 2) && all(barGap(a, b, r, X.bars) >= X.gap) ...
        && all(barGap(a, b, r + X.w, X.holes) >= X.gap);
end
end

function cost = outerWay(X, s, z)
% What it costs to leave the housing at s in the plane z, in millimetres of drilling: the
% way of the outer tube to the left side, a millimetre of it at 0.4, and 200 for each line
% that leaves beside it in nearly the same plane, as the two tubes would be in each other's
% way.
d = mod([X.left; X.taken(:, 1)] - s, X.around);
d = min(d, X.around - d);
cost = 0.4 * d(1) + 200 * nnz(d(2:end) < 45 & abs(X.taken(:, 2) - z) < 30);
end

function s = leftOf(shell, dir)
% The middle of the left side of the housing: seen from the front with dir downwards.
L = gbd.cad.oil.down(shell, [dir(2), -dir(1)]);
s = pathHit(shell, L.low - L.dir, L.dir);
end

function [entry, X] = entered(X, L, z, at, drills)
% The boss on the housing, and the drillings among what stands in the way of the next line.
entry = struct('at', [at, z], 'e', L.e, 'z', z, 's', L.s);
X.taken(end + 1, :) = [L.s, z];
for q = drills
    X.holes(end + 1, :) = [q.from, q.to, q.d_mm / 2];
end
end

% ---------------------------------------------------------------- outside the housing

function [B, M, F] = outside(B, E, X)
% The manifold on the left side and the tubes from it round the housing.
F = struct('code', {}, 'msg_tr', {}, 'msg_en', {});
size_ = @(id) gbd.cad.oil.size(id);
W = size_('manifold_width');
total = 0;
for k = 1:numel(B)
    total = total + sum([B(k).jets.nom_Lmin]);
end
dm = max(ceil(sqrt(4 * total / 6e4 / (pi * size_('v_line'))) * 1e3), 8);
od = max([B.tube_mm]);
flange = gbd.cad.rule('housing_flange_width');
level = max(flange + X.boss + size_('tube_bend') * od, flange + X.gap + X.w + dm / 2);
lane = offsetPath(X.V.shell, level);
[around, ~] = pathLength(lane);

% where the tubes cross the lane, and the place of the manifold
s = zeros(1, numel(E));
for k = 1:numel(E)
    s(k) = pathHit(lane, E(k).at(1:2) - 5 * E(k).e, E(k).e);
end
[p, n] = pathAt(X.V.shell, X.left);
left = pathHit(lane, p - n, n);
room = W / 2 + 2 * size_('tube_bend') * od;
best = Inf;
sM = left;
for shift = 0:5:around / 4
    for sign_ = [1 -1]
        here = left + sign_ * shift;
        d = mod(s - here, around);
        d = min(d, around - d);
        cost = sum(d) + 0.5 * shift + 1e4 * nnz(d < room);
        if cost < best - 1e-9
            [best, sM] = deal(cost, here);
        end
    end
end
[c, n] = pathAt(lane, sM);
t = [-n(2), n(1)];

% ---- the tubes, the shortest first; one that finds no way goes first in the next attempt
way = mod(s - sM, around);
[~, order] = sort(min(way, around - way));
start = X.bars;
for attempt = 1:4
    X.bars = start;
    [paths, missing] = deal(cell(1, numel(B)), []);
    for k = order
        paths{k} = roundTo(X, lane, c, t, sM, s(k), way(k), E(k), B(k).tube_mm, W);
        if isempty(paths{k})
            missing(end + 1) = k; %#ok<AGROW>
        else
            X.bars = [X.bars; pieces(paths{k}, B(k).tube_mm / 2)];
        end
    end
    if isempty(missing)
        break
    end
    order = [missing, order(~ismember(order, missing))];
end
zs = NaN(1, numel(B));
for k = 1:numel(B)
    if isempty(paths{k})
        F(end + 1) = gbd.cad.oil.finding('no_room_tube', nameOf(B(k))); %#ok<AGROW>
        continue
    end
    zs(k) = paths{k}(1, 3);
    if isempty(B(k).route)
        B(k).route = paths{k};
    else
        B(k).route = [paths{k}(1:end - 1, :); B(k).route(2:end, :)];  % one tube up to the jet
    end
end
ok = ~isnan(zs);
B = B(ok);

for k = 1:numel(B)
    b = B(k);
    v = diff(b.route);
    b.length_mm = sum(vecnorm(v, 2, 2));
    b.bends = size(v, 1) - 1;
    if ~isempty(b.shared)
        b.length_mm = b.length_mm + sum(b.shared(:, 1) .* (b.bore_mm ./ b.shared(:, 2)).^4);
        b.bends = b.bends + size(b.shared, 1);
    end
    B(k) = b;
    if b.free_mm > size_('tube_free')
        F(end + 1) = gbd.cad.oil.finding('tube_long', nameOf(b), b.free_mm, size_('tube_free')); %#ok<AGROW>
    end
end
B = rmfield(B, 'shared');
zs = zs(ok);
if isempty(B)
    M = [];
    return
end
M = struct('at', [c, min(zs) - W / 2], 'n', n, 't', t, 'z0', min(zs) - W / 2, 'z1', max(zs) + W / 2, 'W', W, ...
    'H', NaN, 'd_main', dm, 'level', level, 'outlets', [], 'flow_Lmin', total);
end

function found = roundTo(X, lane, c, t, sM, s, way, entry, od, W)
% The shortest free way of an outer tube from the manifold round the housing to a boss, []
% without one: from the side face of the manifold at c along the lane, in the plane of the
% boss or in one beside it, back into that plane, and in.
found = [];
best = Inf;
around = pathLength(lane);
for off = [0, reshape([1; -1] * (3:0.5:8), 1, [])] * od
    z = entry.z + off;
    for sense = [1 -1]
        len = way;
        if sense < 0
            len = around - way;
        end
        cost = len + 3 * abs(off);
        if cost >= best || len <= W / 2 + 3 * od
            continue
        end
        % square out of the side face, then along the lane
        xy = [c + sense * (W / 2 + [0; 1.5 * od]) * t; ...
            pathWalk(lane, sM + sense * (W / 2 + 3 * od), s, sense)];
        % a corner close to the end would leave no room to bend the tube there
        near = vecnorm(xy - xy(end, :), 2, 2) < 2.5 * od;
        near([1 2 end]) = false;
        xy = xy(~near, :);
        path = [xy, repmat(z, size(xy, 1), 1)];
        if off ~= 0
            path(end + 1, :) = [xy(end, :), entry.z]; %#ok<AGROW>
        end
        path(end + 1, :) = entry.at; %#ok<AGROW>
        if clearOutside(X, path, od / 2)
            best = cost;
            found = path;
        end
    end
end
end

function ok = clearOutside(X, path, r)
% Whether an outer tube keeps clear of what turns, of the bosses round the drillings and of
% the other tubes.
% Its end stands on its own boss, so the last piece is not held against the bosses.
Q = pieces(path, r);
ok = true;
for i = 1:size(Q, 1)
    [a, b] = deal(Q(i, 1:3), Q(i, 4:6));
    bars = [X.bars; X.holes + [0 0 0 0 0 0 X.w]];
    if i >= size(Q, 1) - 1
        own = vecnorm(bars(:, 1:3) - path(end, :), 2, 2) < 1e-6 | vecnorm(bars(:, 4:6) - path(end, :), 2, 2) < 1e-6;
        bars = bars(~own, :);
    end
    ok = ok && all(bodyGap(a, b, r, X.V.turning) >= X.c) && all(barGap(a, b, r, bars) >= X.gap);
end
end

% ---------------------------------------------------------------- shared

function t = nameOf(b)
% What a group of jets feeds, {tr, en}.
key = b.serves{1};
if startsWith(b.id, 'carrier')
    key = [key '_brg'];
end
t = gbd.cad.oil.label(key);
end

function Q = pieces(path, r)
% The straight pieces of a path as rows [x1 y1 z1 x2 y2 z2 r].
Q = [path(1:end - 1, :), path(2:end, :), repmat(r, size(path, 1) - 1, 1)];
end

function d = drillFor(Q, len)
% The bore of a drilling: no faster than v_line, no longer than drill_ratio times it.
size_ = @(id) gbd.cad.oil.size(id);
d = max([size_('drill_min'), sqrt(4 * Q / 6e4 / (pi * size_('v_line'))) * 1e3, len / size_('drill_ratio')]);
d = ceil(d / size_('drill_step') - 1e-9) * size_('drill_step');
end

function [bore, od] = tubeFor(Q)
% The bore of a tube in whole millimetres, no faster than v_line, and its outer diameter.
size_ = @(id) gbd.cad.oil.size(id);
bore = max(size_('tube_bore_min'), ceil(sqrt(4 * Q / 6e4 / (pi * size_('v_line'))) * 1e3 - 1e-9));
od = bore + 2 * size_('tube_wall');
end

function d = drillOf(from, to, bore, in, plug)
d = struct('from', from, 'to', to, 'd_mm', bore, 'in', in, 'plug', plug);
end

function j = withWay(j, way, r)
% The drillings to a jet, rows [length bore], as one of the bore of the last with the same
% loss in slow flow, which goes with length over bore^4.
way = way(way(:, 1) > 1e-6, :);
j.drill_mm = gbd.cad.oil.size('drill_min');
j.drill_L_mm = 0;
if ~isempty(way)
    j.drill_mm = way(end, 2);
    j.drill_L_mm = sum(way(:, 1) .* (way(end, 2) ./ way(:, 2)).^4);
end
j.r_mm = r;
end

function b = branchOf(t, Q, drills, jets)
[bore, od] = tubeFor(Q);
b = struct('id', t.id, 'serves', {t.serves}, 'rotating', false, 'route', [], 'inner', [], 'bore_mm', bore, ...
    'tube_mm', od, 'drills', drills, 'jets', rmfield(jets, 'feed'), 'length_mm', NaN, 'bends', NaN, 'r_feed_mm', 0, 'rpm', 0, ...
    'sleeve', [], 'pins', [], 'free_mm', 0, 'shared', []);
end
