function W = designWarnings(res)
%DESIGNWARNINGS The warnings of a design result, as the Design result page lists them.
%   W = gbd.report.designWarnings(res) is the warning list of the gbd.run result res
%   in the form of a calculator's warnings (gbd.calc.warn: code, field, severity,
%   msg_tr/en, action_tr/en), errors first, then warnings, then information:
%     run_failed     error, no field: a run without a design; the message is the run's
%     cs23_mtow      warning, field MTOW_kg, when MTOW_kg is above 8,618 kg and the
%                    gyroscopic manoeuvre is still that of CS 23 (gbd.lib.beyondCs23): the
%                    sentence of gbd.lib.dataNotice on it, and the action to enter the rates
%                    and the load factor of the aircraft's own certification basis
%     bearing_speed  warning, no field, one per main bearing of the design
%                    (gbd.arch.parts) for which no standard bearing is enough at its speed
%                    with the overspeed factor, n k_os, as the Bearing tool judges it
%                    (gbd.calc.bearing.choose; a roller is a cylindrical roller bearing, a
%                    QJ a four-point contact ball bearing). It names the aircraft bearing to
%                    order with its cage, or the size to ask a maker for, or says that no
%                    cage lasts at this speed. A warning, not information: the design stands,
%                    but the bearing has to be ordered, and a standard one would fail
%     bearing_capacity  warning, no field, one per main bearing of the design for which
%                    no catalogue bearing of its type and bore has both C >= C_req and
%                    C0 >= C0_req, the required basic ratings of the Bearing tool for its
%                    input set (gbd.calc.bearing.designSets and .life: L10_req, s0_min,
%                    no aISO; C0_req on the static basis of ISO 76, for a QJ 0.58 times
%                    the design's), and no aircraft bearing either; the catalogue row
%                    nearest to both is named. The
%                    design stands: it sizes main bearings by these ratings. gbd.size.shafts has
%                    tried thicker shafts for a bearing of the catalogue before
%     bearing_life   warning, no field, one per main bearing for which a catalogue bearing has
%                    both ratings, but none lasts long enough once the oil film and the dirt
%                    count (L_nm of the Bearing tool), which the design leaves out; the one
%                    that lasts longest is named
%     bearing_bore   warning, no field, one per main bearing whose bore is not in the
%                    catalogue for its type: not verified, never passed; the catalogue's
%                    bore range and the required ratings named
%     material       warning, field mat_..., one per main part whose material breaks a condition
%                    of gbd.mat.conditions: one the user chose stays, with this warning
%     prop_moment    warning, no field, when the propeller's own moment at the outer
%                    bearing in fatigue (the 1P bending moment and the 1 g weight) is
%                    above its own limit-load moment (the weight at the load factor and
%                    the gyroscopic moment), gbd.arch.layout.propMoments, a gear on the
%                    shaft left out, for a propeller of 2.74 m or less (above it the
%                    limit load holds the 1P moment too: gbd.arch.layout.limitMoment):
%                    a load set that contradicts itself, by which the shaft and its
%                    bearings were sized; the action gives the largest consistent 1P
%                    moment
%     shaft_deflection  warning, no field, one per shaft of the design whose deflection
%                    check in the Shaft tool (gbd.calc.shaft.compute on the tool's
%                    defaults and the shaft's design set, gbd.calc.shaft.designSets) is a
%                    finding: the tool's limit with its source, its message and its
%                    action. gbd.size.shafts has tried to make the shaft thicker for
%                    this limit before, so what is left could not be cured there
%     plain_pressure  warning, field p_plain_MPa, for a design with plain planet bearings
%                    whose allowable mean pressure is above that of a copper-lead lining in
%                    general machinery (gbd.calc.plainbearing.limits): it needs the
%                    maker's data
%     plain_temperature  warning, field T_oil_out_C, for a design with plain planet bearings
%                    whose oil leaves hotter than the limit of general machinery (the
%                    same table): it passes only by the limit entered
%     plain_film     warning, field planet_bearing, one per planetary stage whose plain
%                    planet bearing has a diameter outside the table of the film limit
%                    (gbd.calc.plainbearing.filmLimit): the nearest row was taken
%     experimental   information, field architecture, when the architecture shown is
%                    experimental (gbd.arch.label); the action names the validated ones
%     torque_limit   information, field T_lim_Nm, when the torque limit of the engine is above
%                    its take-off torque and so sets the design torque: up to which
%                    take-off power the design stays the same
%     own_data       information, no field, for every run with a design: where each value of
%                    the engine, the propeller and the layout comes from, what is not
%                    known, what follows from that, and the pages to see and enter them
%                    (gbd.lib.dataNotice)
%   Every text in both languages, its numbers in the format of each (gbd.ui.fmt). An
%   empty res gives the empty list. The warnings of the design's parts in the tools are
%   worked out once per design (res.arch, res.R.best, res.R.in) and kept for the next call.

W = gbd.calc.warn();
if isempty(res)
    return
end
S = struct();
if isfield(res, 'params') && isstruct(res.params)
    S = res.params;
end
T = struct('tr', gbd.ui.str('tr'), 'en', gbd.ui.str('en'));
design = isequal(res.ok, true) && isfield(res, 'R') && isstruct(res.R) && isfield(res.R, 'best') ...
    && ~isempty(res.R.best);

if ~isequal(res.ok, true)
    W(end + 1) = gbd.calc.warn('run_failed', '', 'error', {res.message, res.message_en}, ...
        both(@(l) gbd.report.noDesign(res, l).next));
end

[beyond, cs23] = gbd.lib.beyondCs23(S);
if beyond
    defs = gbd.params.definitions();
    named = @(l) cellfun(@(id) defs(strcmp({defs.id}, id)).(['label_' l]), ...
        {'aircraft_category', 'gyro_yaw_rads', 'gyro_pitch_rads', 'gyro_nz'}, 'UniformOutput', false);
    W(end + 1) = gbd.calc.warn('cs23_mtow', 'MTOW_kg', 'warning', ...
        both(@(l) sprintf(T.(l).note_study_mtow, gbd.ui.fmt(S.MTOW_kg, l))), ...
        both(@(l) advice(T.(l).design_warn_cs23_action, [named(l), {gbd.ui.fmt(cs23, l)}])));
end

if ~design
    return
end

W = [W, toolChecks(res, T)];

code = char(res.arch);
if strcmp(gbd.arch.label(code).label, 'experimental')
    L = gbd.arch.label(code);
    W(end + 1) = gbd.calc.warn('experimental', 'architecture', 'info', ...
        both(@(l) sprintf(T.(l).design_warn_experimental_msg, archName(code, l), L.(['basis_' l]))), ...
        both(@(l) validatedAction(res, l, T.(l))));
end

W = [W, torqueLimit(S, T), materials(res)];
W(end + 1) = gbd.calc.warn('own_data', '', 'info', both(@(l) fullNotice(res, l)), ...
    both(@(l) sprintf(T.(l).owndata_action, gbd.ui.str('tool_design_trace_title', l), ...
    gbd.ui.str('tool_design_engine_title', l))));
end

% ================================================================ local functions

function s = advice(text, args)
s = sprintf(text, args{:});
end

function W = materials(res)
% The material rows: each main part whose material breaks a condition (gbd.mat.choose).
W = gbd.calc.warn();
if ~isfield(res, 'materials')
    return
end
say = @gbd.calc.shared.say;
G = gbd.mat.data('grades');
for p = gbd.mat.inputs()
    if ~isfield(res.materials, p.part) || res.materials.(p.part).ok
        continue
    end
    s = res.materials.(p.part);
    g = G(G.id == string(s.grade), :);
    bad = s.checks(~[s.checks.pass]);
    W(end + 1) = gbd.calc.warn('material', p.id, 'warning', say('materials_warn', {p.label_tr, p.label_en}, ...
        cellstr([g.name_tr, g.name_en]), {strjoin({bad.text_tr}, '; '), strjoin({bad.text_en}, '; ')}), ...
        say('materials_warn_action', {p.label_tr, p.label_en})); %#ok<AGROW>
end
end

function W = torqueLimit(S, T)
% The torque_limit row: the certified torque limit of the engine, above its take-off torque,
% sets the design torque; more power changes nothing up to the power of that torque.
W = gbd.calc.warn();
if ~all(isfield(S, {'T_lim_Nm', 'T_TO_Nm', 'T_lim_rated_Nm', 'omega_out_rads'})) || ~(S.T_lim_rated_Nm > S.T_TO_Nm)
    return
end
f = @(x, l, way) gbd.ui.fmt(x, l, 'Significant', 4, 'Round', way);
defs = gbd.params.definitions();
d = defs(strcmp({defs.id}, 'T_lim_Nm'));
W = gbd.calc.warn('torque_limit', 'T_lim_Nm', 'info', ...
    both(@(l) sprintf(T.(l).design_warn_torque_limit_msg, f(S.T_TO_Nm, l, 'nearest'), ...
    f(S.T_lim_rated_Nm, l, 'nearest'), f(S.T_lim_Nm * S.omega_out_rads / 1000, l, 'down'))), ...
    both(@(l) sprintf(T.(l).design_warn_torque_limit_action, d.(['label_' l]))));
end

function s = fullNotice(res, lang)
% The full list of gbd.lib.dataNotice.
[~, s] = gbd.lib.dataNotice(res, lang);
end

function W = toolChecks(res, T)
% The warnings of the design's parts in the app's own tools: bearing_speed,
% bearing_capacity, bearing_bore, prop_moment, shaft_deflection, plain_pressure,
% plain_temperature and plain_film. They depend on the
% design only, through gbd.arch.parts (res.arch, res.R.best and res.R.in: the key, a
% small one, where res.R also holds every design searched), and hold both languages, so
% they are worked out once per design and kept: a redraw or a language switch of the
% same result takes them again.
persistent key kept
k = {res.arch, res.R.best, res.R.in};
if isempty(key) || ~isequaln(key, k)
    P = gbd.arch.parts(res);
    kept = [mainBearings(P, gbd.calc.bearing.designSets(res), T), propellerMoment(P, T), ...
        shaftDeflections(gbd.calc.shaft.designSets(res), T), plainPlanets(P.planetary, T)];
    key = k;
end
W = kept;
end

function W = mainBearings(P, B, T)
% The bearing_speed, bearing_capacity, bearing_life and bearing_bore warnings of the main bearings of
% the parts P of a design, from one catalogue lookup per bearing; B their input sets of
% the Bearing tool (gbd.calc.bearing.designSets, in the same order), whose required
% ratings the capacity test takes, so that the card and the tool agree.
W = gbd.calc.warn();
if isempty(P.bearings)
    return
end
C = gbd.calc.bearing.catalog();
types = struct('roller', 'cyl_roller', 'QJ', 'four_point');
f = @(x, l) gbd.ui.fmt(x, l, 'Significant', 6);
up = @(x, l) gbd.ui.fmt(x, l, 'Significant', 6, 'Round', 'up');   % a least value
tool = @(l) gbd.ui.str('tool_calc_bearing_title', l);
for k = 1:numel(P.bearings)
    b = P.bearings(k);
    if ~isfield(types, b.type)
        continue
    end
    kind = C(C.type == string(types.(b.type)), :);
    rows = kind(kind.d == b.d, :);
    [Creq, C0req] = toolRatings(types.(b.type), b.d, B(k).values);
    if isempty(rows)
        % not in the catalogue: not verified, never passed
        msg = both(@(l) sprintf(T.(l).design_warn_bearing_bore_msg, b.(['label_' l]), ...
            f(b.d, l), f(min(kind.d), l), f(max(kind.d), l), up(Creq, l), up(C0req, l), tool(l)));
        action = both(@(l) sprintf(T.(l).design_warn_bearing_bore_action, f(b.d, l), ...
            up(Creq, l), up(C0req, l), f(min(kind.d), l), f(max(kind.d), l)));
        W(end + 1) = gbd.calc.warn('bearing_bore', '', 'warning', msg, action); %#ok<AGROW>
        continue
    end
    % the bearing the tool would take: a standard one, or one to order, to ask for or none
    n = b.n * b.in.overspeed;
    [pick, cands] = gbd.calc.bearing.choose(B(k).values);
    tooFast = false;
    if strcmp(pick.result, 'unloaded') && ~isempty(pick.cage)
        pick.result = 'ask';            % no load reaches it, but it turns too fast as it is
    end
    if any(strcmp(pick.result, {'order', 'ask'}))
        cage = @(l) gbd.ui.str(['bearing_cage_' pick.cage], l);
        key = pick.result;
        if ~pick.sure
            key = 'order_open';
        end
        msg = both(@(l) sprintf(T.(l).(['design_warn_bearing_' key '_msg']), b.(['label_' l]), ...
            f(n, l), pick.designation));
        action = both(@(l) sprintf(T.(l).(['design_warn_bearing_' pick.result '_action']), pick.designation, ...
            cage(l), tool(l)));
        W(end + 1) = gbd.calc.warn('bearing_speed', '', 'warning', msg, action); %#ok<AGROW>
    else
        s = gbd.calc.bearing.speed(types.(b.type), b.d, n, max(rows.n_lim), b.in.DN_max);
        tooFast = strcmp(s.state, 'no');
        if tooFast
            msg = both(@(l) sprintf(T.(l).design_warn_bearing_fast_msg, b.(['label_' l]), f(s.DN, l), f(s.DN_best, l)));
            action = both(@(l) sprintf(T.(l).design_warn_bearing_fast_action, f(b.d * s.DN_best / s.DN, l)));
            W(end + 1) = gbd.calc.warn('bearing_speed', '', 'warning', msg, action); %#ok<AGROW>
        end
    end
    % the required basic ratings: one bearing must meet both; the nearest one is named,
    % the row whose weaker rating comes closest to its requirement
    if ~any(rows.C >= Creq & rows.C0 >= C0req) && ~strcmp(pick.result, 'order')
        [~, j] = max(min(rows.C / Creq, rows.C0 / C0req));
        near = rows(j, :);
        msg = both(@(l) sprintf(T.(l).design_warn_bearing_capacity_msg, b.(['label_' l]), ...
            f(b.d, l), up(Creq, l), up(C0req, l), tool(l), char(near.designation), ...
            f(near.C, l), f(near.C0, l)));
        action = both(@(l) sprintf(T.(l).design_warn_bearing_capacity_action, up(Creq, l), ...
            up(C0req, l), tool(l)));
        W(end + 1) = gbd.calc.warn('bearing_capacity', '', 'warning', msg, action); %#ok<AGROW>
    elseif strcmp(pick.result, 'none') && ~tooFast
        % the ratings are enough, the life with the oil is not
        [life, j] = max([cands.life]);
        need = B(k).values.L10req_h;
        msg = both(@(l) sprintf(T.(l).design_warn_bearing_life_msg, b.(['label_' l]), f(b.d, l), ...
            cands(j).designation, gbd.ui.fmtShort(life, l, need), f(need, l)));
        action = both(@(l) sprintf(T.(l).design_warn_bearing_life_action, tool(l)));
        W(end + 1) = gbd.calc.warn('bearing_life', '', 'warning', msg, action); %#ok<AGROW>
    end
end
end

function [Creq, C0req] = toolRatings(type, d, v)
% The required dynamic and static ratings [N] of the Bearing tool (gbd.calc.bearing.life)
% for a bearing of the type and bore d with the input set v of the tool: the design's
% C_req, and C0_req on the tool's static basis (ISO 76), which for a four-point bearing is
% 0.58 times the design's (life). The catalogue values and the oil are not needed.
t = v.load_spectrum;
L = struct('spectrum', [t.share_pct / 100, t.Fr_N, t.Fa_N], 'n', v.n_rpm, 'Fr0', v.Fr0_N, ...
    'Fa0', v.Fa0_N, 'kos', v.kos, 'L10req', v.L10req_h, 's0min', v.s0min, 'a1', NaN, ...
    'ec', NaN, 'nu', NaN);
L = gbd.calc.bearing.withSteel(gbd.calc.bearing.withHeat(L, v), v);
b = struct('type', type, 'C', NaN, 'C0', NaN, 'Pu', NaN, 'f0', NaN, 'd', d, 'D', NaN, ...
    'n_lim', NaN);
r = gbd.calc.bearing.life(b, L);
Creq = r.C_req;
C0req = r.C0_req;
end

function W = propellerMoment(P, T)
% The prop_moment warning when the propeller's own fatigue moment at the outer bearing is
% above the limit-load moment its weight and its gyroscopic moment give: the gear a propeller
% shaft may carry is left out of both.
W = gbd.calc.warn();
k = find(strcmp({P.shafts.key}, 'prop'), 1);
if isempty(k)
    return
end
s = P.shafts(k);
if isfield(s.in, 'D_prop')                  % its limit load holds the 1P moment as well
    return
end
% the 1P moment is judged, so neither the design moment of the shaft is in M_alt nor the 1P
% moment in M_lim, where the design takes it when it is larger (gbd.arch.layout.limitMoment)
weight = s.in.m_prop * s.in.g * s.in.prop_overhang / 1e3;
Malt = weight + s.in.M_1P;
Mlim = s.in.nz_gyro * weight + s.in.M_gyro;
if ~(Malt > Mlim)
    return
end
M1P = Mlim - (Malt - s.in.M_1P);            % the 1P moment that brings M_alt to M_lim
f = @(x, l) gbd.ui.fmt(x, l, 'Significant', 6);
down = @(x, l) gbd.ui.fmt(x, l, 'Significant', 6, 'Round', 'down');   % a largest value
msg = both(@(l) sprintf(T.(l).design_warn_prop_moment_msg, upper1(s.(['label_' l])), ...
    f(Malt, l), f(s.in.M_1P, l), down(Mlim, l)));
action = both(@(l) sprintf(T.(l).design_warn_prop_moment_action, ...
    gbd.ui.str('tool_calc_shaft_title', l), gbd.ui.str('tool_calc_bearing_title', l), ...
    down(M1P, l)));
W(end + 1) = gbd.calc.warn('prop_moment', '', 'warning', msg, action);
end

function W = shaftDeflections(sets, T)
% The shaft_deflection warnings: each shaft of the design whose deflection check in the
% Shaft tool, on the tool's defaults and the shaft's input set sets(k)
% (gbd.calc.shaft.designSets), is a finding; the tool's own message, action, limit and
% source.
W = gbd.calc.warn();
if isempty(sets)
    return
end
base = gbd.calc.defaults(gbd.calc.shaft.spec());
for s = reshape(sets, 1, [])
    in = base;
    for id = reshape(fieldnames(s.values), 1, [])
        in.(id{1}) = s.values.(id{1});
    end
    out = gbd.calc.shaft.compute(in);
    c = out.checks(strcmp({out.checks.id}, 'deflection'));
    w = out.warnings(strcmp({out.warnings.code}, 'shaft_deflection'));
    if isempty(c) || ~strcmp(c.state, 'finding') || isempty(w)
        continue
    end
    tool = @(l) gbd.ui.str('tool_calc_shaft_title', l);
    msg = both(@(l) sprintf(T.(l).design_warn_shaft_deflection_msg, s.(['label_' l]), ...
        w.(['msg_' l]), tool(l), gbd.ui.str('shaft_src_ylim_mm', l)));
    action = both(@(l) sprintf(T.(l).design_warn_shaft_deflection_action, tool(l), ...
        w.(['action_' l])));
    W(end + 1) = gbd.calc.warn('shaft_deflection', '', 'warning', msg, action); %#ok<AGROW>
end
end

function W = plainPlanets(stages, T)
% The plain_pressure, plain_temperature and plain_film warnings of the planetary stages (gbd.arch.parts) that
% run on plain planet bearings.
W = gbd.calc.warn();
if isempty(stages)
    return
end
stages = stages(strcmp({stages.bearing}, 'plain'));
if isempty(stages)
    return
end
LIM = gbd.calc.plainbearing.limits().p_lim_MPa.cu_pb;
o = gbd.arch.stage.plainOptions(stages(1).in);
p = o.p_lim_MPa;
f = @(x, l) gbd.ui.fmt(x, l);
checks = arrayfun(@(s) s.ref.brg.plain.checks, reshape(stages, [], 1), 'UniformOutput', false);
checks = vertcat(checks{:});
defs = gbd.params.definitions();
if p > LIM
    most = max([checks{ismember(checks(:, 1), {'p_m', 'p_m,st'}), 2}]);
    d = defs(strcmp({defs.id}, 'p_plain_MPa'));
    W(end + 1) = gbd.calc.warn('plain_pressure', d.id, 'warning', ...
        both(@(l) sprintf(T.(l).design_warn_plain_pressure_msg, f(p, l), f(LIM, l), f(most, l))), ...
        both(@(l) sprintf(T.(l).design_warn_plain_pressure_action, d.(['label_' l]), f(LIM, l))));
end
LIM = gbd.calc.plainbearing.limits().T_force_C;
hot = max([checks{strcmp(checks(:, 1), 'T_ex'), 2}]);
if hot > LIM
    d = defs(strcmp({defs.id}, 'T_oil_out_C'));
    W(end + 1) = gbd.calc.warn('plain_temperature', d.id, 'warning', ...
        both(@(l) sprintf(T.(l).design_warn_plain_temperature_msg, gbd.ui.fmt(hot, l, 'Round', 'up'), f(LIM, l), ...
        f(o.T_lim_C, l))), both(@(l) sprintf(T.(l).design_warn_plain_temperature_action, d.(['label_' l]), f(LIM, l))));
end
for s = reshape(stages, 1, [])
    b = s.ref.brg.plain;
    [~, inTable] = gbd.calc.plainbearing.filmLimit(b.D, b.U);
    if ~inTable
        W(end + 1) = gbd.calc.warn('plain_film', 'planet_bearing', 'warning', ...
            both(@(l) sprintf(T.(l).design_warn_plain_film_msg, s.(['label_' l]), gbd.ui.fmt(b.D, l), ...
            gbd.ui.fmt(b.h_lim_um, l))), both(@(l) sprintf(T.(l).design_warn_plain_film_action, ...
            gbd.ui.str('tool_calc_plainbearing_title', l)))); %#ok<AGROW>
    end
end
end

function c = both(f)
% f(lang) for 'tr' and 'en', as {tr, en}.
c = {f('tr'), f('en')};
end

function s = upper1(s)
% s with its first letter in upper case.
if ~isempty(s)
    s(1) = upper(s(1));
end
end

function s = archName(code, lang)
% The code of an architecture with its short name, as 'M4 (tek planet kademesi)'; the
% code alone for one without a dictionary row.
T = gbd.ui.str(lang);
key = ['arch_' code '_short'];
s = code;
if isvarname(key) && isfield(T, key)
    s = sprintf('%s (%s)', code, T.(key));
end
end

function s = validatedAction(res, lang, T)
% The action of the experimental warning: the validated architectures of the catalog of
% the run, by name, or that there is none yet; the Validation tool named.
codes = {res.catalog.code};
ok = codes(cellfun(@(c) strcmp(gbd.arch.label(c).label, 'validated'), codes));
tool = gbd.ui.str('tool_design_validation_title', lang);
if isempty(ok)
    s = sprintf(T.design_warn_experimental_none, tool);
else
    s = sprintf(T.design_warn_experimental_some, strjoin(cellfun(@(c) archName(c, lang), ok, ...
        'UniformOutput', false), ', '), tool);
end
end
