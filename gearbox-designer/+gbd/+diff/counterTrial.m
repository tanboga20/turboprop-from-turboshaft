function C = counterTrial(resA, resB)
%COUNTERTRIAL An old design under new conditions, and the new one under the old: the proof of a cause.
%   C = gbd.diff.counterTrial(resA, resB) takes two gbd.run results, the earlier a and the
%   later b. It keeps the gearbox of one run as it is, its teeth, modules, face widths,
%   planets, shafts and bearings, and computes every check of its trace again with the
%   torque, the speeds, the loads and the limits of the other run (the parts of
%   gbd.arch.parts through the functions the design was sized with). Nothing is searched
%   and nothing of the gearbox is changed. C has the fields
%     forward   the design of a in the conditions of b
%     back      the design of b in the conditions of a
%     own       the design of a in its own conditions, whose values are those of its trace
%     alone     1xK struct array, one per input of the user that differs: id, and trial, the
%               design of a with that input alone changed
%     found     what the search of b found of the architecture it shows: n, its valid designs,
%               all (false where some were left out as too heavy, so there are more), and the
%               lightest of them: mass, ratio_err and hunt; [] when b does not hold them
%     searched  [a b], the mass of the design of each run in its search [kg], before its
%               temperatures were taken into account (gbd.size.settle). The masses of found and of twin are those
%               of a search too, so they compare with this one and not with the final mass
%   A trial is a struct with the fields
%     ok        false when there is no design to try or the conditions are incomplete (the
%               others are then empty)
%     arch      the architecture of the design
%     checks    1xK struct array, the checks about the design in the order of its trace:
%               step, name, value, op, limit, unit, margin, about, pass (gbd.diff.margins)
%     failed    indices of the checks that do not hold, the furthest from its limit first
%     ratio     struct with i (of the design), target, err (relative) and tol, and ok
%     rules     1xK struct array of what the conditions ask of a design besides its checks:
%               id ('planet_counts', 'm_min_mm', 'face_width_ratio', 'stage1_tooth', 'planet_bearing',
%               'planet_rim_m', 'ring_rim_m', 'web_ratio', 'offset_min_mm', 'span_stage_mm',
%               'span_prop_mm'), ok, has (of the design)
%               and wants (of the conditions)
%     passes    the design meets every check, the ratio and the rules
%     other     1xK struct array, one per planetary stage whose planet bearing is of the other
%               kind: step (the stage), ok (a bearing of the kind asked for passes at its teeth
%               and module) and, when not, the check nearest to passing: name, value, op,
%               limit, unit
%     mass      its total mass [kg]
%     twin      what the search of the other run made of the same teeth: state ('found';
%               'none' when no module gave a valid design; 'unknown' when the run does not
%               hold its designs, left some out as too heavy or did not search this
%               architecture), mass, ratio_err, hunt and m, the modules of its stages
%               (only of forward and back)
%   The loads of a gear train grow in proportion to its input torque, which the trial uses,
%   and its limit loads with the overload factor of the conditions; the loads of the propeller
%   come from the inputs as in the sizing. The distances between its bearings are those the
%   gearbox was built with. The planet bearing is
%   tried as the design has it, rollers or a plain bearing of its diameter; where the
%   conditions ask for the other kind the rule planet_bearing fails, the bearing's checks are
%   left out, and other tells what the asked kind does at the same teeth and module.

[Ga, Gb] = deal(gbd.diff.digest(resA), gbd.diff.digest(resB));
C = struct('forward', trial(resA, Ga, resB.params), 'back', trial(resB, Gb, resA.params), ...
    'own', trial(resA, Ga, resA.params), ...
    'alone', reshape(struct('id', {}, 'trial', {}), 1, 0), 'found', foundBy(resB), ...
    'searched', [searchMass(resA), searchMass(resB)]);
C.forward.twin = twinOf(resA, resB, C.forward.ok);
C.back.twin = twinOf(resB, resA, C.back.ok);
if ~C.forward.ok
    return
end
for d = gbd.params.definitions()
    if strcmp(d.kind, 'derived') || isequaln(resA.params.(d.id), resB.params.(d.id)) || isempty(resB.params.(d.id))
        continue
    end
    S = resA.params;
    S.(d.id) = resB.params.(d.id);
    C.alone(end + 1) = struct('id', d.id, 'trial', trial(resA, Ga, gbd.params.derive(S)));
end
end

% ---------------------------------------------------------------- one design in one condition

function t = trial(res, G, S)
% The design of res, whose digest is G, in the conditions of the parameter values S.
t = struct('ok', false, 'arch', '', 'checks', [], 'failed', [], 'ratio', [], 'rules', [], 'passes', false, ...
    'other', reshape(struct('step', {}, 'ok', {}, 'name', {}, 'value', {}, 'op', {}, 'limit', {}, 'unit', {}), 1, 0), ...
    'mass', NaN, 'twin', []);
P = gbd.arch.parts(res);
if isempty(P.arch) || ~complete(S)
    return
end
L = res.R.best;
[in, k] = conditions(res, S);
wanted = {'roller', 'plain'};
wanted = wanted{1 + gbd.arch.stage.isPlain(S)};
P = gbd.arch.parts(struct('ok', true, 'arch', res.arch, 'R', struct('best', L, 'in', in)));
now = containers.Map();                     % step|name -> [value limit]
gears(now, P, k);
t.other = planets(now, P, k, wanted, t.other);
shafts(now, P, k, L, in);
bearings(now, P, k);

c = G.checks(strcmp({G.checks.about}, 'design'));
sizes(now, c(strcmp({c.step}, 'layout.sizes')), P, k, L, in, S, res.arch);
keep = true(1, numel(c));
for j = 1:numel(c)
    id = [c(j).step '|' c(j).name];
    if strcmp(id, 'layout.offset|e')
        c(j).limit = S.offset_min_mm;       % the places of the gears do not move
        keep(j) = ~isnan(S.offset_min_mm);
    elseif isKey(now, id)
        x = now(id);
        [c(j).value, c(j).limit] = deal(x(1), x(2));
        keep(j) = ~isnan(x(1));             % the bearing of the other kind: not tried
        if strcmp(c(j).name, 'n_f,prop') && strcmp(S.onep_mode, 'left_out')
            keep(j) = false;                % its load is not all there (gbd.diff.digest)
        end
    end
end
c = gbd.diff.margins(c(keep));
[t.ok, t.arch, t.checks, t.mass] = deal(true, res.arch, c, gbd.arch.massOf(L));
below = find(~[c.pass]);
[~, order] = sort([c(below).margin]);
t.failed = below(order);
err = abs(L.key.ratio / in.i_target - 1);
t.ratio = struct('i', L.key.ratio, 'target', in.i_target, 'err', err, 'tol', in.i_tol, 'ok', err <= in.i_tol);
ch = gbd.arch.choice(res, L, 'mass');
t.rules = rulesOf(P, L, S, wanted, [ch.stage.psi]);
t.passes = isempty(below) && t.ratio.ok && all([t.rules.ok]);
end

function tf = complete(S)
% The parameters give every value the sizing reads: what is entered, or what a run takes in
% place of a value that is not given (K_use, thrust_use_N, ...; gbd.params.definitions).
tf = false;
if isempty(S.gear_steel)
    return
end
try
    in = gbd.arch.baseInputs(S);
catch                                       % a blank input: no run either
    return
end
need = {'T_PT', 'n_PT', 'n_prop', 'i_target', 'T_prop', 'K_over', 'overspeed', 'n_cont_max', 'mission', ...
    'thrust_spectrum', 'M_1P', 'M_gyro', 'nz_gyro', 'm_prop', 'Ip_prop', 'thrust', 'L10_req', 'SH_min', 'SF_min', ...
    'N_list', 'Kgam', 'prop_overhang'};
tf = all(cellfun(@(f) ~isempty(in.(f)) && all(isfinite(in.(f)), 'all'), need));
end

function [in, k] = conditions(res, S)
% The sizing inputs of the conditions S for the design of res, whose own helix angle,
% bearing spans, planet counts and materials they keep, and k, the torque and the speed of the input shaft against
% those the design was sized at.
old = res.R.in;
in = gbd.arch.baseInputs(gbd.mat.keep(S, res));
[in.N_list, in.Kgam] = gbd.arch.stage.loadSharing(S);
for f = {'beta1', 'span1_extra', 'prop_span'}
    in.(f{1}) = old.(f{1});
end
k = struct('T', in.T_PT / old.T_PT, 'n', in.n_PT / old.n_PT);
end

% ---------------------------------------------------------------- the checks again

function gears(now, P, k)
% The parallel stages: rated and static, and the pitch line speed.
for m = reshape(P.meshes, 1, [])
    if ~isempty(m.tag)
        continue                            % a planetary stage
    end
    g = m.ref.g;
    life = gbd.arch.stage.gearLife(m.in, k.n * m.life.rate, m.life.steel);
    r = iso6336_lite(g, k.T * m.T1, k.n * m.n1, gbd.arch.stage.lifeFactors(m.f, life, [1 2]));
    x = gbd.calc.shared.sizeFactor(g.mn);
    [r.S_F1, r.S_F2] = deal(r.S_F1 * x, r.S_F2 * x);
    rs = iso6336_lite(g, m.K_st * k.T * m.T1, k.n * m.n1, m.f_st);
    first = 0;
    if strcmp(P.arch, 'M3') && strcmp(m.key, 'stage2')
        first = 2;                          % its gears are the third and the fourth
    end
    for x = {r, rs; '', ',st'}
        put(now, m.entry, ['S_H' x{2}], x{1}.S_H, m.SH_min);
        put(now, m.entry, sprintf('S_F,%d%s', first + 1, x{2}), x{1}.S_F1, m.SF_min);
        put(now, m.entry, sprintf('S_F,%d%s', first + 2, x{2}), x{1}.S_F2, m.SF_min);
    end
    put(now, m.entry, ['v_' m.key(end)], r.v, m.v_max);
end
end

function other = planets(now, P, k, wanted, other)
% The planetary stages and their planet bearings; other gains a row for each stage whose
% bearing is not of the kind wanted.
for p = reshape(P.planetary, 1, [])
    [Ts, ns] = deal(k.T * p.Ts, k.n * p.ns);
    s = gbd.arch.stage.planetStage(p.zs, p.zp, p.zr, p.N, p.m, p.b, Ts, ns, p.in);
    v_max = P.meshes(strcmp({P.meshes.key}, [p.key '_sp'])).v_max;
    for c = reshape(gbd.arch.entries.planetaryChecks(s, p.in, v_max), 1, [])
        put(now, p.entry, c.quantity, c.value, c.limit);
    end
    [tag, slow] = deal('', 1);
    if strcmp(P.arch, 'M2')                 % its two stages number their bearings
        tag = [',' p.key(end)];
        if strcmp(p.key, 'stage2')          % sized once for every first stage it may follow:
            slow = (1 - p.in.i_tol) / (1 + p.in.i_tol);     % its lowest speed (sizingPoint)
        end
    end
    if strcmp(p.bearing, 'plain')
        rows = plainRows(p, s, Ts, slow);
    else
        rows = {'L_10,mis', s.brg.L10_mission, '>=', gbd.arch.stage.leastL10(p.in); 's_0', s.brg.s0, '>=', p.in.s0_min};
        if isfield(p.in, 'roller')
            t = struct('zs', p.zs, 'zp', p.zp, 'zr', p.zr, 'N', p.N);
            rows(end + 1, :) = {'L_nm', gbd.arch.stage.rollerLife(s, t, p.in).brg.L_nm, '>=', p.in.L10_req};
        end
    end
    same = strcmp(p.bearing, wanted);
    for j = 1:size(rows, 1)
        value = rows{j, 2};
        if ~same
            value = NaN;
        end
        put(now, 'layout.bearings', [rows{j, 1} tag], value, rows{j, 4});
    end
    if ~same
        in = p.in;
        in.modules = p.m;
        set = struct('zs', p.zs, 'zp', p.zp, 'zr', p.zr, 'N', p.N, ...
            'gap', (p.zs + p.zp) * sin(pi / p.N) - (p.zp + 2));
        [s, why] = gbd.arch.stage.planetarySize(set, Ts, ns, in, slow * ns);
        r = struct('name', '', 'value', NaN, 'op', '', 'limit', NaN, 'unit', '');
        if isempty(s)
            r = why.reading;
        end
        other(end + 1) = struct('step', p.entry, 'ok', ~isempty(s), 'name', r.name, 'value', r.value, ...
            'op', r.op, 'limit', r.limit, 'unit', r.unit); %#ok<AGROW>
    end
end
end

function rows = plainRows(p, s, Ts, slow)
% The checks of the plain planet bearing of part p at the loads of its stage s, as
% gbd.arch.stage.plainPlanetarySize finds them for its diameter, from the share slow of its
% speed on.
[in, D, B] = deal(p.in, p.ref.brg.D_or, p.ref.brg.L_w);
F_gear = 2 * 2000 * Ts / p.N * p.Kgam / s.ds;
mass = in.rho_steel * pi / 4 * (s.dp^2 - D^2) * p.b;
F_c = mass * (s.ds + s.dp) / 2 / 1000 * (2 * pi * s.n_c / 60)^2;
opt = gbd.arch.stage.plainStates(gbd.arch.stage.plainOptions(in), F_gear, F_c, s.n_p_rel, D, in, slow);
x = gbd.arch.stage.plainPlanet(D, B, hypot(F_gear, F_c), s.n_p_rel, opt);
rows = x.checks;
end

function shafts(now, P, k, L, in)
% The shafts: fatigue, yield and failure at limit load, and the bending critical speed.
% parts, given the inputs of the conditions, has the torques, the propeller's loads and the
% limits of the conditions, and the limit loads of the gears already at their overload
% factor (K_over times the stored rated ones); what is left is that the loads of the gears
% follow the input torque.
for x = reshape(P.shafts, 1, [])
    T = [x.T, x.M_alt, x.F_a, x.T_lim, x.M_lim, x.F_a_lim];
    n_lim = x.ref.n_lim;
    if strcmp(x.key, 'prop')
        [T(2), T(3), T(5), T(6)] = propLoads(L.prop, k, in);
    else
        T([2 3 5 6]) = k.T * T([2 3 5 6]);
        n_lim = k.n * n_lim;
    end
    sh = shaft_check(x.d_o, x.d_i, T(1), T(2), T(3), T(4), T(5), T(6), in);
    for c = reshape(gbd.arch.entries.openChecks(gbd.arch.entries.shaftChecks(x.tag, sh, in), in), 1, [])
        put(now, 'layout.shafts', c.quantity, c.value, c.limit);
    end
    n_cr = critical_speed(x.crit.model, x.d_o, x.d_i, x.crit.L, x.crit.m_d, x.crit.a, in);
    put(now, 'layout.critical', ['n_crit,' x.tag], n_cr, n_lim);
end
end

function [M_alt, F_a, M_lim, F_lim] = propLoads(p, k, in)
% The bending moments and axial forces of the propeller shaft, with those of the gear it
% may carry (gbd.arch.layout.propShaft, gearPropShaft).
[M_alt, M_lim] = gbd.arch.layout.propMoments(in);
[F_a, F_lim] = deal(in.thrust);
if isfield(p, 'gear')
    M = k.T * hypot(p.gear.M1, p.gear.M2);
    M_alt = max(M + M_alt / 2, M_alt);
    M_lim = max(in.K_over * M + M_lim / 2, M_lim);
    F_a = in.thrust + k.T * p.gear.Fa;
    F_lim = in.thrust + in.K_over * k.T * p.gear.Fa;
end
end

function bearings(now, P, k)
% The speed number of the main bearings, one per shaft: the bearings of a shaft share it.
for b = reshape(P.bearings, 1, [])
    x = P.shafts(cellfun(@(key) startsWith(b.key, [key '_']), {P.shafts.key}));
    n = b.n;
    if ~strcmp(x.key, 'prop')
        n = k.n * n;
    end
    put(now, 'layout.bearings', ['DN_' x.tag], b.d * n * b.in.overspeed, b.in.DN_max);
end
end

function sizes(now, c, P, k, L, in, S, arch)
% The conditions beside the strength for which the app gave the shafts their final sizes, c, the
% checks of the step layout.sizes, judged as gbd.size.shafts does: the deflection at the gear, the
% tilt in the bearings, the torsion below the teeth of the spline and the torsional vibration.
lim = gbd.size.limits();
for j = 1:numel(c)
    if strcmp(c(j).name, 'u_a')
        put(now, c(j).step, c(j).name, vibration(L, in, S, arch), 100);
        continue
    end
    q = strsplit(c(j).name, '_');
    x = P.shafts(strcmp({P.shafts.tag}, q{2}));
    switch q{1}
        case 'y'
            D = gbd.calc.shaft.deflection(x.crit.model, x.d_o, x.d_i, x.crit.L, k.T * x.F_r, x.crit.x, x.crit.a, ...
                in.shaft_E);
            put(now, c(j).step, c(j).name, D.y_load, lim.deflection);
        case 'ψ'
            [B, f] = deal(P.bearings, k.T);
            if strcmp(x.key, 'prop')        % the loads of the propeller are those of the conditions
                [B, f] = deal(propBearings(L, k, in, arch), 1);
            end
            B = B(startsWith({B.key}, [x.key '_']) & strcmp({B.type}, 'roller'));
            put(now, c(j).step, c(j).name, 1000 * f * max([0, B.psi]) + gbd.arch.brgRun(S).tilt_mrad, lim.tilt);
        case 'τ'
            t = gbd.cad.plan.plainSpline(x.T_lim, x.d_o, x.d_i, in.shaft_sy);
            put(now, c(j).step, c(j).name, 16e3 * x.T_lim * t.D_i / (pi * (t.D_i^4 - x.d_i^4)), t.tau_all);
    end
end
end

function B = propBearings(L, k, in, arch)
% The bearings with the loads of the gear on the propeller shaft, where it carries one, at the
% torque of the conditions.
if isfield(L.prop, 'gear')
    for f = {'R1', 'R2', 'Fa'}
        L.prop.gear.(f{1}) = k.T * L.prop.gear.(f{1});
    end
end
B = gbd.arch.parts(struct('ok', true, 'arch', arch, 'R', struct('best', L, 'in', in))).bearings;
end

function share = vibration(L, in, S, arch)
% The largest share of a fatigue strength that the torsional vibration of the drive train takes
% [%], NaN where the data for it are missing.
share = NaN;
set = gbd.calc.torsion.designSets(struct('ok', true, 'params', S, 'arch', arch, 'R', struct('best', L, 'in', in)));
if isempty(set)
    return
end
x = gbd.calc.defaults(gbd.calc.torsion.spec());
for f = fieldnames(set.values)'
    x.(f{1}) = set.values.(f{1});
end
chain = gbd.calc.torsion.readChain(x.rotors, x.links);
if ~isempty(chain.model)
    share = gbd.calc.torsion.vibration(chain.model, chain.links, x, 1).share;
end
end

function put(now, step, name, value, limit)
now([step '|' name]) = [value, limit]; %#ok<NASGU> a handle: the caller reads it
end

% ---------------------------------------------------------------- the rules besides the checks

function R = rulesOf(P, L, S, wanted, psi)
% What the conditions ask of the design besides its checks and its ratio; psi are the face
% width ratios of its stages.
R = reshape(struct('id', {}, 'ok', {}, 'has', {}, 'wants', {}), 1, 0);
modules = [P.meshes.mn];
R(end + 1) = rule('m_min_mm', min(modules) >= S.m_min_mm, min(modules), S.m_min_mm);
[wants, free] = gbd.arch.stage.widths(S);
if free                                     % the conditions leave the ratio to the search
    R(end + 1) = rule('face_width_ratio', true, psi(1), NaN);
else
    [far, at] = max(abs(psi - wants));
    R(end + 1) = rule('face_width_ratio', far < 1e-9, psi(at), wants);
end
if ~isempty(P.planetary)
    N = [P.planetary.N];
    R(end + 1) = rule('planet_counts', all(ismember(N, S.planet_counts)), unique(N), S.planet_counts);
    has = P.planetary(1).bearing;
    R(end + 1) = rule('planet_bearing', strcmp(has, wanted), has, wanted);
end
R = [R, bodyRules(P, S)];
if strcmp(P.arch, 'M1')
    teeth = {'helical', 'spur'};
    has = teeth{1 + (P.meshes(1).beta == 0)};
    R(end + 1) = rule('stage1_tooth', strcmp(has, S.stage1_tooth), has, S.stage1_tooth);
end
for x = {'span_stage_mm', 'span1_extra'; 'span_prop_mm', 'prop_span'}'
    if strcmp(x{1}, 'span_stage_mm') && ~any(strcmp(P.arch, {'M0', 'M1', 'M3'}))
        continue                            % no shaft between two bearings carries a gear
    end
    [has, wants] = deal(P.shafts(1).in.(x{2}), S.(x{1}));
    R(end + 1) = rule(x{1}, isnan(wants) || abs(has - wants) < 1e-9 * has, has, wants); %#ok<AGROW>
end
if ~isnan(L.key.offset)
    R(end + 1) = rule('offset_min_mm', isnan(S.offset_min_mm) || L.key.offset >= S.offset_min_mm, L.key.offset, ...
        S.offset_min_mm);
end
end

function R = bodyRules(P, S)
% The rims and the web of the gears: what the design has against what the conditions ask for, the
% thickness of the app where they leave it open.
R = reshape(struct('id', {}, 'ok', {}, 'has', {}, 'wants', {}), 1, 0);
in = P.shafts(1).in;
for x = {'planet_rim_m', 'rim', rgb_inputs().rim; 'ring_rim_m', 'ring_rim', 3.5; ...
        'web_ratio', 'web_ratio', gbd.cad.rule('web_ratio')}'
    if ~strcmp(x{1}, 'web_ratio') && isempty(P.planetary)
        continue
    end
    [has, wants] = deal(x{3});
    if isfield(in, x{2})
        has = in.(x{2});
    end
    if isfield(S, x{1}) && ~isnan(S.(x{1}))
        wants = S.(x{1});
    end
    R(end + 1) = rule(x{1}, abs(has - wants) < 1e-9, has, wants); %#ok<AGROW>
end
end

function r = rule(id, ok, has, wants)
r = struct('id', id, 'ok', ok, 'has', has, 'wants', wants);
end

% ---------------------------------------------------------------- the same teeth in the other search

function t = twinOf(res, other, ok)
% What the search of the run other made of the teeth of the design of res: from its designs,
% or from the table gbd.diff.keep left in their place.
t = struct('state', 'unknown', 'mass', NaN, 'ratio_err', NaN, 'hunt', false, 'm', []);
if ~ok
    return
end
c = other.candidates(strcmp({other.candidates.code}, res.arch));
if isempty(c) || isempty(c(1).R)
    return
end
R = c(1).R;
own = gbd.diff.teethOf(res.R.best);
if ~isfield(R, 'teeth')
    if isempty(R.designs)
        return
    end
    at = arrayfun(@(L) isequal(gbd.diff.teethOf(L), own), R.designs);
    R.designs = R.designs(at);              % these teeth, once for each module and width tried
    R = gbd.diff.keep(struct('R', R)).R;
end
T = [];
if isfield(R, 'teeth')
    T = R.teeth;
end
at = [];
if ~isempty(T) && size(T.z, 2) == numel(own)
    at = find(all(T.z == own, 2));
    [~, k] = min(T.mass(at));               % the lightest of them
    at = at(k);
end
if ~isempty(at)
    t = struct('state', 'found', 'mass', T.mass(at), 'ratio_err', T.ratio_err(at), 'hunt', T.hunt(at), ...
        'm', T.m(at, :));
elseif all([R.n_pruned] == 0)
    t.state = 'none';
end
end

function m = searchMass(res)
% The mass the design of res had when its search chose it [kg].
m = NaN;
if ~res.ok
    return
end
m = gbd.arch.massOf(res.R.best);
if isfield(res.R, 'sized') && isfield(res.R.sized, 'searched')
    m = res.R.sized.searched;               % before its temperatures (gbd.size.settle)
end
end

function f = foundBy(res)
% The valid designs of the architecture res shows: how many, and the lightest.
f = [];
if ~res.ok
    return
end
R = gbd.diff.keep(struct('R', res.R)).R;
if ~isfield(R, 'teeth') || isempty(R.teeth.mass)
    return
end
T = R.teeth;
[~, at] = min(T.mass);
f = struct('n', numel(T.mass), 'all', all([R.n_pruned] == 0), 'mass', T.mass(at), 'ratio_err', T.ratio_err(at), ...
    'hunt', T.hunt(at));
end
