function [B, M, F, other] = routes(T, V, lube, D, bars, holes, wider)
%ROUTES The lines that bring the oil from the manifold to the jets.
%   [B, M, F] = gbd.cad.oil.routes(T, V, lube, D, bars, holes)
%
%   T: the jets (gbd.cad.oil.jets), V: the room of the parts (private/bodies), lube: the oil
%   (gbd.cad.oil.supply), D: down and up (gbd.cad.oil.down of the outside of the housing),
%   bars: rows [x1 y1 z1 x2 y2 z2 R] of what already stands outside of the housing, holes the
%   same of what is already drilled in it. Lengths in mm in the frame of the assembly.
%
%   Every group of jets has a branch: a tube outside the housing from the manifold to a boss,
%   and from there
%     to a liner    a straight drilling in the housing to the oil groove round the liner, a
%                   drilling in the shoulder of the liner and the jets out of it. Where the
%                   liner stands behind a joint the tube itself goes on into the housing, to a
%                   local boss on the seat, so that no oilway crosses the joint. A drilling
%                   that cannot stand at the height of the groove is joined to it by a slot
%                   along the outside of the liner
%     to a shaft    a drilling in the wall ahead of the hollow input shaft and a short tube, or
%                   a boss, along the axis, whose jet goes into the bore. A plug and a ring with a
%                   small opening hold the oil between them, and holes let it out to the
%                   bearing
%     to rings      a straight drilling in the wall that holds the bearings, a drilling along
%                   the axis over them, and the jets from it to the outer rings. Beside a thin
%                   plate between the halves a tube inside the housing leads there instead
%     to a mesh     the tube itself goes on into the housing, straight or with one bend, or a
%                   drilling in the wall beside the stage ends in a short tube along the axis
%     to a carrier  a drilling in the wall, a transfer sleeve (private/transfer) and
%                   drillings in the carrier and the pins. Where the sleeve stands on the liner
%                   of a bearing, one line feeds this bearing and the carrier
%   The app tries the directions round the clock in steps of 2.5 degrees and takes the one
%   with the shortest way (outerWay weighs the tube outside against the drilling) that keeps
%   running_clearance to everything that turns, a wall of material round every
%   drilling, and tube_gap between tubes. A drilling is no longer than drill_ratio times its
%   bore. The bores follow from the flow and v_line, in steps of 0.5 mm for drillings and
%   1 mm for tubes.
%   The manifold is a block along the housing on its left side, seen from the front with the
%   weight pulling down; on the right where an accessory gearbox takes more of the left. The outer tubes leave its two long sides and go round the housing at
%   one distance, each in a plane of its own where two would meet, or over the other tube in a
%   lane farther out.
%
%   The manifold stays beside the wide part of the housing. A tube to a nose leaves its lane
%   there and runs on along the axis.
%
%   [...] = gbd.cad.oil.routes(..., wider): wider a struct with the ids of branches as fields and
%   how many mm their tubes are to be wider than the flow asks for. A wider tube is stiffer.
%
%   B is a struct array of branches:
%     id, serves, rotating
%     route       rows [x y z]: the outer tube from the manifold to its end, [] without room
%     inner       rows [x y z]: a tube inside, from a wall to a jet; else []
%     bore_mm, tube_mm   bore and outer diameter of the tube
%     drills      struct array from, to [x y z], d_mm, in (part id), plug (true where the
%                 tool leaves an open end that has to be closed) and kind: '' for an oilway,
%                 'tube' the hole a tube goes through, 'cup' the seat of its end, 'liner' an
%                 oilway in a liner, 'slot' the groove along it, 'jet' the bore of a jet in it,
%                 'shaft' a hole of the hollow shaft or the coupling, 'inward' an oilway that
%                 is drilled from its outer end only
%     jets        struct array at, aim, d_mm, D_mm, L_mm, need_Lmin, nom_Lmin, serves, side, nozzle
%                 and, for gbd.calc.lube.circuit, drill_mm, drill_L_mm (the drillings to the
%                 jet as one of that bore with the same loss in slow flow) and r_mm
%     length_mm, bends, r_feed_mm, rpm   as gbd.calc.lube.circuit takes them
%     sleeve      the transfer sleeve of a carrier (private/transfer), else []
%     free_mm     lengths of tube inside the housing: that of one held at both ends, and that of
%                 one that stands free at the end with the jet
%     outer       the corners [x y z] of the tube outside, from the manifold to its boss
%     pins        the hollow planet pins of a carrier, which carry the oil to its planets:
%                 bore, at (rows [x y]), z0, z1, and plug_t, the thickness of the plugs that
%                 close their ends
%     bore        the hollow input shaft: part, xy, d (its bore), plug and dam, the ends [z0 z1]
%                 of the plug behind the holes and of the ring at the end the jet enters, and
%                 d_dam, the opening of that ring; else []
%     joint       the coupling to the propeller shaft: part, d (its bore), ring, the ends [z0
%                 z1] of the ring at the rear end of the bore, d_open, its opening, and groove,
%                 that round the teeth of the hub: in (the carrier), z [z0 z1], d and d_hub, the
%                 diameters of its bottom and of the hub; else []
%   M is the manifold: at (its middle at z0), n (outwards), t (across), z0, z1, W, H, d_main
%   and level, the height of its gallery over the housing. F holds the findings.

other = [];
if nargin < 7
    wider = struct();
end
X = struct('V', V, 'c', gbd.cad.rule('running_clearance'), 'w', V.metal, 'gap', gbd.cad.oil.size('tube_gap'), ...
    'boss', gbd.cad.oil.size('entry_boss'), 'bars', bars, 'left', leftOf(V.shell, D.dir), ...
    'around', pathLength(V.shell), 'blocked', zeros(0, 3), 'taken', zeros(0, 3), 'holes', holes, 'shaft', [], ...
    'f_need', gbd.cad.oil.size('tube_margin') * lube.n_max / 60, 'rho', lube.jet.rho);
for t = T(strcmp({T.type}, 'bore'))
    X.shaft = t.data;                                      % the liner before it may have to feed it
end
T = T(~cellfun(@isempty, {T.jets}) | strcmp({T.type}, 'carrier'));
[X.left, X.blocked] = freeSide(X, D.dir);

% ---- inside: from each group of jets out to a boss on the housing. Lines laid before may leave no
% room for one of the last. It then comes first, and its way stands where more places get oil
order = zeros(1, 0);
for type = {'mesh', 'bore', 'carrier', 'liner', 'rings'}
    order = [order, find(strcmp({T.type}, type{1}))]; %#ok<AGROW>
end
T = joinedTo(T(order), X);
start = X;
[B, E, F, X, shut] = inside(T, start, lube, wider);
least = sum(shut);
% the sleeve of a carrier on a wall has its place whatever comes before
moves = ismember({T.type}, {'mesh', 'liner', 'rings'}) | ~cellfun(@isempty, {T.liner});
first = false(1, numel(T));
while any(shut > 0 & moves & ~first) && ~any(strcmp({F.code}, 'no_room_bore'))
    first = first | shut > 0 & moves;
    [b, e, f, x, shut] = inside([T(first), T(~first)], start, lube, wider);
    shut([find(first), find(~first)]) = shut;
    if sum(shut) < least - 1e-9 && ~any(strcmp({f.code}, 'no_room_bore'))
        [B, E, F, X, least] = deal(b, e, f, x, sum(shut));
    end
end
M = [];
if isempty(B)
    B = rmfield(B, 'shared');
    return
end

% ---- outside: the manifold and the tubes round the housing
[B, M, f, other] = outside(B, E, X);
F = [F, f];
end

% ---------------------------------------------------------------- the ways inside

function [B, E, F, X, shut] = inside(T, X, lube, wider)
% The lines of the targets T, one after the other, from the jets to a boss on the housing: the
% branches B, where each leaves the housing (E), the findings, what stands in the way of the
% next one (X), and which targets found no room (shut 1) or only a plate too thin for a drilling
% (shut 0.01).
B = struct('id', {}, 'serves', {}, 'rotating', {}, 'route', {}, 'inner', {}, 'bore_mm', {}, 'tube_mm', {}, ...
    'drills', {}, 'jets', {}, 'length_mm', {}, 'bends', {}, 'r_feed_mm', {}, 'rpm', {}, 'sleeve', {}, 'pins', {}, 'bore', {}, 'joint', {}, 'free_mm', {}, 'outer', {}, 'shared', {});
F = struct('code', {}, 'msg_tr', {}, 'msg_en', {});
E = struct('at', {}, 'e', {}, 'z', {}, 's', {});
shut = zeros(1, numel(T));
for i = 1:numel(T)
    t = T(i);
    X.V.clear = boltRoom(X.V, [X.bars; X.holes + [0 0 0 0 0 0 X.w]]);
    X.more = 0;
    if isfield(wider, t.id)
        X.more = wider.(t.id);
    end
    switch t.type
        case 'mesh'
            [b, entry, X, why] = toMesh(X, t);
        case 'liner'
            [b, entry, X, why] = toLiner(X, t);
        case 'bore'
            [b, entry, X, why] = toBore(X, t);
        case 'rings'
            [b, entry, X, why] = toRings(X, t);
        otherwise
            [b, entry, X, why, f] = toCarrier(X, t, lube);
            F = [F, f]; %#ok<AGROW>
            if isempty(b) && ~isempty(t.liner)             % the bearing then gets its line alone
                shut(i) = 1;
                F(end + 1) = gbd.cad.oil.finding(['no_room_' why], nameOf(t)); %#ok<AGROW>
                t = t.liner;
                [b, entry, X, why] = toLiner(X, t);
            end
    end
    shut(i) = shut(i) + 0.01 * strcmp(why, 'thin');
    if isempty(b)
        shut(i) = shut(i) + 1;
        F(end + 1) = gbd.cad.oil.finding(['no_room_' why], nameOf(t)); %#ok<AGROW>
        if strcmp(t.type, 'bore')
            B = B([]);                                     % gbd.cad.oil.system lays everything out anew without the hollow shaft
            return
        end
        continue
    end
    [b.bore_mm, b.tube_mm] = deal(b.bore_mm + X.more, b.tube_mm + X.more);
    B(end + 1) = orderfields(b, B); %#ok<AGROW>
    E(end + 1) = entry; %#ok<AGROW>
end
end

function T = joinedTo(T, X)
% The targets, where a carrier whose sleeve stands on the liner of a bearing has the target of
% this bearing with it (field liner, else []).
if isempty(T)
    return
end
[T.liner] = deal([]);
gone = false(1, numel(T));
for i = find(strcmp({T.type}, 'carrier') & ~cellfun(@isempty, {T.jets}))
    S = transfer(T(i).data, X.V, sum([T(i).jets.nom_Lmin]), X.f_need);
    if ~isempty(S) && strcmp(S.type, 'seat')
        k = find(arrayfun(@(t) strcmp(t.type, 'liner') && t.data.liner == S.liner, T));
        if ~isempty(k)
            T(i).liner = T(k);
            gone(k) = true;
        end
    end
end
T = T(~gone);
end

function [b, entry, X, why, e] = toLiner(X, t, S, more)
% The bearings beside the shoulder of a liner: a drilling, or a tube, to the groove round it.
% With S, the sleeve of a carrier that stands on this liner and takes more [L/min] through the
% same line, holes lead on to the sleeve from where the oil comes in, at the direction e. The
% drillings to the bearings then stand beside them.
[b, entry, why, e] = deal([], [], 'bearing', []);
q = X.V.liners(t.data.liner);
Q = sum([t.jets.nom_Lmin]);
beside = 0;
[~, od] = tubeFor(Q, X.more);
far = reshape([1; -1] * (3:1:60), 1, []);
[drill, land] = deal(gbd.cad.rule('liner_drill'), gbd.cad.rule('liner_land'));
n = numel(unique([t.jets.turn]));
if n > 1 && n * (drill + land) > 2 * pi * min([t.jets.feed])
    return                                                 % no metal between the drillings
end
if nargin > 2
    Q = Q + more;
    [~, od] = tubeFor(Q, X.more);
    beside = ceil(asind(((max(S.d_axial, S.inlet(2)) + drill) / 2 + land) / S.r_axial));
    if any(abs(mod([t.jets.turn] + beside + 180, 360) - 180) < beside)
        return
    end
end
best = Inf;
[zg, at] = deal(q.oil, q.oil + [0, 0.5, -0.5, 1, -1, 1.5, -1.5, far]);
if nargin > 2
    zg = S.inlet(1);                                       % straight on into the hole to the sleeve
    at = zg + (0:0.5:S.inlet(2) / 4);
    at = [at, 2 * zg - at(2:end)];
end
off = offWalls(X.V, at);                                   % in the open air a tube passes before a wall
free = isfinite(off) & arrayfun(@(z) isempty(roomAt(X.V, z, q.xy)), at);
[held, near] = deal(off >= postRoom(X.V, od), off >= od / 2 + X.gap);
if isempty(roomAt(X.V, zg, q.xy))                          % best where a clamp can hold it to the wall
    at = [at(free & held), at(free & ~held & near), at(~free)];
else
    at = at(~free | near);
end
side = 3 + (abs(at - q.oil) > 2) * (q.groove(2) + 0.5 + land - 3);         % a slot in the liner leads on to the groove
at = at(at >= q.z0 + side & at <= q.z1 - side);
for zh = at
    if ~isinf(best)
        break                                              % the nearest height that has a way
    end
    [owner, plate] = roomAt(X.V, zh, q.xy);
    joint = ~isempty(owner) && any(abs(X.V.joints - zh) < X.w + 2.5 - 1e-9);
    if joint
        continue
    end
    opt = struct('skip', q.bore, 'boss', [], 'zone', []);
    [~, rim] = holdsAt(X, q.xy, zh, od / 2);
    hole = max([q.R + X.V.w; rim(:, 5)]);                   % where the solid round the liner ends at this height
    if isempty(owner) || strcmp(owner, q.host)             % a plate as well, where a wall of material is left at its joints
        if isempty(owner)
            opt.boss = [q.xy, hole];                       % the seat stands in the open air
        end
        L = outwards(X, @(e) q.xy + q.R * e, @(d) zh, Q, @(e, z) [], Inf, opt);
        if ~isempty(L) && ~any(abs(X.V.joints - zh) < X.w + L.d / 2 - 1e-9)
            best = L.length;
            way = struct('type', 'drill', 'L', L, 'z', zh);
        end
    elseif ~plate && ~any(abs(X.V.joints - zh) < X.w + od / 2 - 1e-9)
        [way, best] = tubeWay(X, q.xy, q.R, hole, zh, Q, owner, opt);
    end
end
for zh = at                                                % beside a plate too thin for a drilling
    if isinf(best)
        [~, rim] = holdsAt(X, q.xy, zh, od / 2);
        [way, best] = slantWay(X, q, zh, max([q.R + X.V.w; rim(:, 5)]), Q);
    end
end
if isinf(best)
    return
end

% ---- in the housing
L = way.L;
zh = way.z;
inner = [q.xy + q.R * L.e, zh];
if strcmp(way.type, 'drill')
    drills = drillOf([L.at, zh], inner, L.d, q.host, false);
    run = [L.length, L.d];
else
    drills = [tubeHoles(way, od, q.host), drillOf(way.path(1, :), inner, L.d, q.host, false)];
    run = [L.length, L.d];
end
own = drills;
part = q.part;
if abs(zh - q.oil) > 2
    d = 2 * q.groove(2) + 1;                               % half of it lies in the liner, as wide as side above allows
    drills(end + 1) = drillOf(inner, [inner(1:2), q.oil], d, part, false, 'slot');
    run = [run; abs(zh - q.oil), d / 2];
end

% ---- in the liner
dr = drill;
jets = t.jets;
shared = [];
if nargin > 2
    [foot, up] = deal([q.xy + S.r_axial * L.e, zg], [q.xy + S.r_axial * L.e, q.z1]);
    drills = [drills, drillOf([q.xy + q.R * L.e, zg], foot, S.inlet(2), part, false, 'liner'), ...
        drillOf(up, foot, S.d_axial, part, false, 'liner')];
    shared = [run; q.R - S.r_axial, S.inlet(2); q.z1 - zg, S.d_axial];
    run = zeros(0, 2);                                     % what both share counts once, for the whole branch
end
[turns, ~, which] = unique([jets.turn] + beside);
for i = 1:numel(turns)
    mine = find(which == i).';
    e = L.e * [cosd(turns(i)), sind(turns(i)); -sind(turns(i)), cosd(turns(i))];
    stop = min([jets(mine).feed]) - max([jets(mine).d_mm]) / 2 - 0.3;
    drills(end + 1) = drillOf([q.xy + q.R * e, q.oil], [q.xy + stop * e, q.oil], dr, part, false, 'liner'); %#ok<AGROW>
    for j = mine
        p = jets(j);
        [r, z] = deal(p.at(1), p.at(2));
        at = [q.xy + r * e, z];
        foot = [q.xy + p.feed * e, q.oil];
        neck = at;
        if norm(at - foot) > 4 * p.d_mm                    % only the last piece has the bore of the jet
            neck = foot + 2 * p.d_mm * (at - foot) / norm(at - foot);
            drills(end + 1) = drillOf(at, neck, 2 * p.d_mm, part, false, 'jet'); %#ok<AGROW>
        end
        drills(end + 1) = drillOf(neck, foot, p.d_mm, part, false, 'jet'); %#ok<AGROW>
        p.at = at;
        p.aim = [p.aim(1) * e, p.aim(2)];
        jets(j) = withWay(p, [run; q.R - p.feed, dr], 0);
    end
end
b = branchOf(t, Q, drills, jets);
b.shared = shared;
e = L.e;
if any(strcmp(t.serves, 'inp_QJ')) && ~isempty(X.shaft)
    [more, b.bore] = shaftHoles(X.shaft);
    b.drills = [b.drills, more];
end
[entry, X] = entered(X, L, L.z, L.at, own);
if strcmp(way.type, 'tube')
    [b, X] = withTube(b, X, way, od);
end
end

function [way, best] = slantWay(X, q, zh, hole, Q)
% The tube to the height zh of the liner q beside a joint of the housing. Its hole in the wall keeps
% one wall of metal to the joint, so the tube comes in at a slight slant. It keeps the gap of a
% tube to the walls beside it. hole: the radius at which the solid round the liner ends.
[way, best] = deal([], Inf);
[~, od] = tubeFor(Q, X.more);
least = X.w + od / 2;
for joint = X.V.joints(abs(X.V.joints - zh) < least - 1e-9)
    for off = least + (0:2:8)
        zw = joint + (2 * (zh > joint) - 1) * off;
        [owner, plate] = roomAt(X.V, zw, q.xy);
        if ~isempty(way) || isempty(owner) || plate || any(abs(X.V.joints - zw) < least - 1e-9)
            continue
        end
        beside = @(tube) max([X.V.walls.z0] - max(tube(:, 3)), min(tube(:, 3)) - [X.V.walls.z1]);
        opt = struct('skip', q.bore, 'boss', [], 'zone', [], 'free', @(e, tube) all(beside(tube) >= od / 2 + X.gap - 1e-9));
        [way, best] = tubeWay(X, q.xy, q.R, hole, [zh, zw], Q, owner, opt);
    end
end
end

function [way, best] = tubeWay(X, xy, R, hole, zh, Q, owner, opt)
% The shortest tube in the plane zh through the inside of the housing: from a boss on its wall
% into a cup in the solid round a seat on the axis xy, which ends at the radius hole. A drilling
% goes on from there to the radius R. zh may be [z z]: at the radius R and at the wall, for a tube
% at a slant of no more than tube_slant. owner: the part of the housing the tube comes through;
% opt.skip: the bore of the seat; opt.free(e, tube), where given: whether there is room for a tube
% from the direction e with the ends tube, at its cup and at the housing. way.L is as outwards gives
% it, best what the way costs, Inf without room. Where the tube would be too long to hold itself, the
% boss round the seat reaches farther out; without room for that the tube costs as in toMesh.
[bore, od] = tubeFor(Q, X.more);
loose = looseCost(X, bore, od, false);
most = gbd.cad.oil.span(od, bore, false, X.rho, X.f_need);
HEAVY = 2;                                                 % 1 mm of boss weighs so much more than 1 mm of tube
[way, best] = deal([], Inf);
cup = gbd.cad.oil.size('cup_depth');
near = hole + cup;                                         % the end of the shortest boss
if zh(1) ~= zh(end)
    near = R;
end
bolts = boltsBeside(X, zh(end), od / 2 + X.w - (numel(zh) > 1));
for a = directions(X, xy, bolts)
    e = [cosd(a), sind(a)];
    if any(bodyGap([xy + R * e, zh(1)], [xy + near * e, zh(1)], bossOf(od), X.V.turning, X.c) < X.c - 1e-9)
        continue                                           % the most frequent reason, and a quick one
    end
    [hit, s, ok] = exitOf(X, xy + hole * e, e, zh(end), od / 2 + 2, opt);
    if ~ok
        continue
    end
    at = [hit + X.boss * e, zh(end)];
    out = norm(at(1:2) - xy);
    if atBolt(bolts, xy, e, out)
        continue
    end
    if abs(zh(1) - zh(end)) > tand(gbd.cad.oil.size('tube_slant')) * (out - R)
        continue
    end
    [~, in] = pathHit(cavityAt(X.V, zh(end)), xy + hole * e, e);
    line = @(r) [xy + r * e, zh(1) + (zh(end) - zh(1)) * (r - R) / (out - R)];
    for r = unique([max(hole, out - most + 0.5), hole], 'stable')
        cost = norm(hit - xy) - r + HEAVY * (r - hole) + outerWay(X, s, zh(end)) + loose(out - r);
        if cost >= best
            continue
        end
        if ~(norm(in - xy) >= r + cup + X.gap)
            continue                                       % the boss would stand in the wall
        end
        p = line(r);
        d = drillFor(Q, r - R);
        boss = [line(R), line(r + cup), bossOf(od)];
        if clearTube(X, [p; at], od / 2, opt.skip) && all(bodyGap(boss(1:3), boss(4:6), boss(7), X.V.turning, X.c) >= X.c - 1e-9) ...
                && all(bodyGap(boss(1:3), p, d / 2, [X.V.clear; boresBut(X, opt.skip)]) >= X.w - 1e-9) ...
                && seatsFree(X.V, boss(1:3), p, d / 2) ...
                && all(barGap(boss(1:3), boss(4:6), boss(7), [X.bars; X.holes]) >= X.gap) ...
                && besideBox(X, at, at + [45 * e, 0], od / 2) && (~isfield(opt, 'free') || opt.free(e, [line(r + cup); at]))
            cost = cost + atSeats(X, p, at, od / 2);
            if cost >= best
                continue
            end
            best = cost;
            L = struct('e', e, 'd', d, 'z', zh(end), 'length', r - R, 's', s, 'at', at(1:2));
            way = struct('type', 'tube', 'L', L, 'z', zh(1), 'path', [p; at], 'owner', owner, ...
                'in', line(norm(in - xy) - od), 'cup', line(r + cup));      % clear of the wall at a slant
        end
    end
end
end

function drills = tubeHoles(way, od, host)
% The hole of a tube of tubeWay in the wall of the housing, and its cup in the part host.
drills = [drillOf(way.path(2, :), way.in, od, way.owner, false, 'tube'), ...
    drillOf(way.cup, way.path(1, :), od, host, false, 'cup')];
end

function cost = looseCost(X, bore, od, open)
% What a tube that is too long to hold itself costs, cost(its length): LOOSE and three times what
% is too long, so the shorter one is taken even where its way outside is longer. open: it stands
% free at one end.
LOOSE = 300;                                               % mm of tube
most = gbd.cad.oil.span(od, bore, open, X.rho, X.f_need);
cost = @(free) (free > most) * (LOOSE + 3 * (free - most));
end

function yes = thinPlate(X, wall, d)
% Whether a wall is a plate between two joints of the housing without one wall of material on
% both sides of a drilling d wide that runs in it. No rib can stand on a joint.
yes = nnz(X.V.joints > wall.z0 - 1e-6 & X.V.joints < wall.z1 + 1e-6) > 1 && wall.z1 - wall.z0 < d + 2 * X.w - 1e-9;
end

function [way, od] = besidePlate(X, wall, xy, R, zs, d, Q, skip, sides)
% The line to a drilling d wide along the axis in a plate that is too thin for a drilling in its
% own plane: a tube through the half of the housing beside the plate, into a boss on the face of
% the plate. The drilling stands at the distance R from the point xy, on the side the tube comes
% from, and reaches the heights zs. sides: 1 ahead of the plate, -1 behind it. way as tubeWay
% gives it, [] without room; od is the outer diameter of the tube.
%
% The hole of the tube in the housing keeps one wall of metal to the joint and to the bolts beside
% it. Where turning parts then stand too close to the boss, the tube runs at a slight slant: its
% inner end comes nearer to the plate, down to the gap of a tube, its outer end stands farther off.
% Where the bolts keep the hole away from the plate, a slant comes before a boss that is higher than one
% wall and the drilling: the boss stays low on the face of the plate.
% The boss stands clear of the seats of bearings and ring gears in the halves: its metal belongs
% to the plate.
[~, od] = tubeFor(Q, X.more);
foreign = zeros(0, 5);
for s = X.V.bores(~strcmp({X.V.bores.host}, wall.host))
    foreign(end + 1, :) = [s.xy, s.z0 - X.V.w, s.z1 + X.V.w, s.D / 2 + X.V.w]; %#ok<AGROW>
end
for s = X.V.rings.'
    if ~strcmp(X.V.parts(hostAt(X.V, mean(s(3:4)))).id, wall.host)
        foreign(end + 1, :) = s.'; %#ok<AGROW>
    end
end
way = [];
least = X.w + od / 2;
bores = boresBut(X, skip);
offs = least + (0:2:30).' * [1 1];                         % at the boss and in the housing
[more, in] = ndgrid(2:2:8, 0:X.w - X.gap);
[~, k] = sort(more(:));
low = offs(:, 1) <= max(least, X.w + d);
offs = [offs(low, :); least - in(k), least + max(more(k) - in(k), 0); offs(~low, :)];
for off = offs.'
    best = Inf;
    for side = sides
        face = wall.z1;
        if side < 0
            face = wall.z0;
        end
        zt = face + side * off.';
        [owner, plate] = roomAt(X.V, zt(2), xy);
        if isempty(owner) || plate || any(abs(X.V.joints - zt(2)) < least - 1e-9)
            continue
        end
        [~, far] = max(abs(zs - zt(1)));
        [~, rim] = holdsAt(X, xy, zt(1), od / 2);
        opt = struct('skip', skip, 'boss', [], 'zone', [], ...
            'free', @(e, varargin) alongFree(X, [xy + R * e, zt(1)], [xy + R * e, zs(far)], d / 2, bores) ...
            && fitsIn(cavityAt(X.V, zt(2)), xy + R * e, d / 2 + X.w + X.gap) ...
            && (isempty(varargin) || all(bodyGap([xy + R * e, zt(1)], varargin{1}(1, :), bossOf(od), foreign, X.gap) >= X.gap)));
        if R == 0 && ~opt.free([1 0])
            continue                                       % the same in every direction
        end
        [one, cost] = tubeWay(X, xy, R, max([R + d / 2 + X.w; rim(:, 5)]), zt, Q, owner, opt);
        if cost < best
            [way, best] = deal(one, cost);
        end
    end
    if ~isempty(way)
        return
    end
end
end

function ok = alongFree(X, a, b, r, bores)
% Whether a drilling along the axis with one wall of material round it keeps clear of all that
% turns, of the bores, the bolts and the other lines.
ok = all(bodyGap(a, b, r + X.w, X.V.turning) >= X.c - 1e-9) && all(bodyGap(a, b, r, bores) >= X.w - 1e-9) ...
    && all(bodyGap(a, b, r, X.V.clear) >= X.w - 1e-9) && seatsFree(X.V, a, b, r) ...
    && all(barGap(a, b, r, X.holes) >= X.gap) && all(barGap(a, b, r + X.w, X.bars) >= X.gap);
end

function outline = cavityAt(V, z)
% The inside of the housing at the height z.
[~, k] = min(max([V.zones.z0] - z, z - [V.zones.z1]));
outline = V.zones(k).cavity;
end

function ok = fitsIn(outline, xy, r)
% Whether a round boss of the radius r on the point xy stands inside an outline.
ok = true;
for a = 0:15:345
    ok = ok && inOutline(outline, xy + r * [cosd(a), sind(a)]);
end
end

function [b, X] = withTube(b, X, way, od)
% A branch with the tube of tubeWay inside the housing.
b.route = flipud(way.path);                                % the outer tube is put ahead of it
b.free_mm(1) = norm(way.path(2, :) - way.path(1, :));
X.bars = [X.bars; pieces(way.path, od / 2)];
end

function [b, entry, X, why] = toBore(X, t)
% The hollow input shaft: a drilling in the wall ahead of its end, and a tube to the jet. Where
% the sleeve of a ring gear leaves no room for the tube, a boss of the wall holds the jet.
[b, entry, why] = deal([], [], 'bore');
D = t.data;
j = t.jets(1);
Q = j.nom_Lmin;
[bore, od] = tubeFor(Q, X.more);
base = j.at - j.L_mm * j.aim;
ahead = find([X.V.walls.z0] > base(3) + 2);
if isempty(ahead)
    return
end
[~, k] = min([X.V.walls(ahead).z0]);
q = X.V.walls(ahead(k));
foot = [D.xy, q.z0];
inTube = clearTube(X, [base; foot], od / 2, []);
bores = [X.V.ringSeats; arrayfun(@(s) s.xy(1), X.V.bores).', arrayfun(@(s) s.xy(2), X.V.bores).', [X.V.bores.z0].', ...
    [X.V.bores.z1].', [X.V.bores.D].' / 2];
% the boss ends flat at the jet, running_clearance ahead of the shaft and its seat
bores = bores(bores(:, 4) > j.at(3), :);
spinning = X.V.turning(X.V.turning(:, 4) > j.at(3) - X.c + 1e-6, :);
d = gbd.cad.oil.size('drill_min');
if ~inTube && ~(all(bodyGap(j.at, foot, j.D_mm / 2 + X.w, spinning) >= X.c - 1e-9) ...
        && all(bodyGap(j.at, foot, j.D_mm / 2, bores) >= X.w))
    return
end
L = outwards(X, @(e) D.xy, @(d) planeIn(X, q, d), Q, @(e, z) [], Inf, struct('skip', [], 'boss', [], 'zone', zoneOf(X.V, q)));
if isempty(L)
    return
end
drills = [drillOf([L.at, L.z], [D.xy, L.z], L.d, q.host, false), drillOf([D.xy, L.z], foot, bore, q.host, false)];
if ~inTube
    drills = [drillOf([L.at, L.z], [D.xy, L.z], L.d, q.host, false), drillOf([D.xy, L.z], base, d, q.host, false), ...
        drillOf(base, j.at, j.D_mm, q.host, false, 'jet')];
    bore = d;
end
own = drills;
[more, shaft] = shaftHoles(D);
b = branchOf(t, Q, [drills, more], withWay(j, [L.length, L.d; abs(foot(3) - L.z), bore; norm(foot - base), bore], 0));
b.bore = shaft;
[entry, X] = entered(X, L, L.z, L.at, own);
if inTube
    b.inner = [foot; base];
    b.free_mm(2) = norm(foot - base);
    X.bars = [X.bars; pieces([base; foot], od / 2); base, j.at, j.D_mm / 2];
end
end

function [drills, bore] = shaftHoles(D)
% The holes of a hollow shaft under the split of an inner ring, evenly round it, and the plug
% and the ring that keep the oil at them.
size_ = @(id) gbd.cad.oil.size(id);
[n, d, t] = deal(size_('bore_holes'), size_('bore_hole_d'), size_('plug_t'));
drills = drillOf([], [], [], '', false);
drills = drills([]);
for k = 1:n
    e = [cosd(90 + 360 * k / n), sind(90 + 360 * k / n)];
    drills(k) = drillOf([D.xy + D.ri * e, D.z], [D.xy + D.ro * e, D.z], d, D.part, false, 'shaft');
end
z = D.z - d / 2 - 1.5;
c = gbd.cad.rule('shaft_edge_chamfer');
bore = struct('part', D.part, 'xy', D.xy, 'd', 2 * D.ri, 'plug', [z - t, z], 'dam', D.z1 - c - [t, 0], ...
    'd_dam', min(size_('bore_open'), 2 * D.ri - 4));
end

function off = offWalls(V, z)
% How far the heights z lie before the nearest end wall of a stretch of the housing they are
% not in, Inf without one.
d = max([V.zones.z0].' - z, z - [V.zones.z1].');
d(d <= 0) = Inf;
off = min(d, [], 1);
end

function [owner, plate] = roomAt(V, z, xy)
% The part of the housing whose inside the point (xy, z) lies in, '' in the open air, and
% whether that is the plate between the halves.
owner = '';
plate = false;
k = find([V.parts.plate] & [V.parts.z0] <= z & [V.parts.z1] >= z, 1);
if ~isempty(k)
    [owner, plate] = deal(V.parts(k).id, true);
    return
end
k = find([V.zones.z0] < z & [V.zones.z1] > z, 1);
if ~isempty(k) && inOutline(V.zones(k).shell, xy)
    owner = V.parts(hostAt(V, z)).id;
end
end

function tf = inOutline(outline, xy)
% A point lies inside a convex outline when it lies on the inner side of every piece.
tf = true;
for s = outline
    if strcmp(s.type, 'arc')
        R = norm(s.p(1, :) - s.c);
        v = xy - s.c;
        if norm(v) > R
            a = mod(atan2(v(2), v(1)) - atan2(s.p(1, 2) - s.c(2), s.p(1, 1) - s.c(1)), 2 * pi);
            turn = mod(atan2(s.p(2, 2) - s.c(2), s.p(2, 1) - s.c(1)) - atan2(s.p(1, 2) - s.c(2), s.p(1, 1) - s.c(1)), 2 * pi);
            turn = turn + 2 * pi * (turn < 1e-9);
            tf = tf && a > turn;
        end
    else
        d = diff(s.p);
        tf = tf && d(1) * (xy(2) - s.p(1, 2)) - d(2) * (xy(1) - s.p(1, 1)) >= -1e-9;
    end
end
end

function k = zoneOf(V, wall)
% The stretch of the housing a wall stands in.
z = (wall.z0 + wall.z1) / 2;
k = find([V.zones.z0] < z & [V.zones.z1] > z, 1);
end

function [b, entry, X, why] = toRings(X, t)
% The bearings of one wall that are fed through their outer rings: a drilling in the wall and
% one along the axis. A plate between the halves is too thin for a drilling where it lies between
% the two flanges. There a tube beside the plate goes straight to the bearing, or to a boss on
% the plate, from which the drilling along the axis starts.
[b, entry, why] = deal([], [], 'bearing');
S = X.V.seats(t.data.seats);
R = max([X.V.bores([S.bore]).D]) / 2;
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
[~, plate] = roomAt(X.V, (wall.z0 + wall.z1) / 2, S(1).xy);
[owner, shut] = roomAt(X.V, zs(1), S(1).xy);
[~, od] = tubeFor(Q, X.more);
if plate && isscalar(zs) && wall.z1 - wall.z0 < dg + 2 * X.w - 1e-9 && ~isempty(owner) && ~shut ...
        && ~any(abs(X.V.joints - zs) < X.w + od / 2 - 1e-9)
    [~, rim] = holdsAt(X, S(1).xy, zs, od / 2);
    way = tubeWay(X, S(1).xy, R + Ln, max([R + Ln + 2; rim(:, 5)]), zs, Q, owner, ...
        struct('skip', S(1).bore, 'boss', [], 'zone', []));
    if ~isempty(way)
        [L, j, r] = deal(way.L, t.jets, rj(1));
        j.at = [S(1).xy + r * L.e, zs];
        j.aim = [-L.e, 0];
        seat = [S(1).xy + (R + Ln) * L.e, zs];             % the nozzle stands in the last drilling
        drills = [tubeHoles(way, od, S(1).host), drillOf(way.path(1, :), seat, L.d, S(1).host, false), ...
            drillOf(seat, j.at, j.D_mm, S(1).host, false)];
        b = branchOf(t, Q, drills, withWay(j, [L.length, L.d; R - r, j.D_mm], 0));
        [entry, X] = entered(X, L, zs, L.at, drills);
        [b, X] = withTube(b, X, way, od);
        return
    end
end
if thinPlate(X, wall, dg)
    rg = R + Ln + dg / 2;
    [way, od] = besidePlate(X, wall, S(1).xy, rg, zs, dg, Q, S(1).bore, [1 -1]);
    if ~isempty(way)
        [L, jets] = deal(way.L, t.jets);
        foot = S(1).xy + rg * L.e;
        [~, far] = max(abs(zs - way.z));
        drills = [tubeHoles(way, od, wall.host), drillOf(way.path(1, :), [foot, way.z], L.d, wall.host, false), ...
            drillOf([foot, way.z], [foot, zs(far)], dg, wall.host, true)];
        for k = 1:numel(jets)
            [r, z] = deal(rj(k, 1), rj(k, 2));
            jets(k).at = [S(1).xy + r * L.e, z];
            jets(k).aim = [-L.e, 0];
            drills(end + 1) = drillOf([foot, z], jets(k).at, jets(k).D_mm, S(1).host, false); %#ok<AGROW>
            jets(k) = withWay(jets(k), [L.length, L.d; abs(z - way.z), dg; rg - r - Ln, jets(k).D_mm], 0);
        end
        b = branchOf(t, Q, drills, jets);
        [entry, X] = entered(X, L, L.z, L.at, drills);
        [b, X] = withTube(b, X, way, od);
        return
    end
end
for further = [0 10 20 30]                 % farther out where a gear beside the wall is in the way
    rg = R + Ln + dg / 2 + further;
    extra = @(e, z) [S(1).xy + rg * e, min([zs; z]), S(1).xy + rg * e, max([zs; z]), dg / 2];
    opt = struct('skip', [], 'boss', [], 'zone', []);
    if isempty(roomAt(X.V, planeIn(X, wall, dg), S(1).xy + [rg, 0]))
        opt.boss = [S(1).xy, rg + dg / 2 + X.w];           % the drilling lies outside of a nose, in a boss
    end
    L = outwards(X, @(e) S(1).xy + rg * e, @(d) planeIn(X, wall, d), Q, extra, Inf, opt);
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
if thinPlate(X, wall, dg)
    why = 'thin';
end
end

function [b, entry, X, why, F] = toCarrier(X, t, lube)
% A planet carrier: a drilling in the wall, the sleeve, and the drillings that turn.
[b, entry] = deal([]);
F = struct('code', {}, 'msg_tr', {}, 'msg_en', {});
D = t.data;
Q = sum([t.jets.nom_Lmin]);
if isempty(t.jets)
    why = 'carrier';
    return
end
[S, why] = transfer(D, X.V, Q, X.f_need);
if isempty(S)
    return
end
sleeve = ['oil_sleeve' D.tag];
line = [];
if strcmp(S.type, 'seat')                                  % with the oil of the bearing it stands on
    if isempty(t.liner)
        why = 'sleeve';
        return
    elseif isempty(plateDrill(D, S))
        why = 'carrier';
        return
    end
    [line, entry, X, why, e] = toLiner(X, t.liner, S, Q);
    if isempty(line)
        why = 'sleeve';
        return
    end
    [drills, shared] = deal(line.drills, line.shared);
    shared(end + 1, :) = [abs(S.z_groove - S.z_wall), S.d_axial];
else
    wall = X.V.walls(S.wall);
    zf = @(d) S.z_wall + S.side * (X.w + d / 2);
    L = outwards(X, @(e) S.r_wall * e, zf, Q, @(e, z) [], Inf, struct('skip', [], 'boss', [], 'zone', zoneOf(X.V, wall)));
    if isempty(L)
        why = 'sleeve';
        return
    end
    why = 'carrier';
    if all(abs(X.V.joints - S.z_wall) > 1e-6)              % no rib can stand under the sleeve either
        X.V.joints(end + 1) = S.z_wall;
    end
    z = zf(L.d);
    e = L.e;
    drills = [drillOf([L.at, z], [S.r_wall * e, z], L.d, wall.host, false), ...
        drillOf([S.r_wall * e, z], [S.r_wall * e, S.z_wall], S.d_axial, wall.host, false)];
    shared = [L.length, L.d; X.w + L.d / 2 + abs(S.z_groove - S.z_wall), S.d_axial];
end
drills = [drills, drillOf([S.r_axial * e, S.z_wall], [S.r_axial * e, S.z_groove], S.d_axial, sleeve, false), ...
    drillOf([S.r_axial * e, S.z_groove], [S.r_groove(1) * e, S.z_groove], S.d_axial, sleeve, S.side > 0)];
shared(end + 1, :) = [abs(S.r_axial - S.r_groove(1)), S.d_axial];
if ~isempty(S.face)                                        % in the groove under the foot, no wider than the drilling
    drills(end + 1) = drillOf([S.r_wall * e, S.z_wall], [S.r_axial * e, S.z_wall], S.face(3), sleeve, false, 'channel');
    shared(end + 1, :) = [S.r_wall - S.r_axial, 2 * S.d_axial * S.face(3) / (S.d_axial + S.face(3))];
end

[jets, F] = atSpeed(t.jets, S.r_feed, lube.rpm.(t.serves{1}), lube.jet, nameOf(t));
dr = S.d_drill;
dw = plateDrill(D, S);
if isempty(dw)
    return                                                 % the drilling would run into a pin
end
dp = min(dw, D.post_d);
zp = S.way(end, 2);
for f = D.feeds
    if isempty(f.jets)
        continue
    end
    r = norm(f.F);
    u = f.F / r;
    way = [S.way(:, 1) * sideOf(f, S), S.way(:, 2)];
    bores = [S.d_feed, dr];
    for k = 2:size(way, 1)
        drills(end + 1) = drillOf(way(k - 1, :), way(k, :), bores(k - 1), D.id, true); %#ok<AGROW>
    end
    inPin = ~isnan(f.z);
    stop = f.F;
    if inPin
        [stop, enter, inner] = intoPin(D, zp, dw);
        g = f.F - way(end, 1:2);                           % straight to the axis of the pin
        g = g / norm(g);
        [stop, enter] = deal(f.F - stop * g, f.F - enter.' * g);
    end
    drills(end + 1) = drillOf(way(end, :), [stop, zp], dw, D.id, true); %#ok<AGROW>
    run = [vecnorm(diff(way, 1, 1), 2, 2), reshape(bores(1:size(way, 1) - 1), [], 1); norm(stop - way(end, 1:2)), dw];
    if inPin
        drills(end + 1) = drillOf([enter(1, :), zp], [enter(2, :), zp], dw, D.pin, false); %#ok<AGROW>
        run(end, 1) = norm(enter(2, :) - way(end, 1:2));
        if ~isempty(D.flex) && abs(norm(enter(2, :) - f.F) - D.r_pinbore) < 1e-6
            % out of the bore of the core again, in the middle, where nothing bends it
            zm = mean(D.flex.z);
            drills(end + 1) = drillOf([(D.a + D.flex.r_core) * u, zm], [(D.a + D.r_pinbore) * u, zm], dr, D.pin, false); %#ok<AGROW>
            run(end + 1, :) = [abs(zm - zp) + D.flex.r_core, dr]; %#ok<AGROW>
        end
    else
        zj = arrayfun(@(j) j.at(3), jets(f.jets));
        [~, far] = max(abs(zj - zp));
        drills(end + 1) = drillOf([r * u, zp], [r * u, zj(far)], dp, D.id, true); %#ok<AGROW>
    end
    for j = f.jets
        q = jets(j);
        own = run;
        if inPin
            % both from outside: a wide hole, and the bore of the jet at its bottom
            hole = max(3, 1.5 * q.d_mm);
            wide = D.r_pin - inner - 2 * q.d_mm;
            foot = [(D.a + inner) * u, q.at(3)];
            neck = q.at;
            if wide > 0.5                                  % a thin sleeve has only the bore of the jet
                neck = [(D.a + inner + 2 * q.d_mm) * u, q.at(3)];
                drills(end + 1) = drillOf(q.at, neck, hole, D.pin, false); %#ok<AGROW>
                own(end + 1, :) = [wide, hole]; %#ok<AGROW>
            end
            drills(end + 1) = drillOf(neck, foot, q.d_mm, D.pin, false); %#ok<AGROW>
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
joint = [];
if ~isempty(D.joint)
    [more, jets, joint] = toJoint(D, S, jets, dr, dp);
    drills = [drills, more];
end
jets = jets(~isnan([jets.r_mm]));
if isempty(line)
    b = branchOf(t, Q, drills, jets);
    [entry, X] = entered(X, L, z, L.at, drills(1:2));
else
    b = line;
    [b.id, b.serves, b.drills, b.jets] = deal(t.id, [t.serves, line.serves], drills, [rmfield(jets, {'feed', 'turn'}), line.jets]);
end
b.joint = joint;
b.rotating = true;
b.r_feed_mm = S.r_feed;
b.rpm = lube.rpm.(t.serves{1});
b.sleeve = S;
b.pins = struct('bore', 2 * D.r_pinbore, 'at', D.a * [cos(D.theta), sin(D.theta)], 'z0', D.zpin, ...
    'z1', D.zpin + D.Lpin, 'plug_t', min([gbd.cad.oil.size('plug_t'), D.tc / 2 - dw / 2 - 0.5, D.zpin + D.Lpin - zp - dw / 2 - 0.5]));
b.shared = shared;
end

function u = sideOf(f, S)
% The direction [x y] in which the oil of the feed f of a carrier leaves the groove of the sleeve S: that of the feed,
% or beside the boss of a flexible pin.
u = f.F / norm(f.F);
if ~isnan(f.z)
    u = u * [cos(S.turn), sin(S.turn); -sin(S.turn), cos(S.turn)];
end
end

function [stop, enter, inner] = intoPin(D, z, d)
% The way of the oil from a drilling d wide in the plane z of a carrier plate into a planet pin, as radii about the
% axis of the pin: where the carrier ends, the two between which the pin is drilled, and the one out of
% which its jets come. A flexible pin stands free in the rear plate, with a sealing ring on either side of the drilling,
% and is pressed into the front one. Its jets come out of the gap between core and sleeve.
stop = D.r_pin;
enter = [stop, D.r_pinbore];
inner = D.r_pinbore;
if ~isempty(D.flex)
    f = D.flex;
    inner = f.r_sleeve;
    if z > f.z(2)
        stop = f.r_seat;
        enter(1) = stop;
    else
        stop = f.r_hole;
        if z - d / 2 > f.z(1)
            enter(2) = f.r_sleeve;                         % beside the head, straight into the gap
        end
    end
end
end

function d = plateDrill(D, S)
% The bore of the drillings that run outwards in the plate of a carrier, in half millimetres: that
% of the transfer S, or less beside a pin, but no less than that of the way to the plate. [] where
% that would run into a pin.
d = S.d_plate;
r_hole = D.r_pin;
if ~isempty(D.flex)
    r_hole = D.flex.r_hole;
end
for f = D.feeds(~cellfun(@isempty, {D.feeds.jets}) & isnan([D.feeds.z]))
    u = atan2(f.F(2), f.F(1));
    along = D.a * cos(D.theta - u);
    side = abs(D.a * sin(D.theta - u));
    near = along > 0 & along - r_hole < norm(f.F);
    if S.way(end, 1) > D.a
        near = along > 0 & along + r_hole > norm(f.F);     % from the rim inwards
    end
    room = 2 * (min([reshape(side(near), 1, []), Inf]) - r_hole - gbd.cad.oil.size('steel_land'));
    if room < S.d_drill
        d = [];
        return
    end
    d = max(S.d_drill, min(d, floor(room / 0.5 + 1e-9) * 0.5));
end
end

function [jets, F] = atSpeed(jets, r_feed, rpm, p, name)
% The jets of a carrier at the pressure they have while it turns. The oil gains
% rho w² (r² - r_feed²)/2 on its way out from r_feed (as in gbd.calc.lube.circuit), and a jet
% passes Q ~ d² sqrt(p): for the same flow its bore is (p/(p + gain))^(1/4) of the calculated
% one, not below the smallest one allowed. A difference under one part in twenty is left out.
% Oil that has to flow inwards first loses pressure instead, and its jets become larger.
LEAST = 0.25;                                              % of the pressure left counts at least (app assumption)
F = struct('code', {}, 'msg_tr', {}, 'msg_en', {});
most = 1;
for j = 1:numel(jets)
    r = norm(jets(j).at(1:2));
    gain = p.rho * (rpm * pi / 30)^2 * (r^2 - r_feed^2) / 2 * 1e-9;     % kPa
    was = jets(j).d_mm;
    d = max(was * (p.dp_jet / max(p.dp_jet + gain, LEAST * p.dp_jet))^(1 / 4), min(p.d_min, was));
    if abs(d / was - 1) < 0.05
        continue
    end
    jets(j).d_mm = d;
    if d / was < most
        most = d / was;
        F = gbd.cad.oil.finding('jet_smaller', name, round(d, 2), round(was, 2), round(gain));
    end
end
end

function [drills, jets, joint] = toJoint(D, S, jets, dr, dp)
% The two holes through the hub of a carrier to the splines of its coupling, the hole in the
% coupling and the ring in its bore; the jets stay without a place where there is no room.
% Both open into a groove round the teeth of the hub. The centrifugal force holds the oil of the
% first in it, from where it runs into every tooth space. The second jet is fast enough to go on
% through the hole of the coupling: on its way the hole turns past it by w L²/v, 1 to 3 mm, so
% that it may graze the wall, where it keeps most of its speed.
% Beside a sleeve round the hub two of the drillings from its groove go on inwards. A carrier
% fed at its rear plate has them in the front plate, from the drillings of two posts.
J = D.joint;
J.rg = J.r + gbd.cad.oil.size('coupling_groove');          % the bottom of the groove round the teeth
drills = drillOf([], [], [], '', false);
drills = drills([]);
joint = [];
size_ = @(id) gbd.cad.oil.size(id);
used = ~cellfun(@isempty, {D.feeds.jets});
if strcmp(S.type, 'hub')
    f = D.feeds(used);
    [r, z] = deal(S.way(2, 1), S.z_groove);
else
    f = D.feeds(used & isnan([D.feeds.z]));
    [r, z] = deal(NaN, D.z + 1.5 * D.tc + D.gap);
end
if numel(f) < 2 || z < J.z0 + dr || z > J.z1 - dr
    return
end
for i = 1:2
    j = jets(J.jets(i));
    u = sideOf(f(i), S);
    neck = J.rg + 2 * j.d_mm;
    if strcmp(S.type, 'hub')
        drills(end + 1) = drillOf([r * u, z], [neck * u, z], dr, D.id, false); %#ok<AGROW>
        run = [S.way(1, 1) - r, S.d_feed; r - neck, dr];
    else
        from = norm(f(i).F);
        zj = arrayfun(@(q) q.at(3), jets(f(i).jets));
        zp = S.way(end, 2);
        [~, far] = max(abs(zj - zp));
        drills(end + 1) = drillOf([from * u, z], [from * u, zj(far)], dp, D.id, true); %#ok<AGROW>
        drills(end + 1) = drillOf([from * u, z], [neck * u, z], dr, D.id, true, 'inward'); %#ok<AGROW>
        run = [abs(from - S.way(end, 1)), dr; abs(z - zp), dp; from - neck, dr];
    end
    drills(end + 1) = drillOf([J.rg * u, z], [neck * u, z], j.d_mm, D.id, false, 'jet'); %#ok<AGROW>
    j.at = [J.rg * u, z];
    j.aim = [-u, 0];
    jets(J.jets(i)) = withWay(j, run, J.rg);
end
drills(end + 1) = drillOf([J.r * u, z], [J.ri * u, z], size_('coupling_hole_d'), J.part, false, 'shaft');
c = gbd.cad.rule('shaft_edge_chamfer');
joint = struct('part', J.part, 'd', 2 * J.ri, 'ring', J.z0 + c + [0, size_('plug_t')], 'd_open', 2 * J.ri - 6, ...
    'groove', struct('in', D.id, 'z', z + [-1 1] * size_('coupling_groove_w') / 2, 'd', 2 * J.rg, 'd_hub', 2 * J.r));
end

function [b, entry, X, why] = toMesh(X, t)
% One jet at a mesh: the tube goes on to it, or a short tube comes from a wall beside it. A drilling
% in a plate too thin for it costs LAST, more than any other way.
LAST = 5000;                                               % mm of tube
[b, entry, why] = deal([], [], 'mesh');
j = t.jets;
Q = j.nom_Lmin;
[bore, od] = tubeFor(Q, X.more);
loose = looseCost(X, bore, od, true);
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
    cost = free + 15 * (turn ~= 0) + outerWay(X, s, z) + loose(free);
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

% ---- from a wall beside the stage. In a plate too thin for a drilling the line comes in on its
% other side and goes through it along the axis. The drilling in such a plate is the last resort.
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
    own = abs(face - z) + 40 + further + loose(sum(vecnorm(diff(path), 2, 2)));
    if abs(face - z) < bend + 2 || own >= best || ~clearTube(X, path, od / 2)
        continue
    end
    dz = drillFor(Q, 0);
    if thinPlate(X, q, dz)
        beside = besidePlate(X, q, knee(1:2), 0, face, dz, Q, [], 2 * ahead - 1);
        if ~isempty(beside)
            cost = own + norm(diff(beside.path)) + outerWay(X, beside.L.s, beside.L.z);
            if cost < best
                best = cost;
                way = struct('type', 'plate', 'path', path, 'wall', q, 'tube', beside);
            end
            continue
        end
        own = own + LAST;
    end
    L = outwards(X, @(e) knee(1:2), @(d) planeIn(X, q, d), Q, @(e, z) [], best - own);
    if isempty(L)
        continue
    end
    zf = L.z;
    cost = own + L.length + outerWay(X, L.s, zf);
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
    [~, in] = pathHit(cavityAt(X.V, z), way.path(end - 1, 1:2), way.e);
    drills = drillOf(way.at, [in - od * way.e, z], od, host, false);      % clear of the wall at a slant
    b = branchOf(t, Q, drills, withWay(j, zeros(0, 2), 0));
    b.inner = [];
    b.route = flipud(way.path);            % the outer tube is put ahead of it
    L = struct('e', way.e, 's', way.s, 'at', way.at(1:2), 'd', od, 'length', NaN);
    [entry, X] = entered(X, L, z, way.at(1:2), drills);
    X.bars = [X.bars; pieces(way.path, od / 2)];
elseif strcmp(way.type, 'plate')
    [L, q] = deal(way.tube.L, way.tube);
    foot = way.path(3, :);
    corner = [foot(1:2), q.z];
    dz = drillFor(Q, 0);
    drills = [tubeHoles(q, od, way.wall.host), drillOf(q.path(1, :), corner, L.d, way.wall.host, false), ...
        drillOf(corner, foot, dz, way.wall.host, true)];
    b = branchOf(t, Q, drills, withWay(j, [L.length, L.d; abs(foot(3) - q.z), dz; ...
        sum(vecnorm(diff(way.path), 2, 2)), bore], 0));
    [entry, X] = entered(X, L, L.z, L.at, drills);
    [b, X] = withTube(b, X, q, od);
    b.inner = flipud(way.path);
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
    if thinPlate(X, way.wall, drillFor(Q, 0))
        why = 'thin';
    end
end
b.free_mm(2) = sum(vecnorm(diff(way.path), 2, 2));
X.bars = [X.bars; base, j.at, j.D_mm / 2];
end

% ---------------------------------------------------------------- the search

function L = outwards(X, from, zOf, Q, extra, limit, opt)
% The shortest drilling in a wall from a point out to a boss on the housing. from(e) is the
% point [x y] for the direction e, zOf(d) the height for the bore d, extra(e, z) a further
% drilling [x y z x y z r] that belongs to it, z the height. [] without room. L has e, d, z,
% length, s (where it leaves the housing) and at (the face of the boss). limit: what it may
% cost at most, Inf when left out. opt: skip, the bore it starts from; boss [x y R], the round
% boss it leaves where that stands in the open air; zone, the stretch of the housing whose
% outside it leaves through.
if nargin < 7
    opt = struct('skip', [], 'boss', [], 'zone', []);
end
V = X.V;
[~, od] = tubeFor(Q, X.more);
L = [];
best = Inf;
if nargin > 5
    best = limit;
end
bores = zeros(0, 5);
for s = V.bores(setdiff(1:numel(V.bores), opt.skip))
    bores(end + 1, :) = [s.xy, s.z0, s.z1, s.D / 2]; %#ok<AGROW>
end
bolts = boltsBeside(X, zOf(5), 2.5 + X.w);
for a = directions(X, (from([1 0]) + from([-1 0])) / 2, bolts)
    e = [cosd(a), sind(a)];
    p = from(e);
    [hit, s, ok] = exitOf(X, p, e, zOf(5), 5, opt);
    len = norm(hit + X.boss * e - p);
    cost = len + outerWay(X, s, zOf(5));
    if ~isempty(opt.boss)                                  % the tube that crosses the open end of the housing
        [~, out] = pathHit(X.V.shell, hit, e);
        cost = cost + 1.5 * max([0, norm(out - hit)]);
    end
    if ~ok || cost >= best || atBolt(bolts, p, e, len)
        continue
    end
    d = drillFor(Q, len);
    z = zOf(d);
    [hit, s, ok] = exitOf(X, p, e, z, d / 2 + X.w, opt);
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
            && all(bodyGap(q1, q2, r, V.clear) >= X.w - 1e-9) && seatsFree(V, q1, q2, r) && all(barGap(q1, q2, r, X.holes) >= X.gap) ...
            && all(barGap(q1, q2, r + X.w, X.bars) >= X.gap);
    end
    if ok && isempty(opt.zone)                             % the boss between the ribs of a nose, and the outer tube
        ok = plateGap([hit, z], way(4:6), d / 2 + X.w, V.plates, X.gap) >= X.gap ...
            && plateGap(way(4:6), way(4:6) + [200 * e, 0], 4, V.plates, X.gap) >= X.gap;
    end
    if ok && ~isempty(opt.boss)
        ok = legFree(X, at, e, z, opt.skip);
    elseif ok                                              % room for the tube beside the solid of a held liner
        ok = all(bodyGap([at, z], [at + 45 * e, z], od / 2, V.holds) >= X.gap) ...  % and the other lines
            && all(barGap([at, z], [at + 45 * e, z], od / 2, [X.bars; X.holes + [0 0 0 0 0 0 X.w]]) >= X.gap) ...
            && besideBox(X, [at, z], [at + 45 * e, z], od / 2);
    end
    if ok
        cost = cost + atSeats(X, way(1:3), way(4:6), d / 2);
    end
    if ok && cost < best
        best = cost;
        L = struct('e', e, 'd', d, 'z', z, 'length', norm(at - p), 's', s, 'at', at);
    end
end
end

function a = directions(X, c, bolts)
% The directions [deg] in which a line is looked for from the axis c: every 2.5 degrees and, where
% there are bolts beside it (boltsBeside), straight through the middle between each two of the
% flange. It has room there only within a millimetre or two.
a = 0:2.5:357.5;
if ~isempty(bolts) && ~isempty(X.V.tools)
    m = (X.V.tools.xy + X.V.tools.xy([2:end, 1], :)) / 2 - c;
    a = [a, mod(atan2d(m(:, 2), m(:, 1)), 360).'];
end
end

function cost = atSeats(X, a, b, r)
% What a drilling costs whose metal is cut back at the seats of the bolts (seatsFree): where another
% direction leaves them alone, it may be longer by so much.
CUT = 30;                                                  % 1 mm of metal cut away counts as so many mm of tube
[~, cut] = seatsFree(X.V, a, b, r);
cost = CUT * cut;
end

function B = boltsBeside(X, z, r)
% How far the axis of a line in the plane z whose metal has the radius r stays from the bolts of the
% flange, rows [x y mm], without a row for what it does not reach.
C = [X.V.clear; X.V.washers];
dz = max([C(:, 3) - z, z - C(:, 4), zeros(size(C, 1), 1)], [], 2);
in = dz < r - 1e-9;
far = C(:, 5) + sqrt(max(r^2 - dz.^2, 0));
k = size(X.V.clear, 1) + 1:size(C, 1);                     % the metal may be cut back at a seat (seatsFree)
far(k) = min(far(k), C(k, 5) + r - X.w + gbd.cad.oil.size('seat_play') + gbd.cad.oil.size('seat_land'));
B = [C(in, 1:2), far(in)];
end

function yes = atBolt(B, p, e, long)
% Whether a line from the point p in the direction e meets one of the bolts B (boltsBeside). It is
% quick and takes out most directions beside a flange; the whole check follows for the others.
v = B(:, 1:2) - p;
v = v - min(max(v * e.', 0), long) * e;
yes = any(vecnorm(v, 2, 2) < B(:, 3) - 1e-6);
end

function ok = legFree(X, at, e, z, skip)
% Whether an outer tube can come straight in to a boss that stands in the open air, from
% beyond the outline of the housing past the other bosses, ribs and tubes.
r = 4;                                                     % half of the widest usual tube
[~, out] = pathHit(X.V.shell, at, e);
if any(isnan(out))
    out = at;                                              % the boss lies beyond the outline
end
[a, b] = deal([at, z], [out + 45 * e, z]);
bosses = zeros(0, 5);
for s = X.V.bores(setdiff(1:numel(X.V.bores), skip))
    bosses(end + 1, :) = [s.xy, s.z0, s.z1, s.D / 2 + X.V.w]; %#ok<AGROW>
end
bosses = [bosses; holdsBut(X, skip, z, r)];
ok = all(bodyGap(a, b, r, X.V.turning, X.c) >= X.c) && all(bodyGap(a, b, r, bosses, X.gap) >= X.gap) ...
    && all(barGap(a, b, r, [X.bars; X.holes + [0 0 0 0 0 0 X.w]]) >= X.gap) && besideBox(X, a, b, r);
end

function ok = besideBox(X, a, b, r)
% Whether the last straight piece of an outer tube, a to b, passes the accessory gearbox and
% the bosses that carry it. A line that left the housing behind one of them would get no tube.
ok = isempty(X.V.keep) || prismGap(a, b, r, X.V.keep, X.gap) >= X.gap;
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

function [hit, s, ok] = exitOf(X, p, e, z, r, opt)
% Where a line in the plane z leaves the housing, over the joint flange where the bar of the
% radius r meets it. ok is false where it leaves at too flat an angle to be drilled. opt as
% that of outwards.
if nargin > 5 && ~isempty(opt.boss)
    hit = opt.boss(1:2) + opt.boss(3) * e;                 % a round boss, left at right angles
    s = pathHit(X.V.shell, p, e);
    if isnan(s)
        [~, k] = max(e * vertcat(X.V.shell.p).');
        xy = vertcat(X.V.shell.p);
        c = mean(xy, 1);
        s = pathHit(X.V.shell, c, (xy(k, :) - c) / norm(xy(k, :) - c));
    end
    ok = ~isnan(s);
    return
end
[~, k] = min(max([X.V.zones.z0] - z, z - [X.V.zones.z1]));
if nargin > 5 && ~isempty(opt.zone)
    k = opt.zone;
end
outline = X.V.zones(k).shell;
if any(z + r > X.V.flangeZ(:, 1) & z - r < X.V.flangeZ(:, 2))
    outline = X.V.flange;
end
[~, hit, n] = pathHit(outline, p, e);
s = pathHit(X.V.shell, p, e);
ok = ~isnan(s) && all(isfinite(hit)) && e * n.' >= cosd(50);
end

function ok = clearTube(X, path, r, skip)
% Whether a tube inside the housing keeps its distance to all that turns, to the bosses and
% to the drillings, which have one wall of material round them. skip: the bore whose boss it
% ends at, none when left out.
if nargin < 4
    skip = [];
end
bosses = [X.V.rings; boresBut(X, skip) + [0 0 0 0 X.V.w]; holdsBut(X, skip, path(1, 3), r)];
ok = true;
for q = pieces(path, r).'
    [a, b] = deal(q(1:3).', q(4:6).');
    ok = ok && all(bodyGap(a, b, r, X.V.turning, X.c) >= X.c - 1e-9) && all(bodyGap(a, b, r, bosses, X.gap) >= X.gap) ...
        && all(bodyGap(a, b, r, X.V.clear, X.w) >= X.w) && seatsFree(X.V, a, b, r) ...
        && all(barGap(a, b, r, X.bars) >= X.gap) && all(barGap(a, b, r + X.w, X.holes) >= X.gap);
end
end

function B = boresBut(X, skip)
% The bores of the bearing seats but the one with the number skip, rows [x y z0 z1 R].
B = zeros(0, 5);
for s = X.V.bores(setdiff(1:numel(X.V.bores), skip))
    B(end + 1, :) = [s.xy, s.z0, s.z1, s.D / 2]; %#ok<AGROW>
end
end

function H = holdsBut(X, skip, z, r)
% The solids round the held liners that a tube of the radius r keeps clear of. It begins at
% the height z at the liner in the bore skip, so on the rim of the solid that is there.
H = X.V.holds;
for s = X.V.bores(skip)
    H = holdsAt(X, s.xy, z, r);
end
end

function [others, here] = holdsAt(X, xy, z, r)
% The solids of the held liners, those on the axis xy that cover the height z over the
% radius r apart from the others.
H = X.V.holds;
in = vecnorm(H(:, 1:2) - xy, 2, 2) < 1e-6 & H(:, 3) <= z - r & H(:, 4) >= z + r;
[others, here] = deal(H(~in, :), H(in, :));
end

function cost = outerWay(X, s, z)
% What it costs to leave the housing at s in the plane z, in millimetres of drilling: the
% way of the outer tube to the left side, a millimetre of it at 0.4, and 200 for each line
% that leaves beside it in nearly the same plane, as the two tubes would be in each other's
% way. A place behind the accessory gearbox costs 2000: no tube comes there from outside.
d = mod([X.left; X.taken(:, 1)] - s, X.around);
d = min(d, X.around - d);
own = sort([z, min(max(z, X.V.span(1) - 30), X.V.span(2) + 30)]);
cost = 0.4 * d(1) + 200 * nnz(d(2:end) < 45 & X.taken(:, 2) < own(2) + 30 & X.taken(:, 3) > own(1) - 30);
d = mod(X.blocked(:, 1) - s, X.around);
cost = cost + 2000 * any(min(d, X.around - d) <= 5 & X.blocked(:, 2) < z & X.blocked(:, 3) > z);
end

function [side, blocked] = freeSide(X, dir)
% The side of the housing the manifold belongs to: the left one, or the right one where an
% accessory gearbox takes more of the left. blocked: where that gearbox stands beside the
% housing, rows [s z0 z1], every 10 mm of the way s round the shell.
side = X.left;
blocked = zeros(0, 3);
r = 10;                                                    % a tube, at the height of the inner lane
for s = 0:10:X.around
    [p, n] = pathAt(X.V.shell, s);
    q = p + (X.V.flange_w + X.boss + 3 * r) * n;
    for k = reshape(X.V.keep, 1, [])
        m = (k.z0 + k.z1) / 2;
        if prismGap([q, m], [q, m], r, k, X.gap) < X.gap
            blocked(end + 1, :) = [s, k.z0 - r - X.gap, k.z1 + r + X.gap]; %#ok<AGROW>
        end
    end
end
here = unique(blocked(blocked(:, 2) < X.V.span(2) & blocked(:, 3) > X.V.span(1), 1));
other = leftOf(X.V.shell, -dir);
beside = @(at) nnz(min(mod(here - at, X.around), X.around - mod(here - at, X.around)) < X.around / 4);
if beside(other) < beside(side)
    side = other;
end
end

function s = leftOf(shell, dir)
% The middle of the left side of the housing: seen from the front with dir downwards.
L = gbd.cad.oil.down(shell, [dir(2), -dir(1)]);
s = pathHit(shell, L.low - L.dir, L.dir);
end

function [entry, X] = entered(X, L, z, at, drills)
% The boss on the housing, and the drillings among what stands in the way of the next line.
% taken: where the line leaves, and the stretch its tube runs along the axis to the manifold.
entry = struct('at', [at, z], 'e', L.e, 'z', z, 's', L.s);
X.taken(end + 1, :) = [L.s, sort([z, min(max(z, X.V.span(1) - 30), X.V.span(2) + 30)])];
for q = drills
    X.holes(end + 1, :) = [q.from, q.to, q.d_mm / 2];
end
end

% ---------------------------------------------------------------- outside the housing

function [B, M, F, other] = outside(B, E, X)
% The manifold on the left side and the tubes from it round the housing.
other = [];
F = struct('code', {}, 'msg_tr', {}, 'msg_en', {});
size_ = @(id) gbd.cad.oil.size(id);
W = size_('manifold_width');
total = 0;
for k = 1:numel(B)
    total = total + sum([B(k).jets.nom_Lmin]);
end
dm = max([ceil(sqrt(4 * total / 6e4 / (pi * size_('v_line'))) * 1e3), 8, B.bore_mm]);      % no narrower than a tube at it
od = max([B.tube_mm]);
flange = X.V.flange_w;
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
reach = 2 * dm + max([size_('filter_L'), size_('thermostat_L'), size_('regulator_L'), size_('sample_L')]);
best = Inf;
sM = left;
for shift = 0:5:around / 4
    for sign_ = [1 -1]
        here = left + sign_ * shift;
        d = mod(s - here, around);
        d = min(d, around - d);
        cost = sum(d) + 0.5 * shift + 1e4 * nnz(d < room);
        if cost >= best - 1e-9
            continue
        end
        [q, out] = pathAt(lane, here);     % the block and what is bolted to its outer face
        for far = [0, 0.5, 1] * reach
            at = q + far * out;
            cost = cost + 1e5 * (prismGap([at, X.V.span(1)], [at, X.V.span(2)], W / 2, X.V.keep, X.gap) < X.gap);
        end
        if cost < best - 1e-9
            [best, sM] = deal(cost, here);
        end
    end
end
[c, n] = pathAt(lane, sM);
t = [-n(2), n(1)];
for j = 3:-1:1                             % the lanes one over the other
    path = lane;
    if j > 1
        path = offsetPath(X.V.shell, level + (j - 1) * (od + X.gap));
    end
    at = zeros(1, numel(E));
    for k = 1:numel(E)
        at(k) = pathHit(path, E(k).at(1:2) - 5 * E(k).e, E(k).e);
    end
    from = pathHit(path, c - n, n);
    round_ = pathLength(path);
    lanes(j) = struct('path', path, 'around', round_, 'from', from, 's', at, 'way', mod(at - from, round_), 'c', c, 't', t);
end

% ---- the tubes, the shortest first. A later one may cross those that lie already, at a price
% that rises every time a tube is taken up again: the crossed ones then look for another way
way = mod(s - sM, around);
[~, queue] = sort(min(way, around - way));
paths = cell(1, numel(B));
taken = zeros(1, numel(B));                % how often each tube was taken up
soft = zeros(0, 8);                        % the tubes that lie, the last column their number
left = 12 * numel(B);
while ~isempty(queue) && left > 0
    [k, left] = deal(queue(1), left - 1);
    queue(1) = [];
    [paths{k}, met] = roundTo(X, lanes, k, E(k), B(k), W, soft, taken);
    if isempty(paths{k})
        continue                                           % no way even across the others
    end
    for j = met
        paths{j} = [];
        taken(j) = taken(j) + 1;
        soft = soft(soft(:, 8) ~= j, :);
        queue(end + 1) = j; %#ok<AGROW>
    end
    own = pieces(paths{k}, B(k).tube_mm / 2);
    soft = [soft; own, repmat(k, size(own, 1), 1)]; %#ok<AGROW>
end
zs = NaN(1, numel(B));
for k = 1:numel(B)
    if isempty(paths{k})
        F(end + 1) = gbd.cad.oil.finding('no_room_tube', nameOf(B(k))); %#ok<AGROW>
        continue
    end
    zs(k) = paths{k}(1, 3);
    [B(k).route, B(k).outer] = joined(paths{k}, B(k).route(2:end, :));      % one tube up to the jet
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
    for open = [false, true]
        most = gbd.cad.oil.span(b.tube_mm, b.bore_mm, open, X.rho, X.f_need);
        if b.free_mm(1 + open) > most
            F(end + 1) = gbd.cad.oil.finding('tube_long', nameOf(b), round(b.free_mm(1 + open)), floor(most)); %#ok<AGROW>
        end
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
of = find(ok);
other = @(k, B) otherWays(X, lanes, of(k), E(of(k)), B, k, W);
end

function next = otherWays(X, lanes, k, entry, B, own, W)
% The other ways of the outer tube own round the housing. next() is the next free one that
% crosses no other tube, [] when none is left. The short ones come first, and before them those
% on which the clamps seem to find a place. k: the number of the tube on the lanes.
od = B(own).tube_mm;
most = gbd.cad.oil.span(od, B(own).bore_mm, false, X.rho, X.f_need);
soft = zeros(0, 7);
for b = B([1:own - 1, own + 1:end])
    soft = [soft; pieces(b.outer, b.tube_mm / 2)]; %#ok<AGROW>
end
found = cell(1, 0);
cost = zeros(1, 0);
off = offsets(od);
near = min(max(entry.z, X.V.span(1) - 30), X.V.span(2) + 30);
q = X.V.zones(abs(([X.V.zones.z0] + [X.V.zones.z1]) / 2 - entry.z) > ([X.V.zones.z1] - [X.V.zones.z0]) / 2);
for i = 1:numel(q)                                         % and in the planes of the other parts of the housing
    off = [off, (q(i).z0 + od:2 * od:q(i).z1 - od) - near]; %#ok<AGROW>
end
for off = off
    for n = 1:numel(lanes)
        for sense = [1 -1]
            [path, low, c, last] = oneWay(X, lanes(n), k, entry, od, W, off, n, sense, Inf);
            if isempty(path)
                continue
            end
            for way = {path, low, overRibs(X, path(1:last + 1, :), entry, od)}
                if ~isempty(way{1}) && ~any(meets(X, way{1}, od / 2, soft))
                    found{end + 1} = way{1}; %#ok<AGROW>
                    bare = bareLength(X, way{1}, last, od);
                    cost(end + 1) = c + (bare > most) * (LOOSE() + 3 * (bare - most)); %#ok<AGROW>
                end
            end
        end
    end
end
[~, order] = sort(cost);
found = found(order);
next = @step;

    function path = step()
        path = [];
        while isempty(path) && ~isempty(found)
            if clearOutside(X, found{1}, od / 2)
                path = found{1};
            end
            found(1) = [];
        end
    end
end

function c = LOOSE()
c = 300;                                                   % mm of tube, what a way costs that clamps cannot hold
end

function off = offsets(od)
% How far beside the plane of its boss a tube may go round the housing, the nearest first.
off = [0, reshape([1; -1] * [3:0.5:8, 9:30], 1, [])] * od;
end

function [path, low, cost, last] = oneWay(X, L, k, entry, od, W, off, n, sense, limit)
% The way of an outer tube from the manifold to its boss along the lane L, the n-th one, off mm
% beside the plane of the boss, and the way low along a nose, [] where there is none. cost: its
% length and what it is worse by, in mm of tube, less than limit. last: the pieces round the
% housing.
[path, low, cost, last] = deal([], [], Inf, 0);
span = X.V.span + [-30, 30];               % where the manifold may stand
z = min(max(entry.z, span(1)), span(2)) + off;
if z < span(1) - 1e-9 || z > span(2) + 1e-9 || abs(z - entry.z) > 1e-9 && abs(z - entry.z) < 3 * od
    return
end
len = L.way(k);
if sense < 0
    len = L.around - len;
end
if len <= W / 2 + 3 * od
    return
end
cost = len + 3 * min(abs(off), 8 * od) + abs(z - entry.z) + 60 * (n - 1);
if cost >= limit
    return
end
[c, t] = deal(L.c, L.t);
% square out of the side face, then along the lane
xy = [c + sense * (W / 2 + [0; 1.5 * od]) * t; ...
    pathWalk(L.path, L.from + sense * (W / 2 + 3 * od), L.s(k), sense)];
% two corners close to each other would leave no room to bend the tube there
last = size(xy, 1);
for i = last - 1:-1:3
    if norm(xy(i, :) - xy(last, :)) < 2.5 * od
        xy(i, :) = [];
        last = last - 1;
    else
        last = i;
    end
end
round_ = [xy, repmat(z, size(xy, 1), 1)];
path = round_;
if abs(z - entry.z) > 1e-9
    path(end + 1, :) = [xy(end, :), entry.z];
end
path(end + 1, :) = entry.at;
low = lowWay(X, round_, entry, od);
last = size(xy, 1) - 1;
end

function [found, met] = roundTo(X, lanes, k, entry, b, W, soft, taken)
% The shortest free way of an outer tube from the manifold round the housing to the boss k, []
% without one: from the side face of the manifold along a lane, in the plane of the boss or in
% one beside it, then along the axis into its plane, and in. To a boss on a nose it goes low
% along the nose where it can (lowWay). The inner lane comes first; a tube
% that would meet another one there goes over it on the next lane. soft: the pieces of the
% tubes that lie, rows [x1 y1 z1 x2 y2 z2 r number]. met: the numbers of those the way crosses,
% which costs CROSS each and more for one that was taken up before (taken).
% A way on which no clamps can hold the tube as often as it needs costs LOOSE.
CROSS = 150;                                               % mm of tube
od = b.tube_mm;
most = gbd.cad.oil.span(od, b.bore_mm, false, X.rho, X.f_need);      % free length of a tube
found = [];
met = [];
best = Inf;
for off = offsets(od)
    for n = 1:numel(lanes)
        L = lanes(n);
        if min(L.way(k), L.around - L.way(k)) + 60 * (n - 1) >= best
            continue
        end
        for sense = [1 -1]
            [path, low, cost, last] = oneWay(X, L, k, entry, od, W, off, n, sense, best);
            if isempty(path)
                continue
            end
            over = unique(soft(meets(X, path, od / 2, soft), 8)).';
            if ~isempty(low)
                under = unique(soft(meets(X, low, od / 2, soft), 8)).';
                if sum(1 + taken(under)) <= sum(1 + taken(over))
                    [path, over] = deal(low, under);
                end
            end
            cost = cost + CROSS * sum(1 + taken(over));
            if cost < best                                 % a way that leaves clamps no room costs LOOSE
                cost = cost + LOOSE() * (bareLength(X, path, last, od) > most);
            end
            if cost < best && clearOutside(X, path, od / 2)
                best = cost;
                found = path;
                met = over;
            end
        end
    end
end
end

function gap = bareLength(X, path, n, od)
% The longest piece of an outer tube along which no clamp finds a place. n: the first pieces of
% the path, those that go round the housing. A post stands under those and under a piece along the
% axis, where the housing is not too far away, and on the end wall of a wide part under a piece
% inwards just before it. None stands on a flange.
FOOT = 10;                                                 % mm, half a post and a little more
c = clampFor(od);
if isempty(c)
    gap = Inf;
    return
end
high = gbd.cad.oil.size('clamp_post') * 2 * gbd.cad.rule('hold_edge') * 5;                 % the screws are M5
v = diff(path);
L = vecnorm(v, 2, 2);
from = [0; cumsum(L)];
take = bendsOf(path, od) + c.width / 2 + gbd.cad.oil.size('clamp_bend');
gap = 0;
last = 0;                                                  % up to here the tube can be held
for i = 1:numel(L)
    if from(i) + take(i) > from(i + 1) - take(i + 1)
        continue
    end
    u = v(i, 3) / L(i);
    if i > n && abs(u) < 0.9                               % straight towards the housing
        s = onEndWall(X, path(i, :), path(i + 1, :), od, high);
        s = from(i) + [max(s(1), take(i)), min(s(2), L(i) - take(i + 1))];
        if s(2) >= s(1)
            gap = max(gap, s(1) - last);
            last = max(last, s(2));
        end
        continue
    end
    mid = (path(i, 1:2) + path(i + 1, 1:2)) / 2;
    for q = X.V.zones(order(u, numel(X.V.zones)))
        z = subtract([q.z0 + FOOT, q.z1 - FOOT], X.V.flangeZ + [-FOOT, FOOT]);
        z = z(repmat(offOutline(q.shell, mid) <= high, size(z, 1), 1), :);
        if u < -0.9
            z = flipud(z);
        end
        for r = z.'
            if abs(u) < 0.9
                if path(i, 3) < r(1) || path(i, 3) > r(2)
                    continue
                end
                s = [from(i), from(i + 1)];
            else
                s = sort(from(i) + (r.' - path(i, 3)) / u);
            end
            s = [max(s(1), from(i) + take(i)), min(s(2), from(i + 1) - take(i + 1))];
            if s(2) >= s(1)
                gap = max(gap, s(1) - last);
                last = max(last, s(2));
            end
        end
    end
end
gap = max(gap, from(end) - last);
end

function s = onEndWall(X, a, b, od, high)
% The piece [from to] of a way inwards from a to b [mm] under which a post finds the end wall of a
% wide part of the housing, [Inf -Inf] without one. high: the longest post.
FOOT = 10;                                                 % mm, half a post and a little more
s = [Inf, -Inf];
z = a(3);
if abs(b(3) - z) > 1
    return
end
beside = X.V.zones([X.V.zones.z0] < z & [X.V.zones.z1] > z);
for q = X.V.zones
    d = max(z - q.z1, q.z0 - z);
    if d < postRoom(X.V, od) - 1e-6 || d > high
        continue
    end
    s = [max(0, offOutline(q.shell, a(1:2)) + FOOT), norm(b - a)];
    for w = beside
        s(2) = s(2) - max(0, FOOT - offOutline(w.shell, b(1:2)));
    end
    if s(2) >= s(1)
        return
    end
end
end

function k = order(u, n)
% The zones of the housing in the order in which the tube passes them.
k = 1:n;
if u < 0
    k = n:-1:1;
end
end

function z = subtract(z, gone)
% What the pieces gone, rows [from to], leave of the pieces z.
for g = gone.'
    z = [z(:, 1), min(z(:, 2), g(1)); max(z(:, 1), g(2)), z(:, 2)];
    z = sortrows(z(z(:, 2) > z(:, 1), :));
end
end

function d = offOutline(shell, p)
% How far a point lies outside an outline, seen from the middle of the outline.
xy = vertcat(shell.p);
c = (max(xy, [], 1) + min(xy, [], 1)) / 2;
for s = shell
    if strcmp(s.type, 'arc')
        c = s.c;                                           % a round housing is one arc
    end
end
e = (p - c) / max(norm(p - c), 1e-9);
[~, at] = pathHit(shell, c, e);
d = (p - at) * e.';
end

function path = lowWay(X, path, entry, od)
% A tube to a boss on a nose: behind the wide part of the housing it goes in first and then
% along the nose, just over the boss, where short posts can hold it. Between the ribs of the nose
% it lies a little to one side where a clamp needs the room. Where the ribs are close it stays
% there until shortly before the boss, and high enough for the clamp to pass over the ribs. The
% piece inwards runs so far before the end wall of the wide part that a clamp can hold it there.
% [] where the nose is no lower than the wide part, or without a free way.
e = entry.e;
side = [-e(2), e(1)];
r = od / 2;
piece = 4.5 * od;                                          % room for a bend at both ends
low = entry.at(1:2) + 2.5 * od * e;
z = path(end, 3);
to = sign(entry.z - z);
if (path(end, 1:2) - low) * e.' < piece || abs(entry.z - z) < piece
    path = [];
    return
end
start = path;
if ~clearOutside(X, [path; entry.at], r, 1:size(path, 1) - 1)
    path = [];
    return
end
foot = entry.at(1:2) - (entry.at(1:2) * e.') * e;          % on the ray through the boss, inside the nose
aside = zeros(1, 0);                                       % how far to the side it may lie at the boss
for by = [0, reshape([1; -1] * (2:2:16), 1, [])]
    if clearOutside(X, [low + by * side, entry.z; entry.at], r)
        aside(end + 1) = by; %#ok<AGROW>
    end
end
heights = [z, z + to * piece:to * 3:entry.z - to * piece];
for t = [heights, heights; repelem([postRoom(X.V, od), r + X.gap], numel(heights))]
    [at, room] = deal(t(1), t(2));                         % first with room for a clamp before the end wall
    [z0, z1] = bounds([at, entry.z]);
    free = ~any(X.V.flangeZ(:, 1) < z1 + r + X.gap & X.V.flangeZ(:, 2) > z0 - r - X.gap);
    on = 0;                                                % how far out the nose reaches there
    for q = X.V.zones
        if free && q.z0 < z1 + room && q.z1 > z0 - room
            [~, p] = pathHit(q.shell, foot, e);
            free = (low - p) * e.' >= r + X.gap;           % false for NaN as well
            on = max(on, p * e.');
        end
    end
    if ~free
        continue
    end
    if at ~= z
        start = [path; path(end, 1:2), at];
        if ~clearOutside(X, [start; entry.at], r, size(path, 1))
            continue
        end
    end
    kept = [];
    for by = aside
        q = [start; low + by * side, at; low, entry.z; entry.at];
        if ~clearOutside(X, q, r, size(start, 1):size(start, 1) + 1)
            continue
        end
        if isempty(kept)
            kept = q;
        end
        if clampFits(X, q(end - 2, :), q(end - 1, :), e, on, od)
            path = q;
            return
        end
    end
    for by = [repelem(0:4:32, 8); repmat([12 -12 11 -11 10 -10 13 -13], 1, 9)]
        near = entry.z - to * (piece + 3 * norm(by));      % the last piece turns to the boss, 1 in 3
        beside = low + by(1) * e + by(2) * side;
        if isempty(kept) || to * (near - at) < piece || (path(end, 1:2) - beside) * e.' < piece
            break
        end
        q = [start; beside, at; beside, near; low, entry.z; entry.at];
        middle = (q(end - 3, :) + q(end - 2, :)) / 2;      % the ribs are higher near the wide part
        if clampFits(X, q(end - 3, :), middle, e, on, od) && clearOutside(X, q, r, size(start, 1):size(start, 1) + 2)
            path = q;
            return
        end
    end
    if ~isempty(kept)
        path = kept;
        return
    end
end
path = [];
end

function path = overRibs(X, path, entry, od)
% A tube to a boss on a nose whose ribs stand too close for a post: down to the wide part of the
% housing, along it to a last clamp just before its end wall, and from there straight over the
% edges of the ribs. path: the way round the housing. [] where there is no such way.
[c, whole] = deal(clampFor(od), path);
path = [];
nose = find([X.V.zones.z0] <= entry.z & [X.V.zones.z1] >= entry.z, 1);
if isempty(c) || isempty(whole) || isempty(nose)
    return
end
z = whole(end, 3);
to = sign(entry.z - z);
if to == 0 || nose - to < 1 || nose - to > numel(X.V.zones)
    return
end
wide = X.V.zones(nose - to);
wall = max(to * [wide.z0, wide.z1]) * to;                  % its end wall
e = entry.e;
foot = entry.at(1:2) - (entry.at(1:2) * e.') * e;
low = entry.at(1:2) + 2.5 * od * e;
top = @(q) surfaceAt(q.shell, foot, e);
hole = 4 * 5;                                              % the screws are M5; none of their holes is deeper
out = top(wide) + od / 2 + gbd.cad.oil.size('clamp_cushion') + c.band + hole;
drop = whole(end, 1:2) * e.' - out;
if ~(drop >= 0) || low * e.' > out
    return
end
half = gbd.cad.rule('hold_edge') * 5 + 1;                  % half a post
last = wall + to * (c.width / 2 + gbd.cad.oil.size('clamp_bend') - half);      % and the bend after it
last = last + to * gbd.cad.oil.size('tube_bend') * od * tan(atan2(out - low * e.', abs(entry.z - last)) / 2);
first = z + to * drop;
if to * (last - first) < 2 * c.width + 2 * gbd.cad.oil.size('clamp_bend') + 3 * od ...
        || any(X.V.flangeZ(:, 1) < max(z, last) + od / 2 + X.gap & X.V.flangeZ(:, 2) > min(z, last) - od / 2 - X.gap)
    return
end
way = [whole; foot + out * e, first; foot + out * e, last; low, entry.z; entry.at];
for s = 0:0.05:1                                           % the sloping piece over the nose
    p = way(end - 2, :) + s * (way(end - 1, :) - way(end - 2, :));
    if ~(p(1:2) * e.' - top(X.V.zones(nose)) >= od / 2 + X.gap)
        return
    end
end
path = way;
end

function at = surfaceAt(shell, foot, e)
% How far out the outline of a housing lies on the ray from foot along e, NaN without a hit.
[~, p] = pathHit(shell, foot, e);
at = (p - foot) * e.';
end

function ok = clampFits(X, a, b, e, on, od)
% Whether the ribs of a nose leave room for a clamp and its post on the tube from a to b, a third
% of the way along. e points outwards, on is the distance of the surface of the nose from the axis.
ok = false;
c = clampFor(od);
if isempty(c)
    return
end
p = a + (b - a) / 3;
half = c.width / 2 * [0 0 1];
R = od / 2 + gbd.cad.oil.size('clamp_cushion') + c.band;
post = gbd.cad.rule('hold_edge') * 5;                      % the screws are M5
down = p(1:2) * e.' - on;
if plateGap(p - half, p + half, R, X.V.plates, X.gap) < X.gap
    return
end
s = X.V.clamp_screw;
up = 2 * c.band - R;                                       % the seat of the head, below the middle of the tube
high = up + s.head + gbd.cad.oil.size('clamp_tool');
for side = [1 -1]
    q = p + side * c.reach * [-e(2), e(1), 0];
    if plateGap(q + (up + s.head) * [e, 0], q + high * [e, 0], 0.8 * s.s, X.V.plates, X.gap) < X.gap
        continue                                           % no room for the tool
    end
    for wide = [1, 4/3, 5/3, 2]                            % the post stands clear or grows into a rib
        ok = ok || besideRibs(q - R * [e, 0], q - down * [e, 0], wide * post, X.V.plates, X.gap);
    end
end
end

function hit = meets(X, path, r, soft)
% Which of the pieces soft an outer tube comes too close to.
hit = false(size(soft, 1), 1);
for q = pieces(path, r).'
    hit = hit | barGap(q(1:3).', q(4:6).', r, soft(:, 1:7)) < X.gap;
end
end

function ok = clearOutside(X, path, r, some)
% Whether an outer tube keeps clear of what turns, of the bosses round the drillings, of the
% tubes inside and of the accessory gearbox. some: the numbers of the pieces to look at.
% Its end stands on its own boss, so the last piece is not held against the bosses.
Q = pieces(path, r);
ok = true;
H = X.V.holds;
on = vecnorm(H(:, 1:2) - path(end, 1:2), 2, 2) < H(:, 5) + X.boss + 1 & H(:, 3) <= path(end, 3) - r & H(:, 4) >= path(end, 3) + r;
bosses = H(~on, :);
for s = X.V.bores
    if norm(path(end, 1:2) - s.xy) > s.D / 2 + X.V.w + X.boss + 1 || path(end, 3) < s.z0 - 1 || path(end, 3) > s.z1 + 1
        bosses(end + 1, :) = [s.xy, s.z0, s.z1, s.D / 2 + X.V.w]; %#ok<AGROW>
    end
end
if nargin < 4
    some = 1:size(Q, 1);
end
all_ = [X.bars; X.holes + [0 0 0 0 0 0 X.w]];
for i = some
    [a, b] = deal(Q(i, 1:3), Q(i, 4:6));
    bars = all_;
    if i >= size(Q, 1) - 1
        own = vecnorm(bars(:, 1:3) - path(end, :), 2, 2) < 1e-6 | vecnorm(bars(:, 4:6) - path(end, :), 2, 2) < 1e-6;
        bars = bars(~own, :);
    end
    ok = all(barGap(a, b, r, bars) >= X.gap) && all(bodyGap(a, b, r, X.V.turning, X.c) >= X.c) ...
        && all(bodyGap(a, b, r, bosses, X.gap) >= X.gap) && plateGap(a, b, r, X.V.plates, X.gap) >= X.gap ...
        && prismGap(a, b, r, X.V.keep, X.gap) >= X.gap;
    if ~ok
        return
    end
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

function [bore, od] = tubeFor(Q, more)
% The bore of a tube in whole millimetres, no faster than v_line, and its outer diameter, both more mm wider.
size_ = @(id) gbd.cad.oil.size(id);
bore = max(size_('tube_bore_min'), ceil(sqrt(4 * Q / 6e4 / (pi * size_('v_line'))) * 1e3 - 1e-9)) + more;
od = bore + 2 * size_('tube_wall');
end

function d = drillOf(from, to, bore, in, plug, kind)
if nargin < 6
    kind = '';
end
d = struct('from', from, 'to', to, 'd_mm', bore, 'in', in, 'plug', plug, 'kind', kind);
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
[bore, od] = tubeFor(Q, 0);
b = struct('id', t.id, 'serves', {t.serves}, 'rotating', false, 'route', [], 'inner', [], 'bore_mm', bore, ...
    'tube_mm', od, 'drills', drills, 'jets', rmfield(jets, {'feed', 'turn'}), 'length_mm', NaN, 'bends', NaN, 'r_feed_mm', 0, 'rpm', 0, ...
    'sleeve', [], 'pins', [], 'bore', [], 'joint', [], 'free_mm', [0 0], 'outer', [], 'shared', []);
end
