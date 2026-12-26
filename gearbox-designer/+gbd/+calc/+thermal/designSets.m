function sets = designSets(res)
%DESIGNSETS The input set of the temperature page from a design.
%   sets = gbd.calc.thermal.designSets(res) is one set, the whole gearbox of the design res,
%   with the fields
%     label_tr, label_en   its label with the arrangement
%     values               the inputs of gbd.calc.thermal.spec the design gives: the thermal
%                          network of gbd.therm.designNetwork as tables, with the losses at the
%                          maximum continuous power; oil and temperatures of the lubrication
%                          calculator; the power at take-off; the limits of the materials
%                          (gbd.prod.defaultGrade); the liners of the part plan
%     entry                the trace entry of the values that have one, by input id
%   What the design does not say, and what is taken in its place:
%     - the clearance class of the bearings: CN, the one a bearing without a suffix has;
%     - the fits: those the app proposes for the bearing seats, with rings of the class Normal
%       (gbd.calc.fits), the four-point bearing with the gap of gbd.cad.plan.ringGap;
%     - the tolerances of the teeth and of the centre distance: those of
%       gbd.calc.stack.designSets;
%     - a continuous mission: the torque in cruise is filled from the longest step of a
%       mission with steps (gbd.arch.cruiseTorque).
%   The sets of the last designs are kept, as several pages ask for them.
%   An empty result or a run without a design gives a 0x0 array with these fields.

sets = struct('label_tr', {}, 'label_en', {}, 'values', {}, 'entry', {});
A = gbd.arch.parts(res);
if isempty(A.arch)
    return
end
res = gbd.calc.shared.oneDesign(res);
now = {res.arch, res.R.best, res.R.in, res.params, gbd.size.oilOf(res), gbd.calc.shared.detailOf(res), ...
    gbd.size.linerHeat(res)};
sets = ownClasses(gbd.calc.shared.remember('thermal_sets', now, @() setsOf(res, A)), res);
end

function sets = setsOf(res, A)
% The set of a design with the clearances, the seats and the steels of the inputs.
if isfield(res.R, 'sized') && isfield(res.R.sized, 'running')
    res.R.sized.running = [];
end
[P, B] = gbd.calc.shared.designPlan(res);
flows = gbd.therm.oilFlows(res);
[~, info] = gbd.therm.designNetwork(res, B, struct('flows', flows));
Tref = round(info.T_loss, 1);
at = @(what, heat) gbd.therm.designNetwork(res, B, struct('flows', flows, 'T_loss', Tref, 'T_engine', 100, 'heat', heat, ...
    'lossOf', @(q) lossesOf(res, q, what)));
N = at('mesh', false);
Q = N.Q;
for what = {'load', 'fix', 'drag', 'wind', 'film'}
    q = at(what{1}, true);
    Q(1:numel(q.Q), end + 1) = q.Q; %#ok<AGROW> % the engine, the last node, has none
end
Q(:, 2) = sqrt(max(0, Q(:, 2).^2 - Q(:, 3).^2));     % the part of the load that follows the torque
id = N.id;
no = @(name) find(strcmp(id, name), 1);
top = 1;                                    % the take-off power over the continuous one
if isfield(res.params, 'P_MC_kW') && isfinite(res.params.P_MC_kW)
    top = res.R.in.P / (1000 * res.params.P_MC_kW);
end

% ---- the network
n = numel(id);
nodes = cell(n, 14);
D = gbd.calc.shared.remember('thermal_fixed', {res.arch, res.R.best, res.R.in, res.params, gbd.calc.shared.detailOf(res), ...
    gbd.size.linerHeat(res), id}, @() fixedOf(res, A, P, B, no, top));
X = D.place;
for k = 1:n
    [part, spot] = nameOf(id{k});
    box = nan(1, 5);
    f = regexprep(id{k}, '[.@]', '_');
    if isfield(X, f)
        box = round(X.(f), 2);
    end
    nodes(k, :) = [{part, spot, N.C(k)}, num2cell(Q(k, :)), num2cell(box)];
end
way = N.link.coef;
way(cellfun(@isempty, way)) = {'conduction'};
A_link = N.link.A;
A_link(strcmp(way, 'conduction')) = 0;
links = [num2cell([N.link.from, N.link.to]), way, num2cell([N.link.R, A_link])];
S = N.stream;
oilways = [num2cell([S.from, S.part, S.to, S.c, S.A]), S.split];

% ---- the gear pairs
cruise = 100 * top * gbd.arch.cruiseTorque(res);    % [] stays []
list = {
    'thermal_oil',  flows.oil,                                      ''
    'Ra_um',        gbd.size.oilOf(res).Ra_um,                      ''
    'Tin_C',        flows.T_feed,                                   ''
    'Tair_C',       flows.T_air,                                    ''
    'flow_pct',     100,                                            ''
    'margin',       flows.margin,                                   ''
    'top_pct',      100 * top,                                      'derived.torque'
    'cruise_pct',   cruise,                                         'derived.torque'
    'brg_class',    gbd.arch.brgRun(res.params).class,                                      ''
    'liner_mm',     D.liner,                                          ''
    'liner_pm',     D.tight,                                          ''
    'ring_held',    D.held,                                           ''
    'Tgear_C',      D.Tgear, ''
    'Tring_C',      D.Tring,                     ''
    'Tcase_C',      D.Tcase,                  ''
    'Tref_C',       Tref,                                           ''
    'nodes',        pageTable('nodes', nodes),                      'mass'
    'links',        pageTable('links', links),                      ''
    'oilways',      pageTable('oilways', oilways),                  ''
    'pairs',        pageTable('pairs', D.pairs),                      'derived.torque'
    'bearings',     pageTable('bearings', D.bearings),                'layout.bearings'
    'shafts',       pageTable('shafts', D.shafts),                    'layout.shafts'};
for id = gbd.calc.thermal.metals('names')
    list(end + 1, :) = {id{1}, strrep(gbd.mat.of(res.R.in, extractAfter(id{1}, 'mat_')), '-', '_'), ''}; %#ok<AGROW>
end
list(cellfun(@(x) isequaln(x, NaN), list(:, 2)), :) = [];   % no value: the page keeps its own
traced = ~cellfun(@isempty, list(:, 3));
label = gbd.calc.shared.say('thermal_set_label', A.arch);
sets = struct('label_tr', label{1}, 'label_en', label{2}, 'values', cell2struct(list(:, 2), list(:, 1), 1), ...
    'entry', cell2struct(list(traced, 3), list(traced, 1), 1));
end

function D = fixedOf(res, A, P, B, no, top)
% What does not change with the flow of the oil: the places of the nodes and the tables of the
% gear pairs, the bearings and the shafts. no gives the number of a node, top is the take-off
% power over the continuous one.
tol = gbd.calc.stack.designSets(res);
pairs = cell(numel(B.mesh), numel(pageTable('pairs')));
for k = 1:numel(B.mesh)
    m = A.meshes(k);
    g = B.gear(B.mesh(k).gears);
    if P.parts(strcmp({P.parts.id}, g(1).id)).gear.z ~= m.z1
        g = g([2 1]);                       % gear 1 is the smaller one, a small planet of a large sun
    end
    kind = 'external';
    if ~isempty(B.mesh(k).stage)
        kind = 'sun';
        if m.internal
            kind = 'ring';
        end
        carrier = B.planet(strcmp({B.planet.loss}, B.mesh(k).stage)).carrier;
        frame = no(carrier) * [1 1];
    else
        frame = wallsOf(B, B.gear(B.mesh(k).gears(1)), no);
    end
    da = arrayfun(@(x) P.parts(strcmp({P.parts.id}, x.id)).gear.da, g(1:2));
    v = tol(k).values;
    if isempty(v.Esns1_um)              % an engine whose tolerances nobody published
        [v.Esns1_um, v.Tsn1_um, v.Esns2_um, v.Tsn2_um, v.Aa_um] = deal(NaN);
    end
    f = m.f;
    pairs(k, :) = [{m.key, kind}, num2cell([no(g(1).body), no(g(2).body), no(g(1).teeth), no(g(2).teeth), frame, ...
        m.z1, m.z2, m.mn, m.alpha_n, m.beta, 0, 0, m.b, reshape(da, 1, []), m.T1 / top, m.n1, f.Kgam, ...
        v.Esns1_um, v.Tsn1_um, v.Esns2_um, v.Tsn2_um, v.Aa_um, v.Fr1_um, v.Fr2_um])];
end

% ---- the bearings
fits = gbd.calc.fits.designSets(res);
bearings = cell(0, numel(pageTable('bearings')));
run = gbd.arch.brgRun(res.params);          % the clearances and the accuracy the life counts with
for b = B.bearing
    p = P.parts(strcmp({P.parts.id}, b.part));
    d = p.bearing.d;
    type = 'roller';
    k = find(strcmp({A.bearings.key}, b.loss), 1);
    PC = NaN;
    if ~isempty(k)
        PC = fits(k).values.PC;
    end
    if endsWith(b.loss, 'QJ')
        type = 'ball';
        outer = -2e3 * gbd.cad.plan.ringGap('qj') + gbd.calc.fits.interference(b.D, 'outside', 'H11', run.accuracy);
    else
        hole = gbd.calc.fits.seat('outside', b.D, 'stationary', 'roller', PC).class;
        outer = gbd.calc.fits.interference(b.D, 'outside', hole, run.accuracy);
    end
    shaft = '';
    if ~isempty(k) && isfield(fits(k).values, 'shaft_class')
        shaft = fits(k).values.shaft_class;
    end
    s = B.shaft(strcmp({B.shaft.id}, extractBefore(b.seat, '@')));
    s = P.parts(strcmp({P.parts.id}, s.id));
    bore = s.params(strcmp({s.params.name}, 'd_i')).value;
    boss = no(['boss_' regexprep(b.id, '^brg_', '')]);
    bearings(end + 1, :) = [{b.id, type}, num2cell([no([b.id '.inner']), no([b.id '.roller']), no([b.id '.outer']), ...
        no(b.seat), boss, d, b.D, NaN, NaN, NaN, bore, b.D + 2 * gbd.cad.plan.bossWall(P.layout.cast, b.xy(1, :), b.z), b.touch.n, ...
        gbd.calc.fits.interference(d, 'bore', shaft, run.accuracy), ...
        outer, NaN, NaN, NaN, linerRound(P, b)])]; %#ok<AGROW>
end
for s = B.planet
    g = A.planetary(strcmp({A.planetary.key}, s.loss)).ref.brg;
    in = no(s.pin);
    body = no(['planet' s.tag '.body']);
    [type, roller, Dw, S0] = deal('planet', no([s.rollers '.roller']), 0, [NaN NaN]);
    if s.plain
        [type, roller, S0] = deal('film', in, 1000 * g.plain.psi * g.D_or * [1 1]);
    else
        Dw = g.D_w;
        if isfield(g, 'slice')              % ground to this clearance, no class of a catalogue
            S0 = g.slice.play_um;
        end
    end
    bearings(end + 1, :) = [{s.rollers, type}, num2cell([in, roller, body, in, body, g.d_pin, g.D_or, g.d_pin, g.D_or, ...
        Dw, 0, NaN, NaN, nan(1, 4), S0, nan(1, 4)])]; %#ok<AGROW>
end

% ---- the shafts between their fixed and their free bearing
shafts = cell(0, numel(pageTable('shafts')));
for s = B.shaft
    on = B.bearing(startsWith({B.bearing.seat}, [s.id '@']));
    ball = endsWith({on.loss}, 'QJ');
    if ~any(ball) || all(ball)
        continue
    end
    fixed = on(find(ball, 1));
    free = on(~ball);
    [L, k] = max(abs([free.z] - fixed.z));
    seatOf = @(b) no(['boss_' regexprep(b.id, '^brg_', '')]);
    shafts(end + 1, :) = [{s.id}, num2cell([L, no(free(k).seat), no(fixed.seat), seatOf(free(k)), seatOf(fixed)])]; %#ok<AGROW>
end

% ---- the rest
[liner, held] = deal(0, 'no');
tight = NaN;                                % thousandths of the diameter
for p = P.parts(strcmp({P.parts.kind}, 'liner'))
    v = cell2struct({p.params.value}, {p.params.name}, 2);
    liner = max(liner, v.t);
    if isfield(v, 'fit_lo')
        tight = min(tight, v.fit_lo / v.D_out);
    end
    held = 'yes';                           % the liners of the plan come with a stop
end
D = struct('place', gbd.therm.places(P, B), 'pairs', {pairs}, 'bearings', {bearings}, 'shafts', {shafts}, 'liner', liner, ...
    'tight', tight, 'held', held, 'Tgear', hottest(P.parts, {'gear', 'shaft', 'pin', 'carrier'}), ...
    'Tring', hottest(P.parts, {'ring'}), 'Tcase', hottest(P.parts, {'housing'}));
end

function v = linerRound(P, b)
% [wall in mm, least, most interference in µm] of the liner round the bearing b of the part plan P, wall 0
% where it stands in the housing itself. The wall begins at the outside of the ring, also where the ring is
% smaller than the one beside it, or behind the gap of a ring that stands free.
v = [0, NaN, NaN];
if ~isfield(P.layout, 'liners')
    return
end
for s = P.layout.liners
    p = P.parts(strcmp({P.parts.id}, s.part));
    L = p.params(strcmp({p.params.name}, 'L')).value;
    if any(arrayfun(@(q) norm(q.t(1:2) - b.xy(1, :)) < 1e-3 && b.z > q.t(3) && b.z < q.t(3) + L, p.instances))
        v = [(s.D_mm - b.D) / 2 - gbd.cad.plan.ringGap(regexprep(b.id, '.*_', '')), s.fit_um];
        return
    end
end
end

function sets = ownClasses(sets, res)
% The clearance of the bearings whose class, or whose ground clearance, is another one than
% that of the inputs, the interference of those with a tighter seat and the limit of those of
% another steel (gbd.size.running), written into the table.
t = sets(1).values.bearings;
for k = find(string(t.type) ~= "film").'
    own = gbd.size.runningOf(res, char(t.part(k)));
    if ~isempty(own) && ~strcmp(own.steel, 'normal')
        t.Tmax_C(k) = gbd.calc.bearing.steelLimit(own.steel);
    end
    if ~isempty(own) && t.type(k) == "planet"   % ground, no class
        [t.Slo_um(k), t.Shi_um(k)] = deal(own.S(2), t.Shi_um(k) + own.S(2) - t.Slo_um(k));
        continue
    end
    if ~isempty(own) && ~strcmp(own.class, own.from)
        kind = 'roller';
        if t.type(k) == "ball"
            kind = 'four_point';
        end
        S = gbd.therm.clearance(kind, t.d_mm(k), own.class);
        [t.Slo_um(k), t.Shi_um(k)] = deal(S(1), S(2));
    end
    if ~isempty(own) && ~strcmp(own.seat, own.seat_from)
        I = gbd.calc.fits.interference(t.d_mm(k), 'bore', own.seat, gbd.arch.brgRun(res.params).accuracy);
        [t.Ilo_um(k), t.Ihi_um(k)] = deal(I(1), I(2));
    end
end
sets(1).values.bearings = t;
end

function T = hottest(parts, kinds)
% The lowest of the highest temperatures the materials of the parts of these kinds allow [°C];
% NaN where the catalogue has none.
T = NaN;
for p = parts(ismember({parts.kind}, kinds))
    id = p.grade;
    if isempty(id)
        id = gbd.prod.defaultGrade(p);
    end
    if ~isempty(id)
        T = min(T, gbd.prod.grade(id).Tmax_C);
    end
end
end

function D = lossesOf(res, q, what)
% The losses at q with every part of another kind set to zero; 'fix' is the load on the
% bearings without any torque.
if strcmp(what, 'fix')
    q.f_T = 0;
    what = 'load';
end
D = gbd.calc.shared.remember('losses_of', {gbd.size.linerHeat(res), res.arch, res.R.best, res.R.in, res.params, ...
    gbd.size.oilOf(res), gbd.calc.shared.detailOf(res), q}, ...
    @() gbd.calc.efficiency.designLosses(res, q));
for k = 1:numel(D.items)
    t = D.items(k);
    film = strcmp(t.kind, 'extra') || strcmp(t.kind, 'bearing') && isnan(t.P0);
    P = [0 0];
    switch what
        case 'mesh'
            P(1) = t.P * strcmp(t.kind, 'mesh');
        case 'wind'
            P = [t.P, t.P0] * strcmp(t.kind, 'windage');
        case 'film'
            P = [t.P, NaN] * film;
        case 'load'
            if strcmp(t.kind, 'bearing') && ~film
                P(1) = t.P - t.P0;
            end
        case 'drag'
            if strcmp(t.kind, 'bearing') && ~film
                P = [t.P0, t.P0];
            end
    end
    [D.items(k).P, D.items(k).P0] = deal(P(1), P(2));
end
end

function f = wallsOf(B, g, no)
% The two walls that hold the shaft of the gear g: the nodes under its first and last roller.
shaft = g.id;
if ~g.cut
    shaft = extractBefore(g.seat, '@');
end
on = B.bearing(startsWith({B.bearing.seat}, [shaft '@']) & ~endsWith({B.bearing.loss}, 'QJ'));
[~, k] = sort([on.z]);
wall = @(b) no(B.boss(strcmp({B.boss.id}, ['boss_' regexprep(b.id, '^brg_', '')])).on);
f = [wall(on(k(1))), wall(on(k(end)))];
end

function [part, spot] = nameOf(id)
% The words of a node in the two columns of the page.
word = regexp(id, '^([a-z]\w*)([.@]?)(\w*)$', 'tokens', 'once');
[part, spot] = deal(word{1}, 'whole');
if startsWith(id, 'case.')
    part = strrep(id, '.', '_');
elseif startsWith(id, 'boss_')
    [part, spot] = deal(regexprep(id, '^boss_', 'brg_'), 'boss');
elseif strcmp(word{2}, '.')
    spot = word{3};
elseif strcmp(word{2}, '@')
    spot = word{3};
    if startsWith(spot, 'brg_')
        spot = ['under_' regexp(spot, '[a-z]+$', 'match', 'once')];
    elseif startsWith(spot, 'spline')
        spot = 'spline';
    elseif ~strcmp(spot, 'flange')
        spot = ['under_' regexprep(spot, '\d$', '')];
    end
end
end
