function B = bodies(res, P)
%BODIES The parts of a design as the thermal network sees them: masses, areas, resistances.
%   B = gbd.therm.bodies(res, P) for a gbd.run result with a design and its part plan P
%   (gbd.cad.partPlan). Masses, volumes, areas and places come from the plan. Alike parts at
%   alike places (the planets, the two idlers) are taken as one, with their areas and masses
%   added up. Heat capacities in J/K, areas in mm², resistances in K/W. Fields:
%     gear      id, stage, role ('gear', 'sun', 'planet', 'ring'), teeth and body (names of
%               nodes), C_teeth, C_body, A_flank, A_side, A_bore, R_teeth, R_bore
%               (gbd.therm.gearBody) and seat, the node its body sits on, '' for a gear cut
%               on its shaft, whose body is a node of the shaft
%     shaft     id, node (name, z, C, A_in and A_out, the bare surface inside and outside the
%               housing) and R, between neighbouring nodes
%     bearing   id, part (its name in the plan), loss and share (the item of gbd.calc.efficiency.designLosses and the share
%               of it in this place), C (inner ring, rollers, outer ring), A (the same three,
%               the surfaces the oil wets), R (inner and outer ring), A_seat (shaft and
%               housing side; the outer ring of a four-point bearing stands free and gives its heat
%               through its face, gbd.cad.plan.ringGap), seat (the node of the shaft), D, B, count, d,
%               z, and touch, what gbd.therm.rollerContact takes, the load at the maximum continuous power
%     planet    a planetary stage: tag, loss, plain, pin and carrier (names), rollers (the
%               name of the rollers or of the film), C (rollers, pin, carrier), A (pin,
%               rollers, bore of the planet), A_pin (seats of the pins in the carrier),
%               A_carrier, R_carrier (pins to hub), hub (area of its seat), seat and touch
%               as for a bearing, [] for a plain one
%     case      name, C, A_in, A_out and z of each part of the housing
%     join      from, to, R between them
%     boss      id, C, on (the part of the housing), R, A_in, A_out
%     mesh      loss, gears (their numbers in gear), stage, and touch, what
%               gbd.therm.meshContact takes, F and v at the maximum continuous power
%     flange    the area of the joint with the engine [mm²]
%     fit       from, to, A: a shaft that sits on another one, as the coupling between the
%               carrier and the propeller shaft: its node, that of the other shaft and the
%               area of the teeth between them
%   Names of nodes: '<gear>.teeth', '<gear>.body', '<shaft>@<what sits there>',
%   'brg_<place>.inner', '.roller', '.outer', '.oil', '<planet pin>', '<carrier>',
%   'case.<part>', 'boss_<place>'. Gears, shafts and bearings have the names of the plan; two
%   alike bearings of a shaft are '_rear' and '_front', of the propeller shaft '_in' and
%   '_out'.
%   Sizes the design does not have (assumptions of the app, plain proportions):
%     - a ring between two inner rings ('spacer') is at the temperature of the shaft beneath;
%     - a main bearing: rollers half as thick as the space between shaft and housing, each
%       ring a quarter, rollers over 60 % of the width and 80 % of the circle;
%     - the housing: its walls and shell of one thickness, scaled to the volume of the part;
%       a wall gives its heat to the shell from the radius that halves it. The joint flanges
%       count with their mass, not with their surface.

parts = P.parts;
A = gbd.arch.parts(res);
seats = P.layout.seats;
walls = P.layout.walls;
[~, order] = sort([walls.z]);
walls = walls(order);
span = [walls(1).z, walls(end).z];
id = {parts.id};
partOf = @(name) parts(strcmp(id, name));

B = struct();
[B.bearing, places] = bearingsOf(parts);
[B.shaft, B.gear] = deal([]);

% ---- the shafts, with what sits on them
isShaft = false(1, numel(parts));
for k = 1:numel(parts)
    isShaft(k) = any(ismember({parts(k).surfaces.type}, {'bearing_seat_shaft', 'seat', 'spline_seat'})) ...
        && any(strcmp(parts(k).kind, {'shaft', 'gear'}));
end
seatNode = struct();                        % part or bearing place -> the node it sits on
for p = parts(isShaft)
    [s, on] = shaftOf(p, parts, seats, places, span);
    B.shaft = [B.shaft, s];
    for f = reshape(fieldnames(on), 1, [])
        seatNode.(f{1}) = on.(f{1});
    end
end
for k = 1:numel(B.bearing)
    B.bearing(k).seat = seatNode.(B.bearing(k).id);
end
B.fit = struct('from', {}, 'to', {}, 'A', {});
for p = parts(isShaft)
    if isfield(seatNode, p.id) && ~strcmp(p.kind, 'gear')
        f = onto(p, partOf(seats(strcmp({seats.part}, p.id)).on));
        B.fit(end + 1) = struct('from', [p.id '@' f.id], 'to', seatNode.(p.id), 'A', numel(p.instances) * pi * f.d * (f.z1 - f.z0));
    end
end

% ---- the gears
rings = find(strcmp({parts.kind}, 'ring'));
tags = regexprep(id(rings), '^ring', '');
for p = parts(ismember({parts.kind}, {'gear', 'ring'}))
    role = 'gear';
    if ~any(strcmp({'pinion', 'gear', 'idler_gear', 'idler_pinion'}, p.id))
        role = regexprep(p.id, '\d$', '');
    end
    B.gear = [B.gear, gearOf(p, role, isShaft(strcmp(id, p.id)), seatNode)];
end
of = @(name) find(strcmp({B.gear.id}, name));

% ---- the meshes
B.mesh = struct('loss', {}, 'gears', {}, 'stage', {}, 'touch', {});
top = 1;                                    % the design power over the continuous one
if isfield(res.params, 'P_MC_kW') && isfinite(res.params.P_MC_kW)
    top = res.R.in.P / (1000 * res.params.P_MC_kW);
end
teeth = parts(strcmp({parts.kind}, 'gear'));
steel = gbd.mat.physics(teeth(1));
for m = A.meshes
    r = gbd.calc.efficiency.meshLoss(m.ref.g, m.T1 / top, m.n1, 1, 1, 1);
    touch = struct('count', 1, 'b', m.b, 'eps', m.ref.g.eps_alpha, 'rho', r.rho_red, 'F', r.F_bt, 'v', r.v_sum / 2, ...
        'k', steel.k, 'alpha', steel.k / (steel.rho * steel.cp));
    s = find(strcmp({A.planetary.entry}, m.entry));
    if isempty(s)
        g = parts(strcmp({parts.kind}, 'gear'));
        first = arrayfun(@(q) q.gear.z == m.z1 && partOf(q.gear.mate).gear.z == m.z2 ...
            && abs(q.gear.mn - m.mn) < 1e-9, g);
        q = g(find(first, 1));
        touch.count = max(q.qty, partOf(q.gear.mate).qty);
        B.mesh(end + 1) = struct('loss', m.key, 'gears', [of(q.id), of(q.gear.mate)], 'stage', '', 'touch', touch);
        continue
    end
    touch.count = A.planetary(s).N;
    pair = {'sun', 'planet'};
    if endsWith(m.key, '_pr')
        pair = {'planet', 'ring'};
    end
    B.mesh(end + 1) = struct('loss', m.key, 'gears', [of([pair{1} tags{s}]), of([pair{2} tags{s}])], ...
        'stage', A.planetary(s).key, 'touch', touch);
end

% ---- the planetary stages
B.planet = [];
for s = 1:numel(A.planetary)
    B.planet = [B.planet, stageOf(A.planetary(s), tags{s}, partOf, seatNode)];
end

% ---- the housing
liners = linersOf(parts, B.bearing);
[B.case, B.join, B.boss, B.flange] = housingOf(parts(strcmp({parts.kind}, 'housing')), walls, B.bearing, liners, P.layout.cast);
for k = 1:numel(B.bearing)                  % a liner: its wall and a second joint in series
    B.bearing(k).R(2) = B.bearing(k).R(2) + liners(k).R;
    B.bearing(k).A_seat(2) = 1 / (1 / B.bearing(k).A_seat(2) + 1 / liners(k).A);
end
load = gbd.calc.efficiency.bearingLoads(res);
for k = 1:numel(B.bearing)
    B.bearing(k).touch = loaded(B.bearing(k).touch, load(strcmp({load.part}, B.bearing(k).loss)));
end
for s = 1:numel(B.planet)
    if ~B.planet(s).plain
        B.planet(s).touch = loaded(B.planet(s).touch, load(strcmp({load.part}, B.planet(s).loss)));
    end
end
for s = 1:numel(rings)
    q = parts(rings(s));
    z = q.instances(1).t(3) + q.gear.b / 2;
    at = find(strncmp({B.case.name}, 'case.ring', 9));
    [~, k] = min(abs([B.case(at).z] - z));
    B.gear(of(q.id)).seat = B.case(at(k)).name;
end
end

% ---------------------------------------------------------------- bearings

function [b, places] = bearingsOf(parts)
% The main bearings, one element per place along a shaft, and the length each takes there.
b = [];
places = struct('id', {}, 'part', {}, 'z0', {}, 'z1', {});
lossOf = struct('pinion', 'inp', 'mid', 'mid', 'idler', 'idler', 'prop', 'prop');
for p = parts(startsWith({parts.id}, 'brg_'))
    m = gbd.mat.physics(p);
    t = vertcat(p.instances.t);
    z = unique(round(t(:, 3), 6));
    word = regexp(p.id, '^brg_([a-z]+)_(roller|qj)(_in|_out)?$', 'tokens', 'once');
    ends = {'_rear', '_front'};
    if strcmp(word{1}, 'prop')
        ends = {'_in', '_out'};
    end
    q = p.bearing;
    H = (q.D - q.d) / 2;                    % ring, roller, ring: a quarter, a half, a quarter
    dm = (q.D + q.d) / 2;
    Z = max(3, floor(0.8 * pi * dm / (H / 2)));
    if strcmp(word{2}, 'qj')
        A = Z * pi * (H / 2)^2;             % balls
        mid = Z * pi / 6 * (H / 2)^3;
    else
        A = Z * pi * (H / 2) * 0.6 * q.B;
        mid = Z * pi / 4 * (H / 2)^2 * 0.6 * q.B;
    end
    V = [pi / 4 * ((q.d + H / 2)^2 - q.d^2) * q.B, mid, pi / 4 * (q.D^2 - (q.D - H / 2)^2) * q.B];
    outside = [gbd.therm.wall('cylinder', m.k, q.D / 2 - H / 8, q.D / 2, q.B), pi * q.D * q.B];
    if gbd.cad.plan.ringGap(word{2}) > 0    % free all round: only its face touches the shoulder it is pushed to
        outside = [gbd.therm.wall('bar', m.k, q.B / 2, V(3) / q.B), pi * (q.D^2 / 4 - rimOf(q.d, q.D)^2)];
    end
    for k = 1:numel(z)
        n = nnz(abs(t(:, 3) - z(k)) < 1e-5);
        place = p.id;
        if numel(z) > 1
            place = [p.id ends{k}];
        end
        loss = [lossOf.(word{1}) '_QJ'];
        share = 1 / numel(z);
        if strcmp(word{2}, 'roller')
            loss = [lossOf.(word{1}) '_roller'];
            if strcmp(word{1}, 'prop')      % the two rollers have items of their own
                loss = regexprep(place, '^brg_', '');
                share = 1;
            end
        end
        b = [b, struct('id', place, 'part', p.id, 'loss', loss, 'share', share, 'C', n * p.mass_kg * m.cp * V / sum(V), ...
            'A', n * [pi * (q.d + H / 2) * q.B, A, pi * (q.D - H / 2) * q.B], ...
            'R', [gbd.therm.wall('cylinder', m.k, q.d / 2, q.d / 2 + H / 8, q.B), outside(1)] / n, ...
            'A_seat', n * [pi * q.d * q.B, outside(2)], 'seat', '', 'D', q.D, 'B', q.B, 'count', n, ...
            'd', q.d, 'z', z(k) + q.B / 2, 'xy', {t(abs(t(:, 3) - z(k)) < 1e-5, 1:2)}, ...
            'touch', rolling(word{2}, n, Z, H / 2, 0.6 * q.B, dm, m))]; %#ok<AGROW>
        places(end + 1) = struct('id', place, 'part', p.id, 'z0', z(k), 'z1', z(k) + q.B); %#ok<AGROW>
    end
end
end

function r = rimOf(d, D)
% The bore of the shoulder an outer ring stands against, as a radius (gbd.cad.plan.linerSeat).
r = D / 2 - gbd.cad.rule('outer_land') * (D - d) / 2;
end

function x = rolling(type, count, Z, D_w, L, d_m, m)
% The rollers of a bearing of the metal m as gbd.therm.rollerContact takes them, still without their load.
x = struct('count', count, 'type', strrep(type, 'qj', 'ball'), 'Z', Z, 'D_w', D_w, 'L', L, 'd_m', d_m, 'n', 0, ...
    'F_t', 0, 'F_0', 0, 'k', m.k, 'alpha', m.k / (m.rho * m.cp));
end

function x = loaded(x, b)
% The load b of gbd.calc.efficiency.bearingLoads on these rollers; that of a four-point bearing
% is 1.5 times the axial force.
s = 1 + 0.5 * strcmp(x.type, 'ball');
[x.n, x.F_t, x.F_0] = deal(b.n, b.F_t / s, b.F_0 / s);
end

% ---------------------------------------------------------------- shafts

function [s, on] = shaftOf(p, parts, seats, places, span)
% A shaft as nodes where something sits on it, and the node of each thing that does.
z = p.instances(1).t(3);
n = numel(p.instances);
[d_o, d_i] = deal(valueOf(p, 'd_o'), valueOf(p, 'd_i'));
m = gbd.mat.physics(p);

% what sits on the shaft: name, from, to
rows = cell(0, 3);
on = struct();
for q = parts(ismember({parts.id}, {seats(strcmp({seats.on}, p.id)).part}))
    here = places(strcmp({places.part}, q.id));
    for h = here
        rows(end + 1, :) = {h.id, h.z0, h.z1}; %#ok<AGROW>
    end
    if isempty(here)
        f = q.surfaces(ismember({q.surfaces.id}, {'bore', 'hub'}));
        if strcmp(q.kind, 'shaft')
            f = onto(q, p);
        end
        if ~isempty(f) && any(strcmp(q.kind, {'gear', 'carrier', 'shaft'}))
            z0 = q.instances(1).t(3);
            rows(end + 1, :) = {q.id, z0 + f(1).z0, z0 + f(1).z1}; %#ok<AGROW>
        end
    end
end
for r = 1:size(rows, 1)
    on.(rows{r, 1}) = [p.id '@' rows{r, 1}];
    rows{r, 1} = on.(rows{r, 1});
end
teeth = p.surfaces(strcmp({p.surfaces.id}, 'teeth'));
m_teeth = 0;
if ~isempty(teeth)
    rows(end + 1, :) = {[p.id '.body'], z + teeth.z0, z + teeth.z1};
    m_teeth = teethVolume(p) * m.rho * 1e-9;
end
% the seats the plan leaves bare: a spline to the engine
for f = p.surfaces(strcmp({p.surfaces.type}, 'spline_seat'))
    mid = z + (f.z0 + f.z1) / 2;
    if ~any([rows{:, 2}] < mid & [rows{:, 3}] > mid)
        rows(end + 1, :) = {[p.id '@' f.id], z + f.z0, z + f.z1}; %#ok<AGROW>
    end
end
f = p.surfaces(strcmp({p.surfaces.id}, 'flange'));
if ~isempty(f)
    t = valueOf(p, 'flange_t');
    rows(end + 1, :) = {[p.id '@flange'], z + f.z0 - t, z + f.z0};
end

x = [[rows{:, 2}]; [rows{:, 3}]].';
[~, order] = sort(sum(x, 2));
[rows, x] = deal(rows(order, :), x(order, :));
q = cat(1, p.profile.p);
ends = z + [min(q(:, 2)), max(q(:, 2))];
c = mean(x, 2);
cut = [ends(1); (c(1:end - 1) + c(2:end)) / 2; ends(2)];
area = pi / 4 * (d_o^2 - d_i^2);
len = diff(cut);
node = struct('name', rows(:, 1), 'z', num2cell(c), 'C', 0, 'A_in', 0, 'A_out', 0).';
V = area * len;
for k = 1:numel(node)
    bare = [cut(k), cut(k + 1)];
    inside = covered(bare, span) - sum(arrayfun(@(j) covered([max(bare(1), x(j, 1)), min(bare(2), x(j, 2))], span), 1:size(x, 1)));
    all = diff(bare) - sum(arrayfun(@(j) max(0, min(bare(2), x(j, 2)) - max(bare(1), x(j, 1))), 1:size(x, 1)));
    node(k).A_in = n * pi * d_o * max(0, inside);
    node(k).A_out = n * pi * d_o * max(0, all - max(0, inside));
    if endsWith(node(k).name, '@flange')
        d = valueOf(p, 'flange_d');
        V(k) = V(k) + pi / 4 * (d^2 - d_o^2) * t;
        node(k).A_out = node(k).A_out + n * (pi / 2 * (d^2 - d_o^2) + pi * d * t);
    end
end
C = n * (p.mass_kg - m_teeth) * m.cp * V / sum(V);
for k = 1:numel(node)
    node(k).C = C(k);
end
% a ring between two inner rings has the temperature of the shaft beneath it
for q = parts(strcmp({parts.kind}, 'spacer') & ismember({parts.id}, {seats(strcmp({seats.on}, p.id)).part}))
    r = vertcat(q.profile.p);
    [~, k] = min(abs([node.z] - q.instances(1).t(3) - mean([min(r(:, 2)), max(r(:, 2))])));
    node(k).C = node(k).C + numel(q.instances) * q.mass_kg * gbd.mat.physics(q).cp;
end
s = struct('id', p.id, 'node', node, 'R', arrayfun(@(L) gbd.therm.wall('bar', m.k, L, n * area), diff(c)).');
end

function f = onto(q, p)
% The splined seat of the shaft q that lies over the shaft p, [] for none.
f = q.surfaces(strcmp({q.surfaces.type}, 'spline_seat'));
if isempty(f)
    return
end
box = gbd.cad.partBox(p);
span = p.instances(1).t(3) + box([3 6]);
z = q.instances(1).t(3);
[L, k] = max(arrayfun(@(s) covered(z + [s.z0, s.z1], span), f));
f = f(k(L > 0));
end

function L = covered(a, b)
% The length two intervals share.
L = max(0, min(a(2), b(2)) - max(a(1), b(1)));
end

% ---------------------------------------------------------------- gears and stages

function g = gearOf(p, role, cut, seatNode)
q = p.gear;
m = gbd.mat.physics(p);
n = p.qty;
x = struct('z', q.z, 'b', q.b, 'r', q.d / 2, 'ra', q.da / 2, 'rf', q.df / 2, 'beta', abs(q.beta), ...
    'alpha_n', q.alpha_n, 'k', m.k, 'count', n, 'widths', []);
seat = '';
if cut
    x.widths = [valueOf(p, 'd_i') / 2, x.rf, q.b];
    if x.widths(1) <= 0                     % a solid shaft: to a thin core
        x.widths(1) = 0.1 * x.rf;
    end
elseif strcmp(role, 'ring')
    x.widths = widthsOf(p.profile, x.rf, valueOf(p, 'D_out') / 2);
else
    x.widths = widthsOf(p.profile, valueOf(p, 'bore') / 2, x.rf);
end
if isfield(seatNode, p.id)
    seat = seatNode.(p.id);
end
h = gbd.therm.gearBody(x);
if cut                                      % its sides begin at the outside of the shaft
    h.A_side = n * 2 * pi * max(0, x.rf^2 - (valueOf(p, 'd_o') / 2)^2);
end
C_teeth = n * teethVolume(p) * m.rho * 1e-9 * m.cp;
C_body = 0;                                 % a node of the shaft holds that of a gear shaft
if ~cut
    C_body = max(0, n * p.mass_kg * m.cp - C_teeth);
end
g = struct('id', p.id, 'role', role, 'teeth', [p.id '.teeth'], 'body', [p.id '.body'], 'cut', cut, ...
    'C_teeth', C_teeth, 'C_body', C_body, 'A_flank', h.A_flank, 'A_side', h.A_side, 'A_bore', h.A_bore, ...
    'R_teeth', h.R_teeth, 'R_bore', h.R_bore, 'seat', seat);
end

function V = teethVolume(p)
% The metal between the root and the tip circle [mm³]: the part less what lies below.
[A, rc] = gbd.cad.profileArea(p.profile);
q = p.gear;
V = p.volume_mm3 - 2 * pi * rc * A + pi / 4 * abs(q.da^2 - q.df^2) * q.b;
end

function s = stageOf(a, tag, partOf, seatNode)
brg = a.ref.brg;
N = a.N;
pin = partOf(['planet_pin' tag]);
c = partOf(['carrier' tag]);
d = valueOf(pin, 'd');
D_or = brg.D_or;
plain = strcmp(a.bearing, 'plain');
name = ['planet_rollers' tag];
A = N * pi * [d * brg.L_w, 0, D_or * brg.L_w];
C = 0;
if plain
    name = ['planet_film' tag];
else
    A(2) = N * brg.Z * pi * brg.D_w * brg.L_w;
    roller = gbd.mat.physics(partOf(name));
    C = N * partOf(name).mass_kg * roller.cp;
end
t = valueOf(c, 'plate_t');
[D, d_hub, d_sun] = deal(valueOf(c, 'plate_d'), valueOf(c, 'd_hub'), valueOf(c, 'd_sun_bore'));
hub = c.surfaces(strcmp({c.surfaces.id}, 'hub'));
a_pin = valueOf(c, 'pin_circle_d') / 2;
seats = N * 2 * pi * d * t;
if any(strcmp({pin.params.name}, 'd_core'))    % a flexible pin sits in the front plate only
    seats = N * pi * valueOf(pin, 'd_seat') * valueOf(pin, 'L_seat');
end
s = struct('tag', tag, 'loss', a.key, 'plain', plain, 'pin', pin.id, 'carrier', c.id, 'rollers', name, ...
    'thrown', ['thrown' tag], 'C', [C, N * pin.mass_kg * gbd.mat.physics(pin).cp, c.mass_kg * gbd.mat.physics(c).cp], 'A', A, ...
    'A_pin', seats, 'A_carrier', pi / 2 * (2 * D^2 - d_hub^2 - d_sun^2) + 2 * pi * D * t, ...
    'R_carrier', gbd.therm.wall('cylinder', gbd.mat.physics(c).k, d_hub / 2, a_pin, t), 'hub', pi * d_hub * (hub.z1 - hub.z0), ...
    'seat', '', 'touch', []);
if ~plain
    s.touch = rolling('planet', N, brg.Z, brg.D_w, brg.L_w, brg.D_pw, roller);
end
if isfield(seatNode, c.id)
    s.seat = seatNode.(c.id);
end
end

% ---------------------------------------------------------------- the housing

function [C, J, boss, flange] = housingOf(parts, walls, bearing, liners, cast)
% The walls and the lengths of shell between them, how they join, and the seats of bearings.
% Between two walls the shell has one outline, a nose or that round the stages. A plate
% between two stages is a wall without a shell of its own.
m = gbd.mat.physics(parts(1));
f = [parts.features];
named = @(list, word) list(~cellfun(@isempty, regexp({list.name}, ['^' word '(_\d+)?$'], 'once')));
argsOf = @(list) [list.args];
[shell, cavity] = deal(argsOf(named(f, 'Shell')), argsOf(named(f, 'Cavity')));
isPlate = arrayfun(@(p) isempty(named(p.features, 'Shell')), parts);
plate = [];
if any(isPlate)
    plate = argsOf(named([parts(isPlate).features], 'Flange'));
end
bores = zeros(0, 5);
for q = argsOf(named(f, 'Bore'))
    bores = [bores; q.circles, repmat([q.z0, q.z1], size(q.circles, 1), 1)]; %#ok<AGROW>
end
at = @(list, z) list(find([list.z0] <= z + 1e-6 & [list.z1] >= z - 1e-6, 1));

nw = numel(walls);
names = {walls.name};
for k = 1:nw
    if nnz(strcmp({walls.name}, names{k})) > 1
        names{k} = sprintf('%s_%d', names{k}, nnz(strcmp({walls(1:k).name}, walls(k).name)));
    end
end
z = [walls.z];

% the lengths of shell: area inside the outline, metal across the axis
[A_s, half] = deal(zeros(1, nw - 1));
C = struct('name', {}, 'z', {}, 'C', {}, 'A_in', {}, 'A_out', {});
tube = C;
for k = 1:nw - 1
    zm = (z(k) + z(k + 1)) / 2;
    L = z(k + 1) - z(k);
    q = at(shell, zm);
    A_s(k) = gbd.cad.profileArea(q.outline);
    U = pathLength(q.outline);
    U_in = U;
    q = at(cavity, zm);
    if ~isempty(q)
        U_in = pathLength(q.outline);
    end
    w = cast.thick.shell;
    if A_s(k) < max(cast.zones(:, 3))^2 * pi / 4 * (1 - 1e-9) && any(zm > cast.zones(:, 1) & zm < cast.zones(:, 2) & cast.zones(:, 3) < max(cast.zones(:, 3)))
        w = cast.thick.nose;
    end
    half(k) = gbd.therm.wall('bar', m.k, L / 2, (U + U_in) / 2 * w);
    tube(k) = struct('name', sprintf('case.shell_%d', k), 'z', zm, 'C', (U + U_in) / 2 * w * L, 'A_in', U_in * L, ...
        'A_out', U * L);
end

% the walls. Where a nose begins, the wall reaches past it: that part of the face is outside
R_wall = zeros(1, nw);
r_mid = zeros(1, nw);
for k = 1:nw
    t = gbd.cad.plan.wallAt(cast, z(k));
    zm = z(k) + t / 2 * ((k == 1) - (k == nw)); % an end wall lies behind its outer face
    q = [];
    if ~isempty(plate)
        q = at(plate, zm);
    end
    if ~isempty(q)
        t = q.z1 - q.z0;
    end
    side = [0, A_s(max(k - 1, 1):min(k, nw - 1)), 0];
    side = side([1, 2] + (k > 1));              % the outline behind the wall and before it, 0: outside
    A = max(side);
    holes = bores(bores(:, 4) < zm & bores(:, 5) > zm, 1:3);
    cut = pi / 4 * holes(:, 3).^2;
    net = max(A - sum(cut), 0.02 * A);
    [A_in, A_out] = deal(0);
    for j = 1:2
        within = side(j) == A | hypot(holes(:, 1), holes(:, 2)) + holes(:, 3) / 2 <= sqrt(side(j) / pi) * (1 + 1e-6);
        A_in = A_in + max(0, side(j) - sum(cut(within)));
        A_out = A_out + max(0, A - side(j) - sum(cut(~within)));
    end
    r = sqrt(A / pi);
    r_mid(k) = r / sqrt(2);
    R_wall(k) = gbd.therm.wall('cylinder', m.k, r_mid(k), r, t);
    C(k) = struct('name', ['case.' names{k}], 'z', zm, 'C', net * t, 'A_in', A_in, 'A_out', A_out);
end
C = [C, tube];
% where an inner wall meets the shell, three resistances end in one point: the wall (Rw) and
% half of the shell on each side (R1, R2). Without a node there: star into triangle
J = struct('from', {}, 'to', {}, 'R', {});
for k = 1:nw
    Rw = R_wall(k);
    here = ['case.' names{k}];
    side = sprintf('case.shell_%d', min(k, nw - 1));
    if k == 1 || k == nw
        J(end + 1) = struct('from', here, 'to', side, 'R', Rw + half(min(k, nw - 1))); %#ok<AGROW>
        continue
    end
    [R1, R2] = deal(half(k - 1), half(k));
    before = sprintf('case.shell_%d', k - 1);
    J(end + 1) = struct('from', here, 'to', before, 'R', Rw + R1 + Rw * R1 / R2); %#ok<AGROW>
    J(end + 1) = struct('from', here, 'to', side, 'R', Rw + R2 + Rw * R2 / R1); %#ok<AGROW>
    J(end + 1) = struct('from', before, 'to', side, 'R', R1 + R2 + R1 * R2 / Rw); %#ok<AGROW>
end

boss = struct('id', {}, 'C', {}, 'on', {}, 'R', {}, 'A_in', {}, 'A_out', {});
for b = bearing
    [~, k] = min(abs(z - b.z));
    r = b.D / 2 + gbd.cad.plan.bossWall(cast, b.xy(1, :), b.z);
    s = find(z(1:end - 1) <= b.z & z(2:end) >= b.z, 1);
    out = isempty(s) || (A_s(s) < max(A_s) && hypot(b.xy(1, 1), b.xy(1, 2)) > sqrt(A_s(s) / pi));
    A = b.count * 2 * pi * r * b.B;
    boss(end + 1) = struct('id', ['boss_' regexprep(b.id, '^brg_', '')], ...
        'C', b.count * pi * (r^2 - (b.D / 2)^2) * b.B, 'on', ['case.' names{k}], ...
        'R', gbd.therm.wall('cylinder', m.k, r, max(r_mid(k), 1.2 * r), gbd.cad.plan.wallAt(cast, z(k))) / b.count, ...
        'A_in', A * ~out, 'A_out', A * out); %#ok<AGROW>
end
% the capacities add up to the mass of the parts of the housing
scale = sum([parts.mass_kg]) * m.cp / (sum([C.C]) + sum([boss.C]));
for k = 1:numel(C)
    C(k).C = C(k).C * scale;
end
for k = 1:numel(boss)
    boss(k).C = boss(k).C * scale + liners(k).C;
end
flange = pathLength(at(shell, C(strcmp({C.name}, 'case.rear')).z).outline) * valueOf(parts(1), 'flange_w');
end

function q = linersOf(parts, bearing)
% The steel liner of each bearing seat: heat capacity C [J/K], resistance R [K/W] of its wall
% and area A [mm²] of its seat in the housing; no capacity where there is none. A liner round
% two bearings is shared between them by their widths. The ring that holds a liner counts with
% the bearing beside it.
q = repmat(struct('C', 0, 'R', 0, 'A', Inf), 1, numel(bearing));
for p = parts(strcmp({parts.kind}, 'liner'))
    m = gbd.mat.physics(p);
    path = cat(1, p.profile.p);
    r = max(path(:, 1));
    for i = p.instances
        ends = i.t(3) + [min(path(:, 2)), max(path(:, 2))];
        in = arrayfun(@(b) b.z > ends(1) && b.z < ends(2) && r > b.D / 2 ...
            && any(hypot(b.xy(:, 1) - i.t(1), b.xy(:, 2) - i.t(2)) < 1e-3), bearing);
        for k = find(in)
            b = bearing(k);
            q(k).C = q(k).C + p.mass_kg * m.cp * b.B / sum([bearing(in).B]);
            q(k).R = gbd.therm.wall('cylinder', m.k, b.D / 2, r, b.B) / b.count;
            if endsWith(b.loss, 'QJ')       % through the shoulder beside it, its ring stands free of the wall
                q(k).R = gbd.therm.wall('cylinder', m.k, rimOf(b.d, b.D), r, gbd.cad.plan.shoulderWidth(2)) / b.count;
            end
            q(k).A = b.count * 2 * pi * r * b.B;
        end
    end
end
for p = parts(strcmp({parts.kind}, 'retainer'))            % a ring heats up with the liner it holds
    for i = p.instances
        far = arrayfun(@(b) abs(b.z - i.t(3)) + 1e6 * ~any(hypot(b.xy(:, 1) - i.t(1), b.xy(:, 2) - i.t(2)) < 1e-3), bearing);
        [~, k] = min(far);
        q(k).C = q(k).C + p.mass_kg * gbd.mat.physics(p).cp;
    end
end
end

function L = pathLength(seg)
% The length of a path of lines and arcs [mm].
L = 0;
for s = seg
    p = s.p;
    if strcmp(s.type, 'line')
        L = L + norm(p(2, :) - p(1, :));
        continue
    end
    v = p - s.c;
    turn = atan2(v(2, 2), v(2, 1)) - atan2(v(1, 2), v(1, 1));
    if ~s.ccw
        turn = -turn;
    end
    L = L + norm(v(1, :)) * (turn + 2 * pi * (turn <= 0));
end
end

function x = valueOf(p, name)
% A parameter of a part of the plan.
x = p.params(strcmp({p.params.name}, name)).value;
end
