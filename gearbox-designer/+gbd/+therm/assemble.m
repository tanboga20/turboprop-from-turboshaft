function N = assemble(B, items, op, K)
%ASSEMBLE The thermal network of a gearbox from its parts, its losses and its oil.
%   N = gbd.therm.assemble(B, items, op, K)
%     B       the parts (gbd.therm.bodies); case, boss and flange may be empty, as for a
%             stage taken out of its gearbox
%     items   the losses as gbd.calc.efficiency.designLosses lists them: kind, part, P [W]
%             and P0 [W], the part of P that does not come from the load
%     op      T_feed, T_air [°C]; T_engine [°C], [] for a flange that passes no heat; mcp,
%             a struct with the oil flow times its specific heat [W/K] of each loss that has
%             an oil feed, by its part, and leak, the oil that passes no part. Optional:
%             f_T and f_n, the shares of the torque and of the speeds the contacts of the teeth
%             are taken at, 1; C_feed and C_sump [J/K], the oil in the tank and in the
%             housing; feed, a
%             struct with the temperature [°C] of the oil a loss gets, by its part, where it
%             is not T_feed; and heat, true for the nodes with their heat alone, without the
%             engine, the links and the oil
%     K       the coefficients, a struct with a value per id of gbd.therm.coef
%   Beside the fields of gbd.therm.network the links keep the resistance R [K/W] and the
%   surface A [mm²] they were made from, the streams their surface A [mm²], the flow c [W/K]
%   and its share split, so that gbd.therm.retune can change the coefficients.
%
%   Heat goes in here:
%     - the loss of a mesh, half into the teeth of each gear (NASA TP-2367 and TP-2911);
%     - of a rolling bearing, P0 into its oil, half of the rest into the rollers and a
%       quarter into each ring; all the loss of a plain bearing into its film;
%     - windage into the mist, any other loss into the sump.
%   The oil goes this way:
%     - half of the oil of a mesh to each of its two gears (assumption of the app), the share
%       jet_catch of it wets the teeth. The flanks of a gear are counted once: under a jet
%       they give their heat to its oil only, for jet_flank is already the mean over a turn.
%       Two jets share the flanks; without a jet the oil thrown around wets them (thrown_oil);
%     - the share bearing_catch of the oil of a bearing goes through it and mixes there;
%     - in a planetary stage all that oil is then thrown outwards ('thrown') and mixes there.
%       It wets the teeth of the ring (thrown_oil): no jet reaches them;
%     - all of it ends in the mist inside the housing, drains into the sump and goes back to
%       the feed, where the cooler holds the temperature.
%   The mist wets the inside of the housing and the gears of a parallel stage, the thrown oil
%   those of a planetary one, teeth and sides; the oil that drains, a quarter of the shell at
%   the bottom (assumption of the app). Meshing teeth also give heat to each other where they
%   touch (gbd.therm.meshContact), and so do rollers and rings (gbd.therm.rollerContact).
%   Error gbd:therm:flow when the parts get more oil than flows: op.leak is then below zero.

N = gbd.therm.network();
C = struct('heat', false, 'C_feed', 0, 'C_sump', 0, 'feed', struct(), 'leak', 0, 'T_engine', [], 'f_T', 1, 'f_n', 1);
for f = reshape(fieldnames(op), 1, [])
    C.(f{1}) = op.(f{1});
end
op = C;
P = [items.P];
P(isnan(P)) = 0;
P0 = [items.P0];
P0(isnan(P0)) = 0;
P0 = min(P0, P);
key = {items.part};
kind = {items.kind};
heat = @(what, part) sum(P(strcmp(kind, what) & strcmp(key, part)));
idle = @(what, part) sum(P0(strcmp(kind, what) & strcmp(key, part)));
N = gbd.therm.addNode(N, 'feed', op.C_feed, 0, op.T_feed);
N = gbd.therm.addNode(N, 'air', [], [], op.T_air);
N = gbd.therm.addNode(N, 'mist', 0, sum(P(strcmp(kind, 'windage'))));
N = gbd.therm.addNode(N, 'sump', op.C_sump, sum(P(strcmp(kind, 'extra'))));
for s = B.planet
    N = gbd.therm.addNode(N, s.thrown, 0, 0);
end
for f = reshape(fieldnames(op.feed), 1, [])
    N = gbd.therm.addNode(N, ['feed_' f{1}], [], [], op.feed.(f{1}));
end

% ---- the metal
for c = B.case
    N = gbd.therm.addNode(N, c.name, c.C, 0);
end
for b = B.boss
    N = gbd.therm.addNode(N, b.id, b.C, 0);
end
for s = B.shaft
    for q = s.node
        N = gbd.therm.addNode(N, q.name, q.C, 0);
    end
end
Q = zeros(1, numel(B.gear));
for m = B.mesh
    Q(m.gears) = Q(m.gears) + heat('mesh', m.loss) / 2;
end
for k = 1:numel(B.gear)
    g = B.gear(k);
    N = gbd.therm.addNode(N, g.teeth, g.C_teeth, Q(k));
    if ~g.cut
        N = gbd.therm.addNode(N, g.body, g.C_body, 0);
    end
end
for s = B.planet
    P_load = heat('bearing', s.loss) - idle('bearing', s.loss);
    N = gbd.therm.addNode(N, s.carrier, s.C(3), 0);
    if s.plain
        N = gbd.therm.addNode(N, s.pin, s.C(2), 0);
        N = gbd.therm.addNode(N, [s.rollers '.oil'], 0, heat('bearing', s.loss));
    else
        N = gbd.therm.addNode(N, s.pin, s.C(2), P_load / 4);
        N = gbd.therm.addNode(N, [s.rollers '.roller'], s.C(1), P_load / 2);
        N = gbd.therm.addNode(N, [s.rollers '.oil'], 0, idle('bearing', s.loss));
        k = strcmp(N.id, ['planet' s.tag '.body']);
        N.Q(k) = N.Q(k) + P_load / 4;
    end
end
ball = {};
for b = B.bearing
    P_load = b.share * (heat('bearing', b.loss) - idle('bearing', b.loss));
    N = gbd.therm.addNode(N, [b.id '.inner'], b.C(1), P_load / 4);
    N = gbd.therm.addNode(N, [b.id '.roller'], b.C(2), P_load / 2);
    N = gbd.therm.addNode(N, [b.id '.outer'], b.C(3), P_load / 4);
    N = gbd.therm.addNode(N, [b.id '.oil'], 0, b.share * idle('bearing', b.loss));
    if endsWith(b.loss, 'QJ')               % the only ball bearing of a design
        ball{end + 1} = [b.id '.oil']; %#ok<AGROW>
    end
end
if op.heat
    N.Q = N.Q + (K.ball_drag - 1) * N.Q .* ismember(N.id, ball);
    return
end

% ---- conduction and the surfaces in the oil
for s = B.shaft
    for k = 1:numel(s.R)
        N = joint(N, s.node(k).name, s.node(k + 1).name, s.R(k), Inf, 'conduction', '', K);
    end
    for q = s.node
        N = joint(N, q.name, 'mist', 0, q.A_in, 'surface', 'turning_air', K);
        N = joint(N, q.name, 'air', 0, q.A_out, 'air', 'turning_air', K);
    end
end
if isfield(B, 'fit')
    for f = B.fit                           % a shaft on a shaft
        N = joint(N, f.from, f.to, 0, f.A, 'seat', 'seat', K);
    end
end
wet = zeros(1, numel(B.gear));              % the jets on each gear
for m = B.mesh
    wet(m.gears) = wet(m.gears) + (flowOf(op.mcp, m.loss) > 0);
end
for k = 1:numel(B.gear)
    g = B.gear(k);
    N = joint(N, g.teeth, g.body, g.R_teeth, Inf, 'conduction', '', K);
    around = 'mist';
    if ~strcmp(g.role, 'gear')
        around = ['thrown' regexp(g.id, '\d*$', 'match', 'once')];
    end
    N = joint(N, g.body, around, 0, g.A_side, 'surface', 'thrown_oil', K);
    if wet(k) == 0
        N = joint(N, g.teeth, around, 0, g.A_flank, 'surface', 'thrown_oil', K);
    end
    if ~isempty(g.seat) && ~g.cut
        N = joint(N, g.body, g.seat, g.R_bore, g.A_bore, 'seat', 'seat', K);
    end
end
for m = B.mesh
    [R, A] = gbd.therm.meshContact(m.touch, op.f_T, op.f_n);
    N = joint(N, B.gear(m.gears(1)).teeth, B.gear(m.gears(2)).teeth, R, A, 'contact', 'mesh_film', K);
end
for s = B.planet
    planet = ['planet' s.tag '.body'];
    ids = {s.pin, [s.rollers '.roller'], planet};
    h = 'bearing_oil';
    if s.plain
        h = 'film_wall';
    end
    for k = 1:3
        N = joint(N, ids{k}, [s.rollers '.oil'], 0, s.A(k), 'surface', h, K);
    end
    if ~s.plain
        N = touching(N, ids, s.touch, op, K);
    end
    N = joint(N, s.pin, s.carrier, 0, s.A_pin, 'seat', 'seat', K);
    N = joint(N, s.carrier, s.thrown, 0, s.A_carrier, 'surface', 'thrown_oil', K);
    if ~isempty(s.seat)
        N = joint(N, s.carrier, s.seat, s.R_carrier, s.hub, 'seat', 'seat', K);
    end
end
for b = B.bearing
    ids = strcat(b.id, {'.inner', '.roller', '.outer'});
    for k = 1:3
        N = joint(N, ids{k}, [b.id '.oil'], 0, b.A(k), 'surface', 'bearing_oil', K);
    end
    N = touching(N, ids, b.touch, op, K);
    N = joint(N, ids{1}, b.seat, b.R(1), b.A_seat(1), 'seat', 'seat', K);
    N = joint(N, ids{3}, ['boss_' regexprep(b.id, '^brg_', '')], b.R(2), b.A_seat(2), 'seat', 'seat', K);
end

% ---- the housing
for j = B.join
    N = joint(N, j.from, j.to, j.R, Inf, 'conduction', '', K);
end
for b = B.boss
    N = joint(N, b.id, b.on, b.R, Inf, 'conduction', '', K);
end
low = 0.25;                                 % the share of the shell the draining oil wets
name = [{B.case.name}, {B.boss.id}];
A_in = [B.case.A_in, B.boss.A_in];
A_out = [B.case.A_out, B.boss.A_out];
for k = 1:numel(name)
    part = low * startsWith(name{k}, 'case.shell');
    N = joint(N, name{k}, 'mist', 0, (1 - part) * A_in(k), 'surface', 'thrown_oil', K);
    N = joint(N, name{k}, 'sump', 0, part * A_in(k), 'surface', 'thrown_oil', K);
    N = joint(N, name{k}, 'air', 0, A_out(k), 'air', 'case_air', K);
end
if ~isempty(op.T_engine) && ~isempty(B.case)
    N = gbd.therm.addNode(N, 'engine', [], [], op.T_engine);
    rear = find([strcmp({B.case(1:end - 1).name}, 'case.rear'), true], 1);
    N = joint(N, 'engine', B.case(rear).name, 0, B.flange, 'seat', 'engine_flange', K);
end

% ---- the drag of the oil in the ball bearings, apart for gbd.therm.retune
N.drag = zeros(size(N.Q));
k = ismember(N.id, ball);
N.drag(k) = N.Q(k);
N.ball_drag = K.ball_drag;
N.Q = N.Q + (K.ball_drag - 1) * N.drag;

% ---- the oil
total = 0;
into = struct();                            % oil that reaches the thrown oil of each stage
for s = B.planet
    into.(s.thrown) = 0;
end
for m = B.mesh
    c = flowOf(op.mcp, m.loss);
    if c == 0
        continue
    end
    to = 'mist';
    if ~isempty(m.stage)
        to = B.planet(strcmp({B.planet.loss}, m.stage)).thrown;
        into.(to) = into.(to) + c;
    end
    total = total + c;
    for k = m.gears
        g = B.gear(k);
        N = past(N, ['jet to ' g.id], c / 2, source(op, m.loss), g.teeth, g.A_flank / wet(k), to, '', K);
    end
end
for s = B.planet
    c = flowOf(op.mcp, s.loss);
    N = through(N, s.rollers, c, source(op, s.loss), s.thrown, s.plain, K);
    into.(s.thrown) = into.(s.thrown) + c;
    total = total + c;
    N = past(N, ['out of ' s.thrown], into.(s.thrown), s.thrown, '', 0, 'mist', '', K);
end
for b = B.bearing
    c = b.share * flowOf(op.mcp, b.loss);
    N = through(N, b.id, c, source(op, b.loss), 'mist', false, K);
    total = total + c;
end
N = past(N, 'drain', total, 'mist', '', 0, 'sump', '', K);
% what passes no part here: the leakage and the oil of any loss without a node of its own
rest = op.leak + sum(structfun(@(c) c, op.mcp)) - total;
if rest < -1e-9 * total
    error('gbd:therm:flow', 'The parts get %g W/K of oil, but only %g W/K flow.', total, total + rest);
elseif rest > 1e-9 * total
    N = past(N, 'leak', rest, 'feed', '', 0, 'sump', '', K);
else
    rest = 0;
end
N = past(N, 'return', total + rest, 'sump', '', 0, 'feed', '', K);
end

function N = joint(N, i, j, R, A, kind, coefId, K)
% A link of the resistance R [K/W] in series with the surface A [mm²] of a coefficient, A Inf
% for conduction alone; left out without a surface.
if ~(A > 0)
    return
end
h = Inf;
if ~isempty(coefId)
    h = K.(coefId);
end
N = gbd.therm.addLink(N, i, j, 1 / (R + 1 / (h * A * 1e-6)), kind, coefId);
N.link.R(numel(N.link.G), 1) = R;
N.link.A(numel(N.link.G), 1) = A;
end

function N = touching(N, ids, x, op, K)
% The rollers ids{2} against the inner ring ids{1} and the outer ring ids{3}.
[R, A] = gbd.therm.rollerContact(x, op.f_T, op.f_n);
for k = 1:2
    N = joint(N, ids{2 * k - 1}, ids{2}, R(k), A(k), 'contact', 'roller_film', K);
end
end

function N = past(N, name, c, from, part, A, to, split, K)
% An oil stream of the flow c [W/K] over the flanks A [mm²] of a part, '' for none. split:
% 'into' for the share of the oil a bearing catches, 'past' for the rest, '' for all of it.
[hA, share] = deal(0);
if ~isempty(part)
    [hA, share] = deal(K.jet_flank * A * 1e-6, K.jet_catch);
end
f = struct('into', K.bearing_catch, 'past', 1 - K.bearing_catch);
f.all = 1;
if isempty(split)
    split = 'all';
end
N = gbd.therm.addStream(N, name, f.(split) * c, from, part, hA, share, to);
n = numel(N.stream.mcp);
N.stream.A(n, 1) = A;
N.stream.c(n, 1) = c;
N.stream.split{n, 1} = split;
end

function N = through(N, name, c, from, to, all, K)
% The oil of a bearing: the share it catches goes through it, the rest past it.
if c <= 0
    return
end
split = 'into';
if all
    split = '';
end
N = past(N, ['into ' name], c, from, '', 0, [name '.oil'], split, K);
N = past(N, ['out of ' name], c, [name '.oil'], '', 0, to, split, K);
if ~all
    N = past(N, ['past ' name], c, from, '', 0, to, 'past', K);
end
end

function c = flowOf(mcp, part)
% The oil of a loss [W/K], 0 for one without a feed.
c = 0;
if isfield(mcp, part)
    c = mcp.(part);
end
end

function id = source(op, part)
% The node a loss gets its oil from.
id = 'feed';
if isfield(op.feed, part)
    id = ['feed_' part];
end
end
