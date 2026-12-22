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
%   A trial is a struct with the fields
%     ok        false when there is no design to try or the conditions are incomplete (the
%               others are then empty)
%     arch      the architecture of the design
%     checks    1xK struct array, the checks about the design in the order of its trace:
%               step, name, value, op, limit, unit, margin, about (gbd.diff.margins)
%     failed    indices of the checks below their limit, the furthest from it first
%     ratio     struct with i (of the design), target, err (relative) and tol, and ok
%     rules     1xK struct array of what the conditions ask of a design besides its checks:
%               id ('planet_counts', 'm_min_mm', 'stage1_tooth', 'planet_bearing',
%               'offset_min_mm'), ok, has (of the design) and wants (of the conditions)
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
%   The loads of a gear train grow in proportion to its input torque, which the trial uses;
%   the loads of the propeller come from the inputs as in the sizing. The planet bearing is
%   tried as the design has it, rollers or a plain bearing of its diameter; where the
%   conditions ask for the other kind the rule planet_bearing fails, the bearing's checks are
%   left out, and other tells what the asked kind does at the same teeth and module.

[Ga, Gb] = deal(gbd.diff.digest(resA), gbd.diff.digest(resB));
C = struct('forward', trial(resA, Ga, resB.params), 'back', trial(resB, Gb, resA.params), ...
    'own', trial(resA, Ga, resA.params), ...
    'alone', reshape(struct('id', {}, 'trial', {}), 1, 0));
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
    end
end
c = gbd.diff.margins(c(keep));
[t.ok, t.arch, t.checks, t.mass] = deal(true, res.arch, c, L.key.mass);
below = find([c.margin] < 1);
[~, order] = sort([c(below).margin]);
t.failed = below(order);
err = abs(L.key.ratio / in.i_target - 1);
t.ratio = struct('i', L.key.ratio, 'target', in.i_target, 'err', err, 'tol', in.i_tol, 'ok', err <= in.i_tol);
t.rules = rulesOf(P, L, S, wanted);
t.passes = isempty(below) && t.ratio.ok && all([t.rules.ok]);
end

function tf = complete(S)
% The parameters hold every value the sizing reads.
need = {'T_design_Nm', 'n_out_rpm', 'n_prop_rpm', 'K_transient', 'M_gyro_Nm', 'prop_mass_kg', 'prop_Ip_kgm2', ...
    'thrust_N', 'L10_req_h', 'SH_min', 'SF_min'};
tf = all(isfield(S, need)) && all(cellfun(@(f) isscalar(S.(f)) && isfinite(S.(f)), need)) && ~isempty(S.gear_steel);
end

function [in, k] = conditions(res, S)
% The legacy-form inputs of the conditions S for the design of res, whose own helix angle
% and planet counts they keep, and k, the torque and the speed of the input shaft against
% those the design was sized at.
old = res.R.in;
in = gbd.arch.baseInputs(S);
base = rgb_inputs();
[in.N_list, in.Kgam] = deal(base.N_list, base.Kgam);
in.beta1 = old.beta1;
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
    r = iso6336_lite(g, k.T * m.T1, k.n * m.n1, m.f);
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
    s = planet_stage(p.zs, p.zp, p.zr, p.N, p.m, p.b, Ts, ns, p.in);
    v_max = P.meshes(strcmp({P.meshes.key}, [p.key '_sp'])).v_max;
    for c = reshape(gbd.arch.entries.planetaryChecks(s, p.in, v_max), 1, [])
        put(now, p.entry, c.quantity, c.value, c.limit);
    end
    tag = '';
    if strcmp(P.arch, 'M2')                 % its two stages number their bearings
        tag = [',' p.key(end)];
    end
    if strcmp(p.bearing, 'plain')
        rows = plainRows(p, s, Ts);
    else
        rows = {'L_10,mis', s.brg.L10_mission, '>=', p.in.L10_req; 's_0', s.brg.s0, '>=', p.in.s0_min};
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
        [s, why] = gbd.arch.stage.planetarySize(set, Ts, ns, in);
        r = struct('name', '', 'value', NaN, 'op', '', 'limit', NaN, 'unit', '');
        if isempty(s)
            r = why.reading;
        end
        other(end + 1) = struct('step', p.entry, 'ok', ~isempty(s), 'name', r.name, 'value', r.value, ...
            'op', r.op, 'limit', r.limit, 'unit', r.unit); %#ok<AGROW>
    end
end
end

function rows = plainRows(p, s, Ts)
% The checks of the plain planet bearing of part p at the loads of its stage s, as
% gbd.arch.stage.plainPlanetarySize finds them for its diameter.
[in, D, B] = deal(p.in, p.ref.brg.D_or, p.ref.brg.L_w);
F_gear = 2 * 2000 * Ts / p.N * p.Kgam / s.ds;
mass = in.rho_steel * pi / 4 * (s.dp^2 - D^2) * p.b;
F_c = mass * (s.ds + s.dp) / 2 / 1000 * (2 * pi * s.n_c / 60)^2;
opt = gbd.arch.stage.plainOptions(in);
opt.F_st = hypot(in.K_over * F_gear, [1 in.overspeed^2] * F_c);
opt.n_st = [1 in.overspeed] * s.n_p_rel;
x = gbd.arch.stage.plainPlanet(D, B, hypot(F_gear, F_c), s.n_p_rel, opt);
rows = x.checks;
end

function shafts(now, P, k, L, in)
% The shafts: fatigue, yield and failure at limit load, and the bending critical speed.
% parts gives the torques, the propeller's loads and the limits of the conditions; the
% loads of the gears follow the input torque.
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
    for c = reshape(gbd.arch.entries.shaftChecks(x.tag, sh, in), 1, [])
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

function put(now, step, name, value, limit)
now([step '|' name]) = [value, limit]; %#ok<NASGU> a handle: the caller reads it
end

% ---------------------------------------------------------------- the rules besides the checks

function R = rulesOf(P, L, S, wanted)
% What the conditions ask of the design besides its checks and its ratio.
R = reshape(struct('id', {}, 'ok', {}, 'has', {}, 'wants', {}), 1, 0);
modules = [P.meshes.mn];
R(end + 1) = rule('m_min_mm', min(modules) >= S.m_min_mm, min(modules), S.m_min_mm);
if ~isempty(P.planetary)
    N = [P.planetary.N];
    R(end + 1) = rule('planet_counts', all(ismember(N, S.planet_counts)), unique(N), S.planet_counts);
    has = P.planetary(1).bearing;
    R(end + 1) = rule('planet_bearing', strcmp(has, wanted), has, wanted);
end
if strcmp(P.arch, 'M1')
    teeth = {'helical', 'spur'};
    has = teeth{1 + (P.meshes(1).beta == 0)};
    R(end + 1) = rule('stage1_tooth', strcmp(has, S.stage1_tooth), has, S.stage1_tooth);
end
if ~isnan(L.key.offset)
    R(end + 1) = rule('offset_min_mm', isnan(S.offset_min_mm) || L.key.offset >= S.offset_min_mm, L.key.offset, ...
        S.offset_min_mm);
end
end

function r = rule(id, ok, has, wants)
r = struct('id', id, 'ok', ok, 'has', has, 'wants', wants);
end

% ---------------------------------------------------------------- the same teeth in the other search

function t = twinOf(res, other, ok)
% What the search of the run other made of the teeth of the design of res.
t = struct('state', 'unknown', 'mass', NaN, 'ratio_err', NaN, 'hunt', false, 'm', []);
if ~ok
    return
end
c = other.candidates(strcmp({other.candidates.code}, res.arch));
if isempty(c) || isempty(c(1).R) || isempty(c(1).R.designs)
    return
end
D = c(1).R.designs;
own = teethOf(res.R.best);
at = find(arrayfun(@(L) isequal(teethOf(L), own), D), 1);
if ~isempty(at)
    L = D(at);
    P = gbd.arch.parts(struct('ok', true, 'arch', res.arch, 'R', struct('best', L, 'in', c(1).R.in)));
    m = P.meshes(~strcmp({P.meshes.tag}, 'pr'));
    t = struct('state', 'found', 'mass', L.key.mass, 'ratio_err', L.key.ratio_err, 'hunt', logical(L.key.hunt), ...
        'm', [m.mn]);
elseif all([c(1).R.n_pruned] == 0)
    t.state = 'none';
end
end

function z = teethOf(L)
% The tooth and planet counts of a design as one row.
z = [];
for f = {'t', 't1', 't2'}
    if isfield(L, f{1})
        t = L.(f{1});
        for g = {'z1', 'z2', 'z3', 'z4', 'zs', 'zp', 'zr', 'N'}
            if isfield(t, g{1})
                z(end + 1) = t.(g{1}); %#ok<AGROW>
            end
        end
    end
end
end
