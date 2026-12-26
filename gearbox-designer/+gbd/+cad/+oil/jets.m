function [T, F] = jets(P, lube, V, turn, through)
%JETS Where the oil jets of a gearbox stand and what they are aimed at.
%   [T, F] = gbd.cad.oil.jets(P, lube, V, turn)
%   [T, F] = gbd.cad.oil.jets(P, lube, V, turn, false)   without oil through the hollow shaft
%
%   P: the part plan (gbd.cad.partPlan), lube: the oil each part asks for
%   (gbd.cad.oil.supply), V: the room of the turning parts (private/bodies), turn: 1 when the
%   propeller turns anticlockwise seen from the front, -1 for the other way. Lengths in mm in
%   the frame of the assembly, bores and flows from the calculator.
%   T is a struct array of the places that need a line of their own:
%     type     'mesh' one jet beside a mesh of gears that stand still; 'liner' the bearings
%              on both sides of the shoulder of a liner; 'bore' the hollow input shaft;
%              'rings' bearings side by side in one wall that are fed through their outer
%              rings; 'carrier' a planet carrier with its pins and posts
%     id       its name, serves the keys (gbd.arch.parts) of what it feeds
%     jets     struct array: at the tip [x y z], aim its direction, d_mm the bore, D_mm and
%              L_mm the outer diameter and the length of the jet, need_Lmin and nom_Lmin its flows, serves the key of its
%              part, side 'in' or 'out' of mesh or '', nozzle true for a part of its own and
%              false for a bore in the pin or the liner. For 'rings' and 'liner' at is [r z]
%              from the axis of the bearings, as the side it comes from is still open; for
%              'liner' aim is [r z] too, turn the angle [deg] from the drilling in the housing
%              and feed the radius at which the jet starts in the oil drilling of the shoulder
%     data     type 'rings': seats, the rows of V.seats. Type 'liner': liner, the row of
%              V.liners. Type 'bore': part and xy of the shaft, ri and ro the radii of its bore
%              and of its seat, z the split of the inner ring, z1 the end the oil comes in, on
%              1 for a jet of its own and 0 where the closed liner before that end has it.
%              Type 'carrier': the sizes of the carrier the drillings need (see below)
%   F holds the findings.
%
%   Meshes of standing gears: the jets lie on the common tangent at the pitch point, in the
%   middle of the face width, one before and one behind the mesh, aimed at the pitch point.
%   At the distance t from it a point is hypot(r, t) from the axis of a gear of the pitch
%   radius r. The jet of the radius rn stands so far out that this is ra + running_clearance
%   + rn for the larger of the two results.
%   Sun meshes: the jets stand in the posts of the carrier and turn with it, on the same
%   tangent. The jet ends in the face of the post, which has the clearance to the gears; where
%   the post stands farther back it reaches out of it as far as the clearance allows. In a
%   narrow post both sides share one drilling in its middle: the jets are then shorter and
%   stand a little apart along the axis.
%   Planet bearings: a hole through the wall of the pin on the side away from the axis, wide
%   from outside, with the bore of the jet at its bottom, so that both are drilled from
%   outside; at is where the oil leaves the pin. The
%   gear forces press the planet on the pin along the circle and its own weight presses it
%   on the inner side, so the outer side carries no load.
%   Coupling to the propeller shaft: two holes through the hub of the carrier, each with the
%   bore of a jet at its end. The first opens at the teeth in the hub. The second shoots
%   through a hole of the coupling, which turns with the carrier, into the bore of the coupling.
%   From there the oil is thrown out between the coupling and the end of the propeller shaft,
%   into the teeth of the other joint. at and aim are open until the routes are laid.
%   Main bearings: jets in the shoulder of the steel liner (gbd.cad.plan.linerSeat), from the
%   side into the gap between the inner ring and the cage. Lubrication jets of fast bearings
%   aim there, as the oil has to reach the inner raceway against the centrifugal force (Timken,
%   Aerospace Design Guide, p. 51). The jet leaves the shoulder running_clearance before the
%   bearing and is drilled at a slant, as the shaft shoulder stands in the straight way. It
%   aims jet_over_land above the land of the inner ring.
%   The four-point contact ball bearing of the input shaft turns fastest. Its oil comes through
%   the hollow shaft: a jet along the axis into the bore, and holes under the split of the
%   inner ring, through which the oil flies outwards on the balls (same guide, p. 54: inner
%   ring in two halves).
%   A bearing in the bare housing, or in a liner without room for a shoulder, gets its oil
%   through a groove and holes in the outer ring. Such a ring has to be ordered.
%   The side on which the teeth come together follows from turn; the parts of the plan turn
%   in the sense their gears give them.

T = struct('type', {}, 'id', {}, 'serves', {}, 'jets', {}, 'data', {});
F = struct('code', {}, 'msg_tr', {}, 'msg_en', {});
sense = senses(P, turn);
stages = P.parts(strcmp({P.parts.kind}, 'carrier'));
for item = lube.items
    if strcmp(item.kind, 'mesh') && ~endsWith(item.part, '_sp')
        T = [T, meshes(P, item, sense)]; %#ok<AGROW>
    end
end
[B, hollow] = deal(T([]), {});
if nargin < 5 || through
    [B, hollow] = bore(P, V, lube);
end
T = [T, B, liners(V, lube, hollow), rings(V, lube)];
for c = stages
    [t, f] = carrier(P, c, lube, turn);
    T = [T, t]; %#ok<AGROW>
    F = [F, f]; %#ok<AGROW>
end
end

% ---------------------------------------------------------------- gears that stand still

function T = meshes(P, item, sense)
% The jets of a stage of gears on standing axes: a target for each of them.
T = struct('type', {}, 'id', {}, 'serves', {}, 'jets', {}, 'data', {});
k = str2double(item.part(end));
isOne = arrayfun(@(p) ~isempty(p.gear) && ~p.gear.internal && p.group == k, P.parts);
pair = P.parts(isOne);
g = pair(1);
h = pair(strcmp({pair.id}, g.gear.mate));
c = gbd.cad.rule('running_clearance');
rn = nozzleOuter(max(item.d_side)) / 2;
Ln = gbd.cad.oil.size('nozzle_L');
teeth = g.surfaces(strcmp({g.surfaces.type}, 'gear_teeth'));
z0 = g.instances(1).t(3) + teeth.z0;
b = g.gear.b;
n = 0;
for p = g.instances
    for q = h.instances
        [c1, c2] = deal(p.t(1:2), q.t(1:2));
        if abs(norm(c2 - c1) - (g.gear.d + h.gear.d) / 2) > 1e-3 * g.gear.d
            continue
        end
        n = n + 1;
        u = (c2 - c1) / norm(c2 - c1);
        pitch = c1 + g.gear.d / 2 * u;
        v = sense.(g.id) * [-u(2), u(1)];                  % the way the teeth go there
        t = max(sqrt(([g.gear.da, h.gear.da] / 2 + c + rn).^2 - ([g.gear.d, h.gear.d] / 2).^2));
        names = {'in', 'out'};
        for s = 1:numel(item.d_side)
            for m = 1:item.n_side(s)
                z = z0 + b * (m - 0.5) / item.n_side(s);
                away = v * (2 * s - 3);
                jet = jetOf([pitch + t * away, z], [-away, 0], item, s, Ln);
                jet.side = names{s};
                T(end + 1) = struct('type', 'mesh', 'id', sprintf('%s_%d_%s%d', item.part, n, names{s}, m), ...
                    'serves', {{item.part}}, 'jets', jet, 'data', struct('pitch', [pitch, z], ...
                    'gears', {{g.id, h.id}}, 'mesh', n)); %#ok<AGROW>
            end
        end
    end
end
end

function sense = senses(P, turn)
% The sense in which every part turns: 1 anticlockwise seen from the front.
sense = struct('prop_shaft', turn, 'mid_shaft', turn, 'inter', turn, 'inter2', turn, 'quill', turn);
gears = P.parts(arrayfun(@(p) ~isempty(p.gear) && ~p.gear.internal, P.parts));
on = P.layout.seats;
for pass = 1:4
    for g = gears
        host = on(strcmp({on.part}, g.id)).on;
        if isfield(sense, host)
            sense.(g.id) = sense.(host);
        elseif isfield(sense, g.gear.mate)
            sense.(g.id) = -sense.(g.gear.mate);
        end
    end
end
end

% ---------------------------------------------------------------- bearings in the housing

function T = liners(V, lube, hollow)
% The jets in the shoulders of the bearing liners, a target for each liner.
T = struct('type', {}, 'id', {}, 'serves', {}, 'jets', {}, 'data', {});
c = gbd.cad.rule('running_clearance');
[drill, land] = deal(gbd.cad.rule('liner_drill'), gbd.cad.rule('liner_land'));
for n = 1:numel(V.liners)
    s = V.liners(n);
    jets = [];
    serves = {};
    for k = s.seats
        q = V.seats(k);
        key = keyOf(V, q);
        item = lube.items(strcmp({lube.items.part}, key));
        if isempty(item) || item(1).n_side == 0 || any(strcmp(hollow, key))
            continue
        end
        side = 2 * (q.mid > s.oil) - 1;                    % 1: the bearing stands ahead of the shoulder
        face = q.z1;
        if side > 0
            face = q.z0;
        end
        [d, m] = deal(item(1).d_side(1), item(1).n_side(1));
        ratio = 'inner_land_roller';
        if contains(q.part, '_qj')
            ratio = 'inner_land_ball';
        end
        target = q.d / 2 + gbd.cad.rule(ratio) * (q.D - q.d) / 2 + gbd.cad.rule('jet_over_land');
        % the jet leaves the shoulder c before the bearing and meets the gap c/2 behind its face
        tip = max(s.ri + 1 + d / 2, target);
        deep = c + abs(face - s.oil) - c;                  % from the face of the bearing to the drilling
        slope = (tip - target) / (1.5 * c);
        foot = tip + slope * (deep - c);
        if foot < s.ri + drill / 2 + land / 2 + d / 2      % keep metal between the drilling and the bore
            foot = s.ri + drill / 2 + land / 2 + d / 2;
            slope = (foot - target) / (deep + c / 2);
            tip = target + slope * 1.5 * c;
        end
        for i = 1:m
            jet = jetOf([tip, face - side * c], [-slope, side] / hypot(slope, 1), item(1), 1, 0);
            jet.nozzle = false;
            jet.feed = foot;
            jet.turn = 360 * (i - 1) / m;
            jets = [jets, jet]; %#ok<AGROW>
        end
        serves{end + 1} = key; %#ok<AGROW>
    end
    if s.closed && ~isempty(hollow)                        % the closed end feeds the bore of the shaft too
        q = V.seats(s.seats(1));
        key = [regexprep(keyOf(V, q), '_.*$', ''), '_QJ'];
        item = lube.items(strcmp({lube.items.part}, key));
        if any(strcmp(hollow, key)) && ~isempty(item) && item(1).n_side > 0
            side = 2 * (q.mid > s.oil) - 1;
            face = s.flange(1 + (side > 0));
            for i = 1:item(1).n_side
                x = (i - (item(1).n_side + 1) / 2) * (item(1).d_side(1) + 1);
                jet = jetOf([x, face - side * c], [0, side], item(1), 1, 0);
                jet.nozzle = false;
                jet.feed = x;
                jet.turn = 0;
                jets = [jets, jet]; %#ok<AGROW>
            end
            serves{end + 1} = key; %#ok<AGROW>
        end
    end
    if ~isempty(jets)
        shaft = regexprep(serves{1}, '_.*$', '');
        id = sprintf('brg_%s_%s', shaft, V.walls(s.wall).name);
        T(end + 1) = struct('type', 'liner', 'id', unique_(id, {T.id}), 'serves', {serves}, 'jets', jets, ...
            'data', struct('liner', n)); %#ok<AGROW>
    end
end
end

function [T, hollow] = bore(P, V, lube)
% The jet into the hollow input shaft, for its four-point contact ball bearing: the oil leaves
% the bore through holes under the split of the inner ring. hollow: the key of that bearing,
% {} where the shaft has no bore for it.
T = struct('type', {}, 'id', {}, 'serves', {}, 'jets', {}, 'data', {});
hollow = {};
size_ = @(id) gbd.cad.oil.size(id);
k = find(strcmp({V.seats.part}, 'brg_pinion_qj'), 1);
g = P.parts(strcmp({P.parts.id}, 'pinion'));
item = lube.items(strcmp({lube.items.part}, 'inp_QJ'));
if isempty(k) || isempty(g) || isempty(item) || item(1).n_side == 0 || V.seats(k).liner == 0 ...
        || ~any(strcmp({g.params.name}, 'd_i')) || valueOf(g, 'd_i') < size_('bore_min')
    return
end
hollow = {'inp_QJ'};
q = V.seats(k);
ends = vertcat(g.profile.p);
z1 = g.instances(1).t(3) + max(ends(:, 2));
D = struct('part', 'pinion', 'xy', q.xy, 'ri', valueOf(g, 'd_i') / 2, 'ro', q.d / 2, 'z', q.mid, 'z1', z1, 'on', 1);
shut = V.liners([V.liners.closed]);
if any(arrayfun(@(s) norm(s.xy - q.xy) < 1e-6 && s.z1 > z1, shut))
    D.on = 0;                                              % the closed liner before its end has the jet
end
jets = [];
if D.on
    jets = jetOf([q.xy, z1 + gbd.cad.rule('running_clearance')], [0 0 -1], item(1), 1, size_('nozzle_L'));
end
T = struct('type', 'bore', 'id', 'bore_inp', 'serves', {{'inp_QJ'}}, 'jets', jets, 'data', D);
end

function T = rings(V, lube)
% The bearings that get their oil through the outer ring: those in the bare housing and those
% whose liner has no shoulder. A target for each row of them side by side on one axis.
T = struct('type', {}, 'id', {}, 'serves', {}, 'jets', {}, 'data', {});
left = find([V.seats.liner] == 0);
Ln = gbd.cad.oil.size('nozzle_L');
while ~isempty(left)
    s = V.seats(left(1));
    on = arrayfun(@(q) norm(q.xy - s.xy) < 1e-6 && q.wall == s.wall, V.seats(left));
    row = left(on);
    left = left(~on);
    [~, order] = sort([V.seats(row).z0]);
    row = row(order);
    jets = [];
    serves = {};
    for k = row
        q = V.seats(k);
        key = keyOf(V, q);
        item = lube.items(strcmp({lube.items.part}, key));
        if isempty(item) || item(1).n_side == 0
            continue
        end
        m = item(1).n_side;
        for i = 1:m
            z = q.mid + (i - (m + 1) / 2) * q.B / (m + 1);
            jet = jetOf([V.bores(q.bore).D / 2, z], [NaN NaN NaN], item(1), 1, Ln);
            jets = [jets, jet]; %#ok<AGROW>
        end
        serves{end + 1} = key; %#ok<AGROW>
    end
    if ~isempty(jets)
        shaft = regexprep(serves{1}, '_.*$', '');
        id = sprintf('ring_%s_%s', shaft, V.walls(s.wall).name);
        T(end + 1) = struct('type', 'rings', 'id', unique_(id, {T.id}), 'serves', {serves}, 'jets', jets, ...
            'data', struct('seats', row)); %#ok<AGROW>
    end
end
end

function id = unique_(id, taken)
n = nnz(startsWith(taken, id));
if n > 0
    id = sprintf('%s_%d', id, n + 1);
end
end

function key = keyOf(V, s)
% The key (gbd.arch.parts) of the bearing in a seat.
key = '';
t = regexp(s.part, '^brg_(\w+?)_(roller|qj)(_in|_out)?$', 'tokens', 'once');
if isempty(t)
    return
end
shaft = regexprep(t{1}, '^pinion$', 'inp');
kind = regexprep(t{2}, '^qj$', 'QJ');
key = [shaft '_' kind];
if strcmp(shaft, 'prop') && strcmp(kind, 'roller')
    side = t{3};
    if isempty(side)
        alike = V.seats(strcmp({V.seats.part}, s.part));
        side = '_out';
        if s.mid <= min([alike.mid]) + 1e-6
            side = '_in';
        end
    end
    key = [key side];
end
end

% ---------------------------------------------------------------- planet carriers

function [T, F] = carrier(P, c, lube, turn)
% The jets a planet carrier takes along, and the sizes its drillings need.
F = struct('code', {}, 'msg_tr', {}, 'msg_en', {});
tag = regexprep(c.id, '^carrier', '');
get = @(id) P.parts(strcmp({P.parts.id}, [id tag]));
[sun, planet, pin] = deal(get('sun'), get('planet'), get('planet_pin'));
stage = sprintf('stage%d', c.group);
of = @(name) valueOf(c, name);
at = vertcat(planet.instances.t);
theta = atan2(at(:, 2), at(:, 1));
N = numel(theta);
D = struct('id', c.id, 'tag', tag, 'z', c.instances(1).t(3), 'tc', of('plate_t'), 'N', N, ...
    'R', of('plate_d') / 2, 'a', norm(at(1, 1:2)), 'theta', theta, 'r_bore', of('d_sun_bore') / 2, ...
    'r_shaft', of('d_hub') / 2, 'r_hub', NaN, 'hub_L', 0, 'zP', at(1, 3), 'b', planet.gear.b, ...
    'gap', of('plate_gap'), 'r_pin', valueOf(pin, 'd') / 2, 'r_pinbore', valueOf(pin, 'bore') / 2, 'pin', pin.id, ...
    'zpin', pin.instances(1).t(3), 'Lpin', valueOf(pin, 'L'), 'post', [NaN NaN], 'post_d', gbd.cad.oil.size('post_drill'), ...
    'flex', [], 'feeds', []);
if any(strcmp({pin.params.name}, 'd_core'))                % a flexible pin has a sleeve round its core
    D.flex = struct('r_hole', of('pin_pass_d') / 2, 'r_boss', of('boss_d') / 2, 'z_boss', D.z + D.tc + D.gap + of('pin_seat_L'), 'r_seat', valueOf(pin, 'd_seat') / 2, 'r_core', valueOf(pin, 'd_core') / 2, ...
        'r_sleeve', valueOf(pin, 'd_sleeve') / 2, 'z', D.zpin + [valueOf(pin, 'head_t'), valueOf(pin, 'head_t') + valueOf(pin, 'L_core')]);
end
if any(strcmp({c.params.name}, 'hub_length'))
    [D.r_hub, D.hub_L] = deal(of('hub_d_out') / 2, of('hub_length'));
end
jets = [];
feeds = struct('F', {}, 'z', {}, 'jets', {});             % a drilling along the axis: [x y], how far

% ---- the planet bearings, out of the pins
item = lube.items(strcmp({lube.items.part}, stage));
for k = 1:N
    first = numel(jets) + 1;
    for i = 1:item.n_side
        z = D.zP + D.b * (i - 0.5) / item.n_side;
        e = [cos(theta(k)), sin(theta(k))];
        jet = jetOf([(D.a + D.r_pin) * e, z], [e 0], item, 1, 0);
        jet.nozzle = false;
        jet.feed = k;
        jets = [jets, jet]; %#ok<AGROW>
    end
    feeds(k) = struct('F', D.a * [cos(theta(k)), sin(theta(k))], 'z', D.zP + D.b / 2, 'jets', first:numel(jets));
end

% ---- the sun meshes, out of the posts
item = lube.items(strcmp({lube.items.part}, [stage '_sp']));
if ~any(strcmp({c.params.name}, 'post_w'))
    F = gbd.cad.oil.finding('no_post', {c.name_tr, c.name_en});
else
    D.post = [of('post_w'), of('post_t')];
    % the drilling in the post, as wide as leaves the jet its length
    for d = gbd.cad.oil.size('post_drill'):-gbd.cad.oil.size('drill_step'):gbd.cad.oil.size('post_drill_min')
        [X, ok, room] = postJet(sun.gear, planet.gear, D, nozzleOuter(max(item.d_side)) / 2, d / 2);
        D.post_d = d;
        if ok
            break
        end
    end
    if ~ok
        F = gbd.cad.oil.finding('post_room', {c.name_tr, c.name_en}, room, gbd.cad.oil.size('nozzle_L_min'));
    else
        for k = 1:N
            for s = [-1 1]                                 % the post before and behind planet k
                phi = theta(k) + s * pi / N;
                ep = [cos(phi), sin(phi)];
                et = -s * [-sin(phi), cos(phi)];
                side = 1 + (s * turn > 0);                 % teeth come together before the planet
                if side > numel(item.d_side)
                    side = 1;
                    if s * turn > 0
                        continue                           % one jet for the mesh
                    end
                end
                m = item.n_side(side);
                first = numel(jets) + 1;
                for i = 1:m
                    z = D.zP + D.b * (i - 0.5) / m + X.apart * s;
                    jet = jetOf([X.tip(1) * ep + X.tip(2) * et, z], [X.aim(1) * ep + X.aim(2) * et, 0], item, side, X.L);
                    names = {'in', 'out'};
                    jet.side = names{side};
                    jets = [jets, jet]; %#ok<AGROW>
                end
                if m == 0
                    continue
                end
                Fxy = X.feed(1) * ep + X.feed(2) * et;
                known = find(arrayfun(@(q) norm(q.F - Fxy) < 1e-6, feeds), 1);
                if isempty(known)
                    feeds(end + 1) = struct('F', Fxy, 'z', NaN, 'jets', []); %#ok<AGROW>
                    known = numel(feeds);
                end
                feeds(known).jets = [feeds(known).jets, first:numel(jets)];
                for j = first:numel(jets)
                    jets(j).feed = known;
                end
            end
        end
    end
end
D.feeds = feeds;
serves = {stage, [stage '_sp']};

% ---- the splines of the coupling the carrier drives, one jet for each of its two joints
D.joint = [];
item = lube.items(strcmp({lube.items.part}, 'coupling'));
if ~isempty(item) && strcmp(P.layout.seats(strcmp({P.layout.seats.part}, c.id)).on, 'coupling')
    K = P.layout.coupling;
    first = numel(jets) + 1;
    for i = 1:2
        jet = jetOf([NaN NaN NaN], [NaN NaN NaN], item, 1, 0);
        jet.nozzle = false;
        jets = [jets, jet]; %#ok<AGROW>
    end
    D.joint = struct('part', K.part, 'z0', K.z0, 'z1', K.z0 + K.L, 'r', K.d / 2, 'ri', K.d_i / 2, 'jets', first:first + 1);
    serves{end + 1} = 'coupling';
end
T = struct('type', 'carrier', 'id', ['carrier' tag], 'serves', {serves}, 'jets', jets, 'data', D);
end

function [X, ok, room] = postJet(sun, planet, D, rn, rd)
% The jet from a post to the mesh of the planet beside it, in the frame of the post: u
% along its middle from the axis, v across it towards the planet. X has tip, aim, the length
% L, feed (the drilling along the axis that leads to it) and apart (how far the jet stands
% from the middle plane, for the two jets of a narrow post). room is the length left for a
% jet in a narrow post, rn the radius of the jet, rd that of the drilling in the post.
size_ = @(id) gbd.cad.oil.size(id);
c = gbd.cad.rule('running_clearance');
land = size_('steel_land');
delta = pi / D.N;
[rs, rp] = deal(sun.d / 2, planet.d / 2);
pitch = rs * [cos(delta), sin(delta)];
t = [sin(delta), -cos(delta)];                             % along the tangent, into the post
half = D.post(1) / 2;
inner = D.a - D.post(2) / 2;
at = @(x) pitch + x * t;
face = [(inner - pitch(1)) / t(1), (pitch(2) - half) / -t(2)];
enter = max(face);                                         % where the tangent meets the post
slope = [cot(delta), tan(delta)];
flush = max(face + rn * slope);                            % its whole end inside the post
free = max(sqrt(([sun.da, planet.da] / 2 + c + rn).^2 - [rs, rp].^2));
tip = flush;
L = size_('nozzle_L');
if free < enter
    tip = max(free, 0);
    L = max(L, enter + size_('nozzle_grip') - tip);        % it reaches out of the post
end
X = struct('tip', at(tip), 'aim', -t, 'L', L, 'feed', [NaN NaN], 'apart', 0);
F = at(max(tip + L, enter + land) + rd);
if F(2) >= rd + land / 2
    X.feed = F;
    [ok, room] = deal(true, L);
    return
end
% one drilling in the middle of the post for both sides
middle = rs * tan(delta);
room = middle - rd - tip;
X.L = min(L, room);
X.feed = [rs / cos(delta), 0];
X.apart = rn + 1;
ok = room >= size_('nozzle_L_min') && half - rd >= land;
end

% ---------------------------------------------------------------- shared

function j = jetOf(at, aim, item, side, L)
j = struct('at', at, 'aim', aim, 'd_mm', item.d_side(side), 'D_mm', nozzleOuter(item.d_side(side)), 'L_mm', L, ...
    'need_Lmin', item.need_Lmin * share(item, side) / item.n_side(side), 'nom_Lmin', item.nom_Lmin(side), ...
    'serves', item.part, 'side', '', 'nozzle', true, 'feed', NaN, 'turn', 0, 'drill_mm', NaN, 'drill_L_mm', NaN, 'r_mm', NaN);
end

function s = share(item, side)
% The share of the flow of a feed that goes to one side.
s = 1;
if numel(item.d_side) == 2
    s = item.into;
    if side == 2
        s = 1 - item.into;
    end
end
end

function v = valueOf(p, name)
v = p.params(strcmp({p.params.name}, name)).value;
end
