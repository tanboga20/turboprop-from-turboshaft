function out = compute(in)
%COMPUTE The lubrication system calculator: the oil flows and jets that carry the heat of a
%   gearbox, the pumps, lines, cooler and tank they need.
%   out = gbd.calc.lube.compute(in) follows the calculator contract (gbd.calc.validateOut)
%   for the inputs in of gbd.calc.lube.spec. The headline is the oil flow the system needs
%   [L/min]. In this order:
%     jets      each row of the heat table (gbd.calc.lube.jets) with the oil at its mean
%               temperature T_in + dT/2
%     flows     needed = (jets + other users)(1 + leaks); pump = margin x needed
%     lines     (gbd.calc.lube.pipe) suction with the pump's flow, pressure and return with
%               the needed one; the return oil at its own temperature
%     pumps     (gbd.calc.lube.pump) supply: pump flow against jets, pressure line, filter
%               and cooler; scavenge: k_s times the pump flow against its own pressure
%     cooler    (gbd.calc.lube.cooler) heat of the table and the shaft power of the pumps
%               less what the housing sheds, k A (T_in + dT/2 - T_air)
%     tank      (gbd.calc.lube.tank)
%
%   Checks: v_suction, v_pressure and v_return (the line speeds at most 1.5, 8 and 4 m/s,
%   the maker's page of LIMITS below) and cooler (effectiveness at most 0.8, an assumption
%   of the app). Any missing or invalid input leaves them not evaluated and is named; so
%   does a table without heat (zero_load) or without a jet, and a heat no cooler can take
%   leaves the cooler not evaluated. A line in the transition range is a note, and so is
%   the heat of a spline, which does not set its flow (gbd.calc.lube.jets).
%   Every text comes from data/strings/lube.csv. A sentence gives a value with three digits
%   (gbd.calc.shared.short) and an advised one with two, rounded to the safe side; the tables give
%   them in full.

LIMITS = [1, 1.5; 4, 8; 1.5, 4];    % m/s, suction, pressure, return: Atos, table P002-1/E, 1.1
EPS_MAX = gbd.audit.limit('oil_cooler', 'N');                      % largest cooler effectiveness: an assumption of the app

short = @gbd.calc.shared.short;
S = gbd.calc.lube.spec();
label = struct();
for d = S.inputs
    label.(d.id) = {d.label_tr, d.label_en};
end
[warnings, bad] = gbd.calc.shared.checkInputs(in, S);

% ---------------------------------------------------------------- inputs that go together
if ~any(strcmp(bad, 'lube_heat'))
    k = firstBadRow(in.lube_heat, S.inputs(strcmp({S.inputs.id}, 'lube_heat')).default);
    if ~isempty(k)
        warnings(end + 1) = gbd.calc.warn('lube_row', 'lube_heat', 'warning', ...
            say('lube_row_msg', label.lube_heat, k), say('lube_row_action', k));
        bad{end + 1} = 'lube_heat';
    end
end
if ~any(ismember({'dmin_mm', 'dmax_mm'}, bad)) && in.dmin_mm > in.dmax_mm
    warnings(end + 1) = gbd.calc.warn('lube_jet_range', 'dmin_mm', 'warning', ...
        say('lube_jet_range_msg', in.dmin_mm, in.dmax_mm), ...
        say('lube_jet_range_action', label.dmin_mm, in.dmax_mm));
    bad{end + 1} = 'dmin_mm';
end

% ---------------------------------------------------------------- the system
R = [];
why = {};
zeroHeat = false;
if ~isempty(bad)
    names = @(j) strjoin(cellfun(@(id) label.(id){j}, bad, 'UniformOutput', false), ', ');
    why = say('lube_reason_inputs', {names(1), names(2)});
else
    t = in.lube_heat(in.lube_heat.count > 0, :);
    zeroHeat = sum(t.heat_W) == 0;
    if zeroHeat
        why = say('lube_reason_noheat');
        warnings(end + 1) = gbd.calc.warn('lube_no_heat', 'lube_heat', 'info', ...
            say('lube_no_heat_msg'), say('lube_no_heat_action'));
    elseif ~any(t.kind <= 4)
        why = say('lube_reason_nofeed');
        warnings(end + 1) = gbd.calc.warn('lube_no_feed', 'lube_heat', 'warning', ...
            say('lube_no_feed_msg'), say('lube_no_feed_action'));
    else
        R = systemOf(in, t);
        h = in.lube_heat.heat_W ./ in.lube_heat.count .* (in.lube_heat.kind == 4 & in.lube_heat.count > 0);
        [h, k] = max(h);                        % the spline with the most heat, per spline
        if h > 0
            Q = h / (R.oil.rho * R.oil.cp * in.dT_K) * 6e4;
            warnings(end + 1) = gbd.calc.warn('lube_spline_heat', 'lube_heat', 'info', ...
                say('lube_spline_heat_msg', k, in.lube_heat.heat_W(k)), say('lube_spline_heat_action', in.dT_K, up(Q)));
        end
    end
end

% ---------------------------------------------------------------- checks
lines = {'suction', 'pressure', 'return'};
fields = {'ds_mm', 'dp_mm', 'dr_mm'};
checks = gbd.calc.check();
for k = 1:3
    v = NaN;
    if ~isempty(R)
        v = R.line(k).v;
    end
    id = ['v_' lines{k}];
    checks(end + 1) = gbd.calc.shared.limitCheck(id, say(['lube_check_' id]), v, LIMITS(k, 2), ...
        'm/s', 'max', why); %#ok<AGROW>
    if strcmp(checks(k).state, 'finding')
        least = 1000 * sqrt(4 * R.Q_line(k) / 6e4 / (pi * LIMITS(k, 2)));
        warnings(end + 1) = gbd.calc.warn(['lube_' id], fields{k}, 'warning', ...
            say(['lube_speed_' lines{k} '_msg'], short(v, LIMITS(k, 2)), LIMITS(k, 2), LIMITS(k, 1), LIMITS(k, 2)), ...
            say('lube_speed_action', label.(fields{k}), up(least))); %#ok<AGROW>
    end
    if ~isempty(R) && strcmp(R.line(k).regime, 'transition')
        warnings(end + 1) = gbd.calc.warn('lube_transition', fields{k}, 'info', ...
            say('lube_transition_msg', say(['lube_line_' lines{k}]), short(R.line(k).Re)), ...
            say('lube_transition_action', label.(fields{k}))); %#ok<AGROW>
    end
end
eps = NaN;
if ~isempty(R)
    if isnan(R.cooler.UA)
        why = say('lube_reason_cooler');
    else
        eps = R.cooler.eps;
    end
end
checks(end + 1) = gbd.calc.shared.limitCheck('cooler', say('lube_check_cooler'), eps, EPS_MAX, '–', 'max', why);
if ~isempty(R) && ~strcmp(checks(4).state, 'pass')
    code = 'lube_cooler';
    msg = say('lube_cooler_msg', short(eps, EPS_MAX), EPS_MAX);
    if isnan(eps)
        code = 'lube_cooler_none';
        msg = say('lube_cooler_none_msg', short(R.Q_cool / 1000), in.Tin_C, in.Tair_C);
    end
    % the oil side alone asks for more than EPS_MAX: only a warmer oil helps
    rise = R.cooler.T_in - in.Tin_C;
    warmer = in.Tair_C + rise * (1 / EPS_MAX - 1);
    if in.Tin_C < warmer
        action = say('lube_cooler_action_T', label.Tin_C, up(warmer), label.Tair_C);
        h = in.lube_heat;
        if any(h.kind == 3 & h.count > 0 & h.Qmin_Lmin > 0)     % plain bearings (gbd.calc.lube.designSets)
            action = strcat(action, {' '}, say('lube_cooler_action_plain', inputLabel('T_oil_in_C')));
        end
        warnings(end + 1) = gbd.calc.warn(code, 'Tin_C', 'warning', msg, action);
    else
        more = R.Q_cool / (EPS_MAX * 1007 * (R.cooler.T_in - in.Tair_C));
        warnings(end + 1) = gbd.calc.warn(code, 'mair_kgs', 'warning', msg, ...
            say('lube_cooler_action_m', label.mair_kgs, up(more)));
    end
end

% ---------------------------------------------------------------- result rows
rows = gbd.calc.row();
value = NaN;
if ~isempty(R)
    value = R.Q_need;
    resultRows();
end

% ---------------------------------------------------------------- headline, summary, drawings
out.headline = gbd.calc.shared.headline(say('lube_headline'), value, 'L/min', checks);
if isempty(R)
    text = say('lube_summary_none', why);
elseif isnan(eps)
    text = say('lube_summary_nocooler', short(R.Q_cool / 1000), short(R.Q_need), short(R.Q_pump), ...
        short(R.dp_pump), short(R.P_pumps / 1000), short(R.tank.V_tank));
else
    text = say('lube_summary', short(R.Q_need), short(R.Q_pump), short(R.dp_pump), short(R.P_pumps / 1000), ...
        short(R.Q_cool / 1000), short(R.cooler.UA), short(R.tank.V_tank));
end
if ~isempty(R) && ~isnan(eps) && any(strcmp({checks.state}, 'finding'))
    text = say('lube_summary_failed', text);
end
out.summary_tr = text{1};
out.summary_en = text{2};
out.rows = rows;
out.checks = checks;
out.warnings = warnings;
out.figures = {};
out.zero_load = zeroHeat;
if ~isempty(R)
    out.figures = {@(ax, lang) drawFlows(ax, lang, R.items), ...
        @(ax, lang) drawSpeeds(ax, lang, [R.line.v], LIMITS)};
end

    function resultRows()
        HEAT = 'NASA TM-87096';
        PIPE = 'Wassgren 2021, 11.2–11.4';
        LBNL = 'LBNL-42354, (15)';
        add('Q_heat', 'Q_{heat}', R.Q_heat / 1000, 'kW', '–');
        add('Q_jets', 'Q_{jet}', R.Q_jets, 'L/min', HEAT);
        add('Q_need', 'Q', R.Q_need, 'L/min', '–');
        add('v_jet', 'v_{jet}', R.v_jet, 'm/s', HEAT);
        add('Q_pump', 'Q_p', R.Q_pump, 'L/min', '–');
        add('dp_pump', '\Delta p', R.dp_pump, 'kPa', '–');
        add('V_d', 'V_d', R.V_d, 'cm³', '–');
        add('P_sup', 'P_{sup}', R.P_sup / 1000, 'kW', 'NASA TM-83716');
        add('P_scav', 'P_{scav}', R.P_scav / 1000, 'kW', 'NASA TM-83716');
        add('P_pumps', 'P_{pumps}', R.P_pumps / 1000, 'kW', 'NASA TM-83716');
        for j = 1:3
            c = lines{j}(1);
            p = R.line(j);
            name = say(['lube_line_' lines{j}]);
            addItem(['v_' c], of(name, 'v'), ['v_' c], p.v, 'm/s', say('lube_m_v'), 'Atos P002-1/E, 1.1');
            addItem(['Re_' c], of(name, 'Re'), ['Re_' c], p.Re, '–', say('lube_m_Re'), PIPE);
            addItem(['dp_' c], of(name, 'dp'), ['\Delta p_' c], p.dp, 'kPa', say('lube_m_dp'), PIPE);
        end
        add('Q_house', 'Q_h', R.Q_house / 1000, 'kW', 'Autodesk Inventor Help');
        add('Q_cool', 'Q_c', R.Q_cool / 1000, 'kW', '–');
        if ~isnan(eps)
            add('T_hot', 'T_{hot}', R.cooler.T_in, '°C', LBNL);
            add('T_air_out', 'T_{air,out}', R.cooler.T_air_out, '°C', LBNL);
            add('eps', '\epsilon_c', R.cooler.eps, '–', LBNL);
            add('NTU', 'NTU', R.cooler.NTU, '–', LBNL);
            add('UA', 'UA', R.cooler.UA, 'W/K', LBNL);
        end
        add('V_dwell', 'V_{dw}', R.tank.V_dwell, 'L', 'US 11725589 B2');
        add('V_lines', 'V_{line}', R.V_lines, 'L', '–');
        add('V_cons', 'V_{cons}', R.tank.V_cons, 'L', '–');
        add('V_tank', 'V_{tank}', R.tank.V_tank, 'L', '14 CFR 25.1013(b)');
        add('nu', '\nu', R.oil.nu, 'mm²/s', R.oil.name);
        add('rho', '\rho', R.oil.rho, 'kg/m³', R.oil.name);
        for j = 1:numel(R.items)
            m = R.items(j);
            n = sprintf('%d', j);
            name = {m.label_tr, m.label_en};
            addItem(['Q_' n], of(name, 'item_Q'), ['Q_{' n '}'], m.flow, 'L/min', say('lube_m_item_Q', short(m.need)), HEAT);
            if m.jets > 0
                addItem(['z_' n], of(name, 'item_z'), ['z_{' n '}'], m.jets, '–', say('lube_m_item_z'), HEAT);
                if numel(m.d_side) == 2         % a side without a share of the oil has no jet
                    if m.d_side(1) > 0
                        addItem(['din_' n], of(name, 'item_in'), ['d_{in,' n '}'], m.d_side(1), 'mm', say('lube_m_item_in'), HEAT);
                    end
                    if m.d_side(2) > 0
                        addItem(['dout_' n], of(name, 'item_out'), ['d_{out,' n '}'], m.d_side(2), 'mm', say('lube_m_item_out'), HEAT);
                    end
                else
                    addItem(['d_' n], of(name, 'item_d'), ['d_{' n '}'], m.d, 'mm', say('lube_m_item_d'), HEAT);
                end
            end
        end
    end

    function add(id, symbol, x, unit, source)
        % A row of the system with its own label and method in the dictionary.
        addItem(id, say(['lube_row_' id]), symbol, x, unit, say(['lube_m_' id]), source);
    end

    function addItem(id, name, symbol, x, unit, method, source)
        % A result row, kept only when its value is a number.
        if isscalar(x) && isfinite(x)
            rows(end + 1) = gbd.calc.row(id, name, symbol, x, unit, method, source);
        end
    end
end

function R = systemOf(in, t)
% The lubrication system of the heat rows t: its flows [L/min], powers and heats [W],
% pressures [kPa] and volumes [L].
KINDS = {'mesh', 'mesh1', 'bearing', 'spline', 'none'};
oilAt = @(T) gbd.calc.shared.oil(char(in.lube_oil), T);
T_mean = in.Tin_C + in.dT_K / 2;
R.oil = oilAt(T_mean);
p = struct('rho', R.oil.rho, 'cp', R.oil.cp, 'dT', in.dT_K, 'dp_jet', in.dpjet_kPa, 'Cd', in.Cd_jet, ...
    'd_min', in.dmin_mm, 'd_max', in.dmax_mm, 'into_mesh', in.into_pct / 100, 'Q_min', 0, ...
    'Q_spline', in.Qspl_Lmin);
none = struct('need', 0, 'flow', 0, 'jets', 0, 'd', 0, 'd_side', 0, 'n_side', 0, 'v', NaN);
for k = height(t):-1:1
    kind = KINDS{t.kind(k)};
    J = none;
    if ~strcmp(kind, 'none')
        p.Q_min = t.Qmin_Lmin(k);
        if strcmp(kind, 'bearing')
            p.Q_min = max(p.Q_min, in.Qbrg_Lmin);
        end
        J = gbd.calc.lube.jets(t.heat_W(k), t.count(k), kind, p);
        R.v_jet = J.v;
    end
    J.kind = kind;
    name = say('lube_item', k, say(['lube_kind_' kind]), t.count(k));
    [J.label_tr, J.label_en] = name{:};
    items(k) = J; %#ok<AGROW>
end
R.items = items;
R.Q_heat = sum(t.heat_W);
R.Q_jets = sum([items.flow]);
R.Q_need = (R.Q_jets + in.Qext_Lmin) * (1 + in.leak_pct / 100);
R.Q_pump = in.margin * R.Q_need;
R.V_d = R.Q_pump * 1000 / (in.npump_rpm * in.eta_v);

% suction and pressure lines, supply and scavenge pumps
cold = oilAt(in.Tin_C);
R.Q_line = [R.Q_pump, R.Q_need, R.Q_need];
suction = gbd.calc.lube.pipe(R.Q_line(1), in.ds_mm, in.Ls_m, in.rough_mm, cold.nu, cold.rho);
pressure = gbd.calc.lube.pipe(R.Q_line(2), in.dp_mm, in.Lp_m, in.rough_mm, cold.nu, cold.rho);
R.dp_pump = in.dpjet_kPa + pressure.dp + in.dpcomp_kPa;
R.P_sup = gbd.calc.lube.pump(R.Q_pump, R.dp_pump, in.eta_v, in.eta_hm).P;
R.P_scav = gbd.calc.lube.pump(in.kscav * R.Q_pump, in.dpscav_kPa, 1, in.eta_scav).P;
R.P_pumps = R.P_sup + R.P_scav;

% heat balance and cooler; the return line carries the oil that enters the cooler
total = R.Q_heat + R.P_pumps;
R.Q_house = min(total, max(0, in.khouse * in.Ahouse_m2 * (T_mean - in.Tair_C)));
R.Q_cool = total - R.Q_house;
m_oil = R.Q_need / 6e4 * R.oil.rho;
R.cooler = gbd.calc.lube.cooler(R.Q_cool, m_oil, R.oil.cp, in.Tin_C, in.Tair_C, in.mair_kgs);
hot = oilAt(R.cooler.T_in);
back = gbd.calc.lube.pipe(R.Q_line(3), in.dr_mm, in.Lr_m, in.rough_mm, hot.nu, hot.rho);
R.line = [suction, pressure, back];

R.V_lines = pi / 4 * sum([in.ds_mm, in.dp_mm, in.dr_mm].^2 .* [in.Ls_m, in.Lp_m, in.Lr_m]) / 1000;
R.tank = gbd.calc.lube.tank(struct('Q', R.Q_pump, 't_dwell', in.tdwell_s, 'V_lines', R.V_lines, ...
    'V_held', in.Vheld_L, 'q_cons', in.qcons_Lh, 't_flight', in.tflight_h, 'V_reserve', in.Vres_L, ...
    'expansion', in.exp_pct / 100));
end

function k = firstBadRow(t, default)
% The first row of the heat table that describes no item: kind 1 to 5, a whole count, finite
% numbers, no smallest flow for heat without a jet; [] when there is none.
if ~all(ismember(default.Properties.VariableNames, t.Properties.VariableNames))
    k = 1;
    return
end
ok = ismember(t.kind, 1:5) & t.count == round(t.count) & isfinite(t.count) & isfinite(t.heat_W) ...
    & isfinite(t.Qmin_Lmin) & ~(t.kind == 5 & t.Qmin_Lmin > 0);
k = find(~ok, 1);
end

function t = of(name, what)
% The label of a quantity of one line or item: 'Suction line: speed'.
t = say('lube_of', name, say(['lube_what_' what]));
end

function t = inputLabel(id)
% The label of a design input in both languages ({tr, en}).
defs = gbd.params.definitions();
d = defs(strcmp({defs.id}, id));
t = {d.label_tr, d.label_en};
end

function t = up(x)
% A lower bound as advised to the reader, a round number not below it, in both languages.
t = {gbd.ui.fmt(x, 'tr', 'Round', 'up', 'Significant', 2), gbd.ui.fmt(x, 'en', 'Round', 'up', 'Significant', 2)};
end

function t = say(key, varargin)
% A dictionary text in both languages ({tr, en}), filled (gbd.calc.shared.say).
t = gbd.calc.shared.say(key, varargin{:});
end
