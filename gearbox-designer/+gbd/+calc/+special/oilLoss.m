function r = oilLoss(M, x)
%OILLOSS How long a gearbox runs after its oil is gone.
%   r = gbd.calc.special.oilLoss(M, x) for the thermal network M of gbd.calc.thermal.readTables and
%     x.f_T       torque after the loss as a share of that of the network, the maximum continuous
%     x.flows     struct with the id of the oil, oil
%     x.T_feed, x.T_air   temperature of the oil at the inlet before the loss and of the air [°C]
%     x.T_ref     oil temperature the heats of M belong to [°C]
%     x.metals    gbd.calc.thermal.metals; without it those without a choice
%     x.class, x.liner, x.liner_pm   clearance class of the bearings, liners in their seats [mm]
%                 and their interference [‰], as gbd.calc.thermal.expansions takes them
%     x.gear_steel, x.gear_HRC, x.brg_steel, x.brg_HRC   steel of the gears ('p53' or 'c9310') and
%                 of the bearings ('s52100' or 'm50'), and their hardness at room temperature [HRC]
%     x.teeth     struct array: name, pair (the row of M.pairs) and gear (1 or 2 of it), and SH and
%                 SF, the static safety factors at the torque of x.f_T; may be empty
%     x.s0        static safety factor of each bearing of M.bearings at the torque of x.f_T; NaN
%                 where it is not known
%     x.P, x.n    load on the bearings of each row of M.bearings [N] and speed of one ring against the
%                 other [rpm]; NaN where they are not known: then rollers and rings do not touch
%     x.Ra        roughness of the flanks [µm]
%     x.end_min   how long to follow it [min]
%   Before the loss the gearbox has run at this torque until all is warm. Then no oil comes in any
%   more: no jet cools the teeth and the bearings, the heat leaves through the metal, the mist of
%   the housing, which is now air, and the outer wall. At first the oil that is left on the metal
%   still parts the surfaces a little; when it is used up they rub dry.
%     teeth      friction as with oil while the rest of it lasts, then a coefficient of 0.20 (more
%                than 0.2 with hardly any oil: R. Errichello, Gear Technology, May/June 1991)
%     bearings   friction of the load as with oil, then 4 times as much
%                NASA ran a whole helicopter gearbox at 150 kW without oil until it failed after 28
%                minutes (TM X-71867, 1976) and calculated its temperatures (TP-2367, 1984): with the
%                losses of oiled teeth, 0.25 % a mesh, they were right within 9 % for 25 minutes;
%                from the 26th on it took 4 times those losses
%     drag of the oil gone, windage that of air
%     cooling    of everything the oil wetted: the coefficients of a turning shaft in air
%                (gbd.therm.coef, turning_air); the outside of the housing as before
%     contact    rollers and balls give their heat to the rings where they touch, as teeth do
%                (gbd.therm.meshContact): through steel and film while the oil lasts, then through
%                steel alone. With oil gbd.therm.assemble leaves this way out, for the oil carries
%                the heat; without oil it is the only one that counts
%   How long the rest of the oil lasts cannot be calculated; it is taken from tests: about 26 minutes
%   in that gearbox. NASA also ran steel gears of 28 and 42 teeth without oil at 10,000 rpm: 2 to 23
%   minutes at 59 N·m, half of the runs less than 9 (NASA/TM-2011-217106, Table 2); 41 and 43
%   minutes at the same torque, 8 and 9 minutes at 84 N·m (R. Handschuh, L. Gargano,
%   NASA/TM-2014-218396). Dry teeth of that rig heat up and fail within one or two minutes. So the
%   three runs are
%     fast     no oil left at once, low end of the cooling
%     middle   8 minutes, middle cooling
%     slow     40 minutes, high end of the cooling
%   and their times are an order of magnitude, never a promise.
%   Each run ends at the first of these:
%     'play'       a bearing has lost its clearance and begins to jam. Its clearance at the start
%                  is the smallest of its class in the fast run, the middle one and the largest
%     'backlash'   the gap between the teeth of a pair is used up: the gears press on both flanks
%                  and jam. NASA saw it end runs early (TM-2011-217106, p. 3). The tolerances are at
%                  their worst in the fast run, in the middle and at their best; only for pairs whose
%                  tolerances are known
%     'tooth'      the hot tooth no longer carries the torque: SF or SH times what the steel keeps
%                  of its strength (gbd.calc.special.hotSteel) falls to 1
%     'raceway'    the hot raceway no longer carries the load: the static safety of the bearing
%                  times the square (rollers) or the third power (balls) of what the steel keeps of
%                  its hardness falls to 1. The pressure goes with the root and the third root of
%                  the load (Hertz). In a planet the rollers are of bearing steel, the pin and the
%                  bore they run on of the steel of the gears; the softer one counts
%     'range'      a tooth is hotter than the measurements of its softening reach: 316 °C, for
%                  Pyrowear 53 538 °C. What comes after cannot be calculated
%     'brg_range'  the same for a bearing: 260 °C, for M50 538 °C
%     'film'       a plain bearing has no film without oil: it seizes within seconds
%   No end, but among the events of the middle run, is
%     'soft'       the steel of a bearing falls below 58 HRC, from where its life drops sharply
%                  (D. P. Townsend, NASA TM-106562, 1994, p. 1). It turns on for minutes, but it has
%                  to be replaced
%   Nor is scuffing: the teeth scuff and wear as soon as the rest of the oil is used up, damage that
%   a test of this kind allows (14 CFR 29.927(c)).
%   r has the fields
%     minutes    [fast, middle, slow], the time to the first end; Inf when none comes in end_min
%     event      1x3 struct array, that end: kind, name {tr, en}, node, T [°C], t [min]
%     events     of the middle run, every end and 'soft' in the order of time, one per part and kind
%     film       [fast, middle, slow], how long the rest of the oil lasts [min]
%     t          the times [min], a column; T [°C] of the middle run, a row per time; T_fast and
%                T_slow likewise
%     play       the smallest clearance over time of each bearing of the middle run [µm], a column
%                per bearing; play_name
%     SH, SF     the smallest safety factors of the teeth over time, middle run; NaN without teeth
%     start      temperatures before the loss [°C]
%     mu         coefficient of friction before the loss, per pair

FILM = [0, 8, 40];                          % min: fast, middle, slow
DRY = 0.20;                                 % coefficient of friction of dry teeth
LOAD = [1, 4];                              % friction of the bearings: with the rest of the oil, dry
air = gbd.therm.coef('turning_air');
wall = gbd.therm.coef('case_air');
film = gbd.therm.coef('mesh_film');
SKIN = [film.lo, film.mid, film.hi];
steel = gbd.therm.material('bearing_steel');
COOL = [air.lo, air.mid, air.hi];
CASE = [wall.lo, wall.mid, wall.hi];
SOFT = 58;                                  % HRC

op = struct('flows', struct('oil', x.flows.oil), 'T_ref', x.T_ref, 'T_feed', x.T_feed, 'T_air', x.T_air, 'T_engine', [], ...
    'flow', 1, 'f_T', x.f_T, 'f_n', 1);
[~, warm] = gbd.calc.thermal.network(M, op, struct());
T0 = warm.solution.T;
eta = gbd.calc.shared.oil(x.flows.oil, warm.T_loss).eta;
mist = @(eta) (0.028 * eta + 0.019)^0.2;

% ---- the friction of each pair with oil, and what the teeth of each node heat without it
n = numel(M.N.id);
mu = nan(1, numel(M.pairs));
[more, count] = deal(zeros(n, 1));
for k = 1:numel(M.pairs)
    p = M.pairs(k);
    g = struct('z1', p.z1, 'z2', p.z2, 'mn', p.mn_mm, 'alpha_n', p.alphan_deg, 'beta', p.beta_deg, 'b', p.b_mm, ...
        'x1', p.x1, 'x2', p.x2, 'internal', strcmp(p.kind, 'ring'), 'da1', p.da1_mm, 'da2', p.da2_mm, 'K', p.K, ...
        'relief', true, 'driver', 1, 'T1', x.f_T * p.T1_Nm, 'n1', p.n1_rpm, 'Ra', x.Ra);
    g.da1(isnan(g.da1)) = [];
    g.da2(isnan(g.da2)) = [];
    mu(k) = gbd.therm.flash(g, g.T1, g.n1, x.Ra, eta).mu;
    if isfinite(mu(k))
        more([p.t1 p.t2]) = more([p.t1 p.t2]) + 1 / mu(k);
        count([p.t1 p.t2]) = count([p.t1 p.t2]) + 1;
    end
end
more(count > 0) = more(count > 0) ./ count(count > 0);
more(count == 0) = 1 / 0.03;                % teeth without a pair in the table: a usual friction
more = max(more, 1 / DRY);                  % dry teeth never rub less than oiled ones

% ---- what ends the run
if ~isfield(x, 'metals')
    x.metals = gbd.calc.thermal.metals([]);
end
E = gbd.calc.thermal.expansions(M, struct('class', x.class, 'liner', x.liner, 'liner_pm', x.liner_pm, 'held', true, 'room', 1, ...
    'metals', x.metals));
gap = E(strcmp({E.kind}, 'backlash'));
E = E(strcmp({E.kind}, 'play'));
S0 = nan(numel(E), 3);
for k = 1:numel(E)
    if ~any(isnan(E(k).S0))
        S0(k, :) = [E(k).S0(1), mean(E(k).S0), E(k).S0(2)];
    end
end
t = [0:2:60, 65:5:600, 610:10:1800, 1830:30:60 * x.end_min].';
t = t(t <= 60 * x.end_min);
[runs, play, backlash] = deal(cell(1, 3));
r = struct('minutes', inf(1, 3), 'event', [], 'events', [], 'film', FILM, 't', t / 60, 'T', [], 'T_fast', [], 'T_slow', [], ...
    'play', [], 'play_name', {{}}, 'SH', nan(size(t)), 'SF', nan(size(t)), 'start', T0, 'mu', mu);
found = cell(1, 3);
for j = 1:3
    K = struct('thrown_oil', COOL(j), 'bearing_oil', COOL(j), 'turning_air', COOL(j), 'case_air', CASE(j));
    dry = op;
    [dry.flow, dry.T_loss] = deal(0, warm.T_loss);
    N = gbd.calc.thermal.network(M, dry, K);
    heat = warm.losses.Q(:, 1) .* [ones(n, 1), more * DRY] + warm.losses.Q(:, 2) * LOAD ...
        + warm.losses.Q(:, 4) * mist(0) / mist(eta);    % a column with the rest of the oil, one without
    N.T(strcmp(N.id, 'feed')) = NaN;        % the cooler no longer holds a temperature
    N.C(ismember(N.id, {'feed', 'sump'})) = 0;      % the oil has run out
    N.C = max(N.C, 1);                      % J/K: a place that only oil reached floats free
    phase = {touching(N, SKIN(j)), touching(N, Inf)};       % with the rest of the oil, dry
    [phase{1}.Q, phase{2}.Q] = deal(heat(:, 1), heat(:, 2));
    a = gbd.therm.march(phase{1}, t, T0, @(~, at, ~) phase{1 + (at > 60 * FILM(j))});
    runs{j} = a.T;
    play{j} = nan(numel(t), numel(E));
    for k = 1:numel(E)
        q = E(k).at(a.T, 1);
        play{j}(:, k) = S0(k, j) - q.needed;
    end
    backlash{j} = nan(numel(t), numel(gap));
    for k = 1:numel(gap)
        q = gap(k).at(a.T, 1);
        backlash{j}(:, k) = [q.j_min, (q.j_min + q.j_max) / 2, q.j_max] * ((1:3).' == j);
    end
    found{j} = eventsOf(j);
end
[r.T_fast, r.T, r.T_slow] = runs{:};
r.play = play{2};
r.play_name = cat(1, E.name);
r.events = found{2};
none = struct('kind', '', 'name', {{'', ''}}, 'node', NaN, 'T', NaN, 't', Inf);
r.event = repmat(none, 1, 3);
for j = 1:3
    k = find(~strcmp({found{j}.kind}, 'soft'), 1);
    if ~isempty(k)
        r.event(j) = found{j}(k);
        r.minutes(j) = found{j}(k).t;
    end
end
if ~isempty(x.teeth)
    [r.SH, r.SF] = deal(inf(size(t)));
    for one = x.teeth
        [H, F] = hot(one, r.T);
        r.SH = min(r.SH, H, 'includenan');
        r.SF = min(r.SF, F, 'includenan');
    end
end

    function v = eventsOf(j)
        % The ends of run j, by their time.
        v = struct('kind', {}, 'name', {}, 'node', {}, 'T', {}, 't', {});
        for b = 1:numel(M.bearings)
            e = M.bearings(b);
            if strcmp(e.type, 'film')
                v(end + 1) = struct('kind', 'film', 'name', {e.name}, 'node', e.nw, 'T', T0(e.nw), 't', 0); %#ok<AGROW>
                continue
            end
            at = unique([e.ni, e.nw, e.no]);
            [warmest, node] = max(runs{j}(:, at), [], 2);
            node = at(node);                % the hottest place at each time, for the messages
            if strcmp(e.type, 'planet')     % rollers of bearing steel between pin and planet of gear steel
                [keep, h] = gbd.calc.special.hotSteel(x.brg_steel, x.brg_HRC, runs{j}(:, e.nw));
                [keep(:, 2), h(:, 2)] = gbd.calc.special.hotSteel(x.gear_steel, x.gear_HRC, max(runs{j}(:, [e.ni, e.no]), [], 2));
                keep = min(keep, [], 2, 'includenan');
                h = min(h, [], 2, 'includenan');
            else
                [keep, h] = gbd.calc.special.hotSteel(x.brg_steel, x.brg_HRC, warmest);
            end
            add('soft', e.name, node, h < SOFT);
            add('raceway', e.name, node, x.s0(b) * keep.^(2 + strcmp(e.type, 'ball')) <= 1);
            add('brg_range', e.name, node, isnan(h));
        end
        for b = 1:numel(E)
            add('play', E(b).name, M.bearings(E(b).k).nw, play{j}(:, b) <= 0);
        end
        for b = 1:numel(gap)
            add('backlash', gap(b).name, M.pairs(gap(b).k).g1, backlash{j}(:, b) <= 0);
        end
        for tooth = x.teeth
            [H, F, node, warmest] = hot(tooth, runs{j});
            add('tooth', tooth.name, node, min(H, F) <= 1 & H > 0);
            add('range', tooth.name, node, isnan(gbd.calc.special.hotSteel(x.gear_steel, x.gear_HRC, warmest)));
        end
        [~, order] = sort([v.t]);
        v = v(order);

        function add(kind, name, node, when)
            i = find(when, 1);
            if ~isempty(i)
                node = node(min(i, end));
                v(end + 1) = struct('kind', kind, 'name', {name}, 'node', node, 'T', runs{j}(i, node), 't', t(i) / 60);
            end
        end
    end

    function [H, F, node, T] = hot(q, T)
        % The safety factors of a tooth at the temperatures T, a row per time.
        p = M.pairs(q.pair);
        node = p.(['t' num2str(q.gear)]);
        T = T(:, node);
        keep = gbd.calc.special.hotSteel(x.gear_steel, x.gear_HRC, T);
        [H, F] = deal(q.SH * keep, q.SF * keep);
        [H(isnan(H)), F(isnan(F))] = deal(0);
    end

    function N = touching(N, h)
        % The network with the contacts of teeth, rollers and balls under a film of the coefficient h
        % [W/(m²·K)], Inf without one. Assumptions of the app: a third of the rollers carry the load,
        % which is across the shaft, but all balls, for theirs is along it; a ball touches a ring over a
        % fifth of its diameter; the rollers of the bearings on the shafts are half as thick as the
        % space between shaft and housing, as in gbd.therm.bodies.
        L = N.link;
        on = strcmp(L.coef, 'mesh_film') & L.A > 0;
        N.link.G(on) = 1 ./ (L.R(on) + 1 ./ (h * L.A(on) * 1e-6));
        for b = 1:numel(M.bearings)
            e = M.bearings(b);
            if strcmp(e.type, 'film') || ~(x.P(b) > 0 && x.n(b) > 0)
                continue
            end
            [Dw, Di, De] = deal((e.D_mm - e.d_mm) / 4, (3 * e.d_mm + e.D_mm) / 4, (e.d_mm + 3 * e.D_mm) / 4);
            if strcmp(e.type, 'planet')
                [Dw, Di, De] = deal(e.Dw_mm, e.Di_mm, e.De_mm);
            end
            dm = (Di + De) / 2;
            surface = sum(L.A((L.from == e.nw | L.to == e.nw) & isfinite(L.A)));    % of all rollers, mm²
            part = 1 / 3;
            if strcmp(e.type, 'ball')
                part = 1 / 5;
            end
            q = struct('count', 1, 'eps', 1, 'b', part * surface / (pi * Dw), ...
                'rho', NaN, 'F', x.P(b), 'v', 2 * pi * x.n(b) / 60 * dm * 1e-3 * (1 - (Dw / dm)^2) / 4, ...
                'k', steel.k, 'alpha', steel.k / (steel.rho * steel.cp));
            for side = [e.ni, e.no; 1 / Di, -1 / De]
                q.rho = 1 / (2 / Dw + 2 * side(2));     % the roller on the inner ring, in the outer one
                [R, A] = gbd.therm.meshContact(q, 1, 1);
                if A > 0
                    N = gbd.therm.addLink(N, N.id{e.nw}, N.id{side(1)}, 1 / (R + 1 / (h * A * 1e-6)), 'contact', 'mesh_film');
                    [N.link.R(numel(N.link.G), 1), N.link.A(numel(N.link.G), 1)] = deal(R, A);
                end
            end
        end
    end
end
