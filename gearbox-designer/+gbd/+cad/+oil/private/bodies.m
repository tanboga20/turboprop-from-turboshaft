function V = bodies(P)
%BODIES What the oil system has to keep clear of, as upright cylinders.
%   V = bodies(P) for a part plan P (gbd.cad.partPlan). Lengths in mm in the frame of the
%   assembly. Fields:
%     turning     rows [x y z0 z1 R]: the room every turning part sweeps, step by step along
%                 its axis, its teeth as a full tip cylinder. A carrier and what it carries
%                 turn about the axis of their stage
%     part        the id of the part of each row of turning
%     bores       struct array of the bearing seats in the housing, one for each hole: xy, D,
%                 z0, z1, wall (the row of walls that holds it) and host (the part of the
%                 housing)
%     seats       struct array of the bearings in them: xy, d, D, z0, z1, wall, host, part and
%                 instance of the bearing, mid and B, the middle and the length of the stretch
%                 where it lies in its bore, bore (its row of bores) and liner (its row of
%                 liners, 0 in the bare housing or in a liner without a shoulder)
%     liners      struct array of the steel liners with a shoulder (gbd.cad.part.liner): part
%                 and instance, xy, R, z0, z1, flange (the faces of the shoulder), oil (z of
%                 its oil drilling), ri (its bore), closed, groove [width depth], bore, wall,
%                 host and seats (rows of seats)
%     plates      rows [angle t r_in r_wall r_tip z_wall z_tip]: the ribs that tie the noses
%                 to the walls they stand on (gbd.cad.part.gussetAt)
%     rings       rows [x y z0 z1 R]: the ring gears with the sleeves that hold them;
%                 ringSeats the same for the bores of these sleeves
%     holds       rows [x y z0 z1 R]: the solid of the housing round the step and round the
%                 screws of a held liner, and its retaining ring with the heads of the screws
%                 (gbd.cad.plan.linerHold)
%     retainers   rows [x y z0 z1 R] of the covers screwed on the bearing seats
%     zones       struct array of the stretches of the housing with one outline: z0, z1, shell
%                 and cavity, the outlines (gbd.cad.hullOutline) of its outside and inside
%     shell, cavity   those of the largest outline, span [z0 z1] the stretch that has it
%     flange      outline of the joint flanges, flange_w their width beside the shell, which
%                 follows their bolts; flangeZ rows [z0 z1], one per part
%     joints      the planes in which two parts of the housing meet
%     keep        the room of the accessory gearbox (gbd.cad.agb.room), empty without one
%     bolts       rows [x y z0 z1 R] of the holes in the flanges
%     washers     rows [x y z0 z1 R]: washer, head and nut of the bolts of the joint between the halves,
%                 first at the rear face of the flange for all bolts, then at its front face
%     tools       what a socket needs at these bolts: xy (rows [x y]), z (the rear and the front face of the
%                 flange), R, the radius of the socket, seat, that of the washer, near and far, how far
%                 head or nut and how far the socket on them reach from the rear and the front face; []
%                 without such bolts
%     clear       rows [x y z0 z1 R]: the holes in the flanges and the sockets that a drilling with its
%                 metal keeps clear of (private/boltRoom)
%     walls       struct array: name, z0, z1, host and outer, true for a wall with the open
%                 air on one side: the end walls and the plate that closes the wide part of
%                 the housing round a nose; open, the radius of the hole in it round the
%                 output axis, 0 for none
%     parts       struct array id, z0, z1, plate of the parts of the housing; plate is true
%                 for one without a shell, bolted between the halves
%     z0, L, w    its rear and front face and its wall thickness
%     metal       the material round a drilling: that thickness, but no more than the rule
%                 housing_wall, as a sized shell may be thicker

w = P.parts(strcmp({P.parts.id}, 'housing_rear'));
halves = P.parts(strcmp({P.parts.kind}, 'housing'));
V.turning = zeros(0, 5);
V.part = {};
for p = P.parts
    if any(strcmp(p.kind, {'housing', 'ring', 'bearing', 'liner', 'retainer'})) && ~startsWith(p.id, 'planet_rollers')
        continue
    end
    steps = stepsOf(p);
    t = vertcat(p.instances.t);
    orbit = startsWith(p.id, 'planet');
    if orbit
        axis = mean(t(:, 1:2), 1);
        rows = [axis, t(1, 3) + steps(1, 1), t(1, 3) + steps(end, 2), ...
            hypot(t(1, 1) - axis(1), t(1, 2) - axis(2)) + max(steps(:, 3))];
    else
        rows = zeros(0, 5);
        for k = 1:size(t, 1)
            rows = [rows; repmat(t(k, 1:2), size(steps, 1), 1), t(k, 3) + steps(:, 1:2), steps(:, 3)]; %#ok<AGROW>
        end
    end
    V.turning = [V.turning; rows];
    V.part = [V.part, repmat({p.id}, 1, size(rows, 1))];
end

wall = valueOf(w, 'wall');
V.w = wall;
V.metal = min(wall, gbd.cad.rule('housing_wall'));
V.clamp_screw = clampScrew(gbd.mat.physics(halves(1)));
V.flange_w = valueOf(w, 'flange_w');
[V.zones, V.parts] = deal(struct('z0', {}, 'z1', {}, 'shell', {}, 'cavity', {}), struct('id', {}, 'z0', {}, 'z1', {}, 'plate', {}));
V.flange = [];
V.flangeZ = zeros(0, 2);
V.bolts = zeros(0, 5);
V.plates = zeros(0, 7);
for p = halves
    span = zeros(0, 2);
    plate = true;
    for f = p.features
        a = f.args;
        if startsWith(f.name, 'Shell')
            inside = p.features(strcmp({p.features.name}, strrep(f.name, 'Shell', 'Cavity'))).args.outline;
            V.zones(end + 1) = struct('z0', a.z0, 'z1', a.z1, 'shell', a.outline, 'cavity', inside);
            span(end + 1, :) = [a.z0, a.z1]; %#ok<AGROW>
            plate = false;
        elseif strcmp(f.name, 'Flange')
            V.flange = a.outline;
            V.flangeZ(end + 1, :) = [a.z0, a.z1];
            span(end + 1, :) = [a.z0, a.z1]; %#ok<AGROW>
        elseif isfield(a, 'angle')
            V.plates(end + 1, :) = [a.angle, a.t, reshape(a.r, 1, 3), reshape(a.z, 1, 2)];
        elseif any(strcmp(regexprep(f.name, '_\d+$', ''), {'FlangeHoles', 'DowelHoles', 'ScrewHoles'}))
            n = size(a.circles, 1);
            V.bolts = [V.bolts; a.circles(:, 1:2), repmat([a.z0, a.z1], n, 1), a.circles(:, 3) / 2];
        end
    end
    V.parts(end + 1) = struct('id', p.id, 'z0', min(span(:, 1)), 'z1', max(span(:, 2)), 'plate', plate);
end
[V.z0, V.L] = deal(min([V.parts.z0]), max([V.parts.z1]));
[V.tools, V.washers] = toolsOf(P, halves, V.flangeZ);
V.clear = boltRoom(V, zeros(0, 7));
faces = uniquetol([[V.parts.z0], [V.parts.z1]], 1e-6, 'DataScale', 1);
V.joints = faces(faces > V.z0 + 1e-6 & faces < V.L - 1e-6);
A = arrayfun(@(q) gbd.cad.profileArea(q.shell), V.zones);
[~, k] = max(A);
[V.shell, V.cavity] = deal(V.zones(k).shell, V.zones(k).cavity);
main = V.zones(A > A(k) * (1 - 1e-9));
V.span = [min([main.z0]), max([main.z1])];

V.walls = struct('name', {}, 'z0', {}, 'z1', {}, 'host', {}, 'outer', {}, 'open', {});
NEAR = 2;                                                  % no room is left behind a wall so close to the end, mm (app assumption)
for q = P.layout.walls
    tw = gbd.cad.plan.wallAt(P.layout.cast, q.z);
    zw = q.z + tw / 2 * [-1, 1];
    if abs(q.z - V.z0) < 1e-6
        zw = V.z0 + [0, tw];
    elseif abs(q.z - V.L) < 1e-6
        zw = V.L - [tw, 0];
    end
    % a sized plate under a nose is thicker than the shell and stands round its middle plane
    outer = zw(1) < V.span(1) + V.w + NEAR && zw(2) > V.span(1) || zw(2) > V.span(2) - V.w - NEAR && zw(1) < V.span(2) ...
        || zw(2) < V.span(1) + 1e-6 && zw(1) < V.z0 + 1e-6 || zw(2) > V.L - 1e-6;
    k = hostAt(V, mean(zw));
    if V.parts(k).plate
        zw = [V.parts(k).z0, V.parts(k).z1];               % bolted between the halves
    end
    V.walls(end + 1) = struct('name', q.name, 'z0', zw(1), 'z1', zw(2), 'host', V.parts(k).id, 'outer', outer, ...
        'open', holeIn(halves(k), mean(zw)));
end

V.bores = struct('xy', {}, 'D', {}, 'z0', {}, 'z1', {}, 'wall', {}, 'host', {});
V.seats = struct('xy', {}, 'd', {}, 'D', {}, 'z0', {}, 'z1', {}, 'wall', {}, 'host', {}, 'part', {}, 'instance', {}, ...
    'mid', {}, 'B', {}, 'bore', {}, 'liner', {});
V.rings = zeros(0, 5);
V.ringSeats = zeros(0, 5);
for p = halves
    for s = p.surfaces
        if strcmp(s.type, 'ring_seat')
            V.rings(end + 1, :) = [s.center, sleeveOf(p, s, wall)];
            V.ringSeats(end + 1, :) = [s.center, s.z0, s.z1, s.d / 2];
        elseif strcmp(s.type, 'bearing_seat_housing')
            % the wall it stands in or, beside another seat, the nearest one
            gap = max(max([V.walls.z0] - s.z1, s.z0 - [V.walls.z1]), 0);
            [~, k] = min(gap);
            V.bores(end + 1) = struct('xy', s.center, 'D', s.d, 'z0', s.z0, 'z1', s.z1, 'wall', k, 'host', p.id);
            V.seats = [V.seats, bearingsAt(P, V.bores(end), numel(V.bores))];
        end
    end
end
V.keep = struct('part', {}, 'z0', {}, 'z1', {}, 'poly', {});
if isfield(P.layout, 'keep')
    V.keep = P.layout.keep;
end
V.holds = zeros(0, 5);
for h = [P.layout.liners.hold]
    heads = h.ring.z + [min(h.side, 0), max(h.side, 0)] * h.screw.head;
    V.holds = [V.holds; h.xy, h.step.z, h.step.D_o / 2; h.xy, h.pad.z, h.pad.D / 2; h.xy, heads, h.ring.D_o / 2]; %#ok<AGROW>
end
V.retainers = zeros(0, 5);
for p = P.parts(strcmp({P.parts.kind}, 'retainer'))
    steps = stepsOf(p);
    for i = p.instances
        V.retainers(end + 1, :) = [i.t(1:2), i.t(3) + [min(steps(:, 1)), max(steps(:, 2))], max(steps(:, 3))];
    end
end
if isfield(P.layout, 'collar')
    V.holds = [V.holds; P.layout.collar];                  % the housing carried on to the accessory gearbox
end
V.liners = struct('part', {}, 'instance', {}, 'xy', {}, 'R', {}, 'z0', {}, 'z1', {}, 'flange', {}, 'oil', {}, ...
    'ri', {}, 'closed', {}, 'groove', {}, 'bore', {}, 'wall', {}, 'host', {}, 'seats', {});
for p = P.parts(strcmp({P.parts.kind}, 'liner'))
    if ~any(strcmp({p.params.name}, 'z_oil'))
        continue
    end
    of = @(name) valueOf(p, name);
    for i = 1:numel(p.instances)
        t = p.instances(i).t;
        b = find(arrayfun(@(q) norm(q.xy - t(1:2)) < 1e-6 && t(3) + of('L') / 2 > q.z0 && t(3) + of('L') / 2 < q.z1, V.bores), 1);
        in = find(arrayfun(@(q) isequal(q.bore, b), V.seats));
        n = numel(V.liners) + 1;
        V.liners(n) = struct('part', p.id, 'instance', i, 'xy', t(1:2), 'R', of('D_out') / 2, 'z0', t(3), ...
            'z1', t(3) + of('L'), 'flange', t(3) + [of('flange_z0'), of('flange_z1')], 'oil', t(3) + of('z_oil'), ...
            'ri', of('d_i') / 2, 'closed', of('d_i') == 0, 'groove', [of('groove_w'), of('groove_t')], ...
            'bore', b, 'wall', V.bores(b).wall, 'host', V.bores(b).host, 'seats', in);
        [V.seats(in).liner] = deal(n);
    end
end
end

function rows = stepsOf(p)
% [z0 z1 R] of a part about its own axis, the largest radius between two heights.
q = zeros(0, 4);                           % z from, z to, r at both
flat = zeros(0, 3);
for f = p.features
    if strcmp(f.type, 'Shaft')
        for e = f.args.profile
            [z, k] = sort(e.p(:, 2));
            q(end + 1, :) = [z.', e.p(k, 1).']; %#ok<AGROW>
        end
    elseif strcmp(f.type, 'Pad')
        r = 0;
        if ~isempty(f.args.outline)
            xy = vertcat(f.args.outline.p);
            r = max(hypot(xy(:, 1), xy(:, 2)));
        end
        flat(end + 1, :) = [f.args.z0, f.args.z1, r]; %#ok<AGROW>
    end
end
z = uniquetol([q(:, 1); q(:, 2); flat(:, 1); flat(:, 2)], 1e-7, 'DataScale', 1);
rows = zeros(0, 3);
for k = 1:numel(z) - 1
    m = (z(k) + z(k + 1)) / 2;
    on = q(:, 1) < m & q(:, 2) > m;
    r = [0; max(q(on, 3:4), [], 2); flat(flat(:, 1) < m & flat(:, 2) > m, 3)];
    rows(end + 1, :) = [z(k), z(k + 1), max(r)]; %#ok<AGROW>
end
rows = rows(rows(:, 3) > 0, :);
end

function r = holeIn(p, z)
% The radius of the widest bore round the axis [0 0] of a housing part at the height z.
r = 0;
for f = p.features(startsWith({p.features.name}, 'Bore_'))
    c = f.args.circles;
    if f.args.z0 < z && f.args.z1 > z && norm(c(1:2)) < 1e-6
        r = max(r, c(3) / 2);
    end
end
end

function q = sleeveOf(p, s, wall)
% [z0 z1 R] of the sleeve of the housing round a ring gear.
q = [s.z0, s.z1, s.d / 2 + wall];
for f = p.features(startsWith({p.features.name}, 'Boss_'))
    c = f.args.circles;
    if norm(c(1:2) - s.center) < 1e-6 && c(3) > s.d && f.args.z0 < s.z1 && f.args.z1 > s.z0
        q = [min(f.args.z0, s.z0), max(f.args.z1, s.z1), c(3) / 2];
    end
end
end

function [Z, S] = toolsOf(P, halves, flangeZ)
% V.tools and V.washers. The heads stand on the rear face, as in the drawing, the nuts with two turns of
% thread beyond them on the front face.
SOCKET = 1.6;                                              % its outside over the hexagon, as at a clamp (app assumption; HAZET 880 AZ-3/8: 13.8 mm for 9.5 mm)
[Z, S] = deal([], zeros(0, 5));
if isempty(flangeZ) || ~isfield(P.layout, 'hardware')
    return
end
b = P.layout.hardware(strcmp({P.layout.hardware.id}, 'joint_bolt'));
c = halves(1).features(strcmp({halves(1).features.name}, 'FlangeHoles'));
if isempty(b) || isempty(c)
    return
end
root = fileparts(fileparts(fileparts(fileparts(fileparts(mfilename('fullpath'))))));
T = gbd.lib.readLibrary(fullfile(root, 'data', 'cad', 'fasteners.csv'), ...
    {'d', 'P', 's', 'k', 'm', 'washer_d1', 'washer_d2', 'washer_h'});
B = T(T.size == string(b(1).thread), :);
near = B.washer_h + [B.k, B.m + 2 * B.P];
z = [min(flangeZ(:, 1)), max(flangeZ(:, 2))];
xy = c(1).args.circles(:, 1:2);
n = size(xy, 1);
Z = struct('xy', xy, 'z', z, 'seat', B.washer_d2 / 2, 'near', near, 'R', max(B.washer_d2, SOCKET * B.s) / 2, ...
    'far', near + gbd.cad.oil.size('clamp_tool'));
S = [xy, repmat([z(1) - near(1), z(1), Z.seat], n, 1); xy, repmat([z(2), z(2) + near(2), Z.seat], n, 1)];
end

function v = valueOf(p, name)
v = p.params(strcmp({p.params.name}, name)).value;
end

function S = bearingsAt(P, b, n)
% The bearings that lie in the bore b of the housing, its number n, with at least half of
% their width.
S = struct('xy', {}, 'd', {}, 'D', {}, 'z0', {}, 'z1', {}, 'wall', {}, 'host', {}, 'part', {}, 'instance', {}, ...
    'mid', {}, 'B', {}, 'bore', {}, 'liner', {});
for p = P.parts(strcmp({P.parts.kind}, 'bearing') & startsWith({P.parts.id}, 'brg_'))
    for k = 1:numel(p.instances)
        t = p.instances(k).t;
        both = [max(b.z0, t(3)), min(b.z1, t(3) + p.bearing.B)];
        if norm(t(1:2) - b.xy) < 1e-6 && diff(both) >= p.bearing.B / 2
            S(end + 1) = struct('xy', b.xy, 'd', p.bearing.d, 'D', p.bearing.D, 'z0', t(3), 'z1', t(3) + p.bearing.B, ...
                'wall', b.wall, 'host', b.host, 'part', p.id, 'instance', k, 'mid', mean(both), 'B', diff(both), ...
                'bore', n, 'liner', 0); %#ok<AGROW>
        end
    end
end
[~, order] = sort([S.z0]);
S = S(order);
end
