function [defs, rules, constants] = definitions()
%DEFINITIONS Parameter definitions of the gearbox designer, one entry per parameter.
%   [defs, rules, constants] = gbd.params.definitions()
%
%   defs is a 1xN struct array, in input-step order, with the fields
%     id           parameter name; also its field name in Registry.toStruct
%     kind         'driver' (step 1 input), 'secondary' (step 2 input),
%                  'constraint' (step 3 input) or 'derived' (computed, never set)
%     step         1, 2 or 3
%     unit         unit text shown with the value: '–' for a pure number, '' for a choice
%     label_tr, label_en   name shown in the interface
%     type         'number' or 'choice'
%     choices      allowed values of a choice (cellstr); {} for a number
%     default      starting value; [] means none and the input starts unfilled. NaN
%                  marks an optional number input, which starts not given: NaN (also
%                  [] given to set) means not given, a formula then gets NaN and the
%                  rules that read it do not apply. The default also gives the shape:
%                  planet_counts, the only vector parameter, has a row-vector default
%                  and holds a row vector; every other number is a scalar.
%     lo, hi       static range of a number input: broad plausibility bounds, not the
%                  realism bands of the libraries; [] for choices and derived values.
%                  A value outside is kept and reported as a conflict.
%     depends      ids a derived value is computed from; {} for inputs
%     formula_tex  formula of a derived value, LaTeX math without $ delimiters; '' for inputs
%     compute      @(v) ... of a derived value, v being the struct of current values;
%                  [] for inputs
%
%   rules is a 1xM struct array of the checks beyond the static ranges, with the fields
%     id           input that is checked; a value that breaks the rule is a conflict of id
%     kind         'whole' (every element a whole number), 'bound' (value op bound) or
%                  'choice' (one of allowed)
%     op           '>=', '>' (lower bounds), '<=' or '<' (upper bounds) of a bound; ''
%     depends      ids the bound is computed from. The bound does not apply while one
%                  of them is unfilled or an optional input not given, and is unknown
%                  while one is in conflict. The conflict names the inputs behind them.
%                  {} for the other kinds. They stand for inputs of the step of id or
%                  an earlier one (directly or through derived values): the conflict
%                  then falls on id, the input of the later step, and the app, which
%                  keeps the steps after an incomplete one closed, never locks the step
%                  a bound's input is entered in (ConflictTest checks it)
%     bound        @(v) ... value of the bound; [] for the other kinds
%     allowed      choices a 'choice' rule allows (cellstr); {} for the other kinds
%     reason_tr, reason_en   why the value breaks the rule: @(v, f) text for a bound,
%                  f.num(x) giving a number and f.val(id) a value with its unit, both in
%                  the number format of the text's language (gbd.ui.fmt); text for a
%                  choice; '' for a whole number (the registry words it)
%
%   constants holds the named numbers of the rules: M1_ratio_min and M1_ratio_max.
%
%   Units: power kW, shaft speed rpm, lengths m, airspeed km/h, altitude m. The
%   formulas convert: W = 1000 kW, m/s = (km/h)/3.6, rad/s = rpm 2 pi/60. Speeds of
%   sound come from gbd.phys.isa (ISA troposphere); the static tip Mach uses the ISA
%   sea-level value gbd.phys.isa(0). n_cruise_pct is the propeller speed in cruise as a
%   percentage of the rated propeller speed n_prop_rpm: the tip Mach limit holds in
%   cruise, at that speed.

% Overall ratio limits of the M1 search: the first-stage ratio range times the planet
% ratio range of legacy rgb_inputs (2.6 x 2.667 and 3.8 x 9.778).
% They must equal gbd.arch.m1.ratioRange (M1Test checks it).
M1_RATIO_MIN = 6.933;
M1_RATIO_MAX = 37.156;
constants = struct('M1_ratio_min', M1_RATIO_MIN, 'M1_ratio_max', M1_RATIO_MAX);

defs = [
    % ---- Step 1: design drivers
    pick(1, 'engine_id', 'Motor', 'Engine', {'study_t700', 'custom'}, [])
    num(1, 'P_TO_kW', 'kW', 'Kalkış gücü', 'Take-off power', [], 50, 12000)
    num(1, 'P_MC_kW', 'kW', 'Azami sürekli güç', 'Maximum continuous power', [], 50, 12000)
    num(1, 'n_out_rpm', 'rpm', 'Motor çıkış mili anma devri', ...
        'Engine output shaft rated speed', [], 2000, 60000)
    % optional (NaN: not given); the torque range spans the power and speed ranges
    num(1, 'T_lim_Nm', 'N·m', 'Motorun sertifikalı tork sınırı (çıkış mili)', ...
        'Certified engine torque limit (output shaft)', NaN, 5, 60000)
    num(1, 'K_transient', '–', 'Anlık aşırı yük katsayısı (tork)', ...
        'Transient overload factor (torque)', 1.375, 1, 2)
    num(1, 'D_prop_m', 'm', 'Pervane çapı', 'Propeller diameter', [], 0.5, 6.5)
    num(1, 'M_tip_max', '–', 'Azami pervane uç Mach sayısı', ...
        'Maximum propeller tip Mach number', [], 0.5, 1)
    % optional (NaN: not given); a design driver like M_tip_max, which it stands beside
    num(1, 'M_tip_static_max', '–', 'Kalkışta statik uç Mach üst sınırı (ISA, deniz seviyesi)', ...
        'Static tip Mach limit at take-off (ISA sea level)', NaN, 0.5, 0.95)
    num(1, 'n_cruise_pct', '%', 'Seyirde pervane devri (anma devrinin yüzdesi)', ...
        'Propeller speed in cruise (percent of the rated speed)', 100, 50, 100)
    num(1, 'V_cruise_kmh', 'km/h', 'Seyir hızı', 'Cruise speed', [], 50, 950)
    % the altitude range is the validity range of gbd.phys.isa (troposphere)
    num(1, 'h_cruise_m', 'm', 'Seyir irtifası (ISA)', 'Cruise altitude (ISA)', [], 0, 11000)
    pick(1, 'aircraft_type', 'Uçak tipi', 'Aircraft type', {'uav', 'crewed'}, [])
    num(1, 'MTOW_kg', 'kg', 'Azami kalkış kütlesi', 'Maximum take-off mass', [], 100, 250000)
    pick(1, 'axis_layout', 'Pervane ekseni yerleşimi', 'Propeller axis layout', ...
        {'offset', 'coaxial'}, [])
    pick(1, 'prop_config', 'Pervane düzeni', 'Propeller configuration', ...
        {'tractor', 'pusher'}, [])

    % ---- Step 1: derived
    der(1, 'omega_out_rads', 'rad/s', 'Çıkış mili açısal hızı', 'Output shaft angular speed', ...
        {'n_out_rpm'}, '\omega_{out} = \frac{2\pi\,n_{out}}{60}', ...
        @(v) gbd.phys.rpm2rads(v.n_out_rpm))
    der(1, 'T_TO_Nm', 'N·m', 'Kalkış torku (çıkış mili)', 'Take-off torque (output shaft)', ...
        {'P_TO_kW', 'omega_out_rads'}, 'T_{TO} = \frac{1000\,P_{TO}}{\omega_{out}}', ...
        @(v) 1000 * v.P_TO_kW / v.omega_out_rads)
    der(1, 'T_MC_Nm', 'N·m', 'Azami sürekli tork (çıkış mili)', ...
        'Maximum continuous torque (output shaft)', ...
        {'P_MC_kW', 'omega_out_rads'}, 'T_{MC} = \frac{1000\,P_{MC}}{\omega_{out}}', ...
        @(v) 1000 * v.P_MC_kW / v.omega_out_rads)
    % max ignores a NaN T_lim_Nm (not given): the take-off torque is then the design torque
    der(1, 'T_design_Nm', 'N·m', 'Tasarım torku (çıkış mili)', 'Design torque (output shaft)', ...
        {'T_TO_Nm', 'T_lim_Nm'}, 'T_{design} = \max(T_{TO},\, T_{lim})', ...
        @(v) max(v.T_TO_Nm, v.T_lim_Nm))
    der(1, 'a_cruise_ms', 'm/s', 'Seyir irtifasında ses hızı', ...
        'Speed of sound at cruise altitude', ...
        {'h_cruise_m'}, 'a = \sqrt{1.4\,R\,T},\quad T = 288.15 - 0.0065\,h,\quad R = 287.05', ...
        @(v) gbd.phys.isa(v.h_cruise_m))
    % NaN when the cruise speed alone reaches the tip limit (M_tip_max a <= V)
    der(1, 'n_prop_max_rpm', 'rpm', 'İzin verilen azami pervane devri', ...
        'Maximum allowed propeller speed', ...
        {'M_tip_max', 'a_cruise_ms', 'V_cruise_kmh', 'D_prop_m', 'n_cruise_pct'}, ...
        ['n_{prop,max} = \frac{60\sqrt{(M_{tip,max}\,a)^2 - V^2}}{\pi D\,(n_{cr}/100)},\quad ' ...
         'V = \frac{V_{cruise}}{3.6}'], ...
        @(v) tipLimitedSpeed(v.M_tip_max * v.a_cruise_ms, v.V_cruise_kmh / 3.6, v.D_prop_m) ...
             / (v.n_cruise_pct / 100))
    der(1, 'i_min', '–', 'En düşük dişli oranı', 'Minimum gear ratio', ...
        {'n_out_rpm', 'n_prop_max_rpm'}, 'i_{min} = \frac{n_{out}}{n_{prop,max}}', ...
        @(v) v.n_out_rpm / v.n_prop_max_rpm)

    % ---- Step 2: secondary data
    num(2, 'n_prop_rpm', 'rpm', 'Pervane devri', 'Propeller speed', [], 300, 6000)
    num(2, 'prop_mass_kg', 'kg', 'Pervane kütlesi', 'Propeller mass', [], 1, 1500)
    num(2, 'prop_Ip_kgm2', 'kg·m²', 'Pervane kutupsal atalet momenti', ...
        'Propeller polar moment of inertia', [], 0.01, 5000)
    num(2, 'prop_blades', '–', 'Pervane kanat sayısı', 'Number of propeller blades', [], 2, 8)
    % a plausibility minimum: a propeller without thrust would size a thrust bearing that
    % carries nothing
    num(2, 'thrust_N', 'N', 'Pervane itkisi (iki yönde)', 'Propeller thrust (either direction)', ...
        20000, 100, 200000)
    num(2, 'L10_req_h', 'h', 'İstenen rulman ömrü (L10)', 'Required bearing life (L10)', ...
        12000, 500, 100000)
    % the choice ids carry the contact fatigue limit sigma_Hlim in MPa (carburized steel)
    pick(2, 'gear_steel', 'Dişli çeliği (σHlim, MPa)', 'Gear steel (σHlim, MPa)', ...
        {'carb_1500', 'carb_1300'}, [])
    % planet load sharing K_gamma is tabulated for 3-5 planets (legacy rgb_inputs, AGMA 6123-C16)
    num(2, 'planet_counts', '–', 'Aranacak planet sayıları', 'Planet counts to search', ...
        [3 4 5], 3, 5)

    % ---- Step 2: derived
    der(2, 'i_total', '–', 'Toplam dişli oranı', 'Overall gear ratio', ...
        {'n_out_rpm', 'n_prop_rpm'}, 'i = \frac{n_{out}}{n_{prop}}', ...
        @(v) v.n_out_rpm / v.n_prop_rpm)
    der(2, 'T_prop_Nm', 'N·m', 'Pervane mili torku (kalkış)', 'Propeller shaft torque (take-off)', ...
        {'P_TO_kW', 'n_prop_rpm'}, 'T_{prop} = \frac{1000\,P_{TO}}{2\pi\,n_{prop}/60}', ...
        @(v) 1000 * v.P_TO_kW / gbd.phys.rpm2rads(v.n_prop_rpm))
    der(2, 'M_tip_cruise', '–', 'Seyirde pervane uç Mach sayısı', ...
        'Propeller tip Mach number in cruise', ...
        {'D_prop_m', 'n_prop_rpm', 'n_cruise_pct', 'V_cruise_kmh', 'a_cruise_ms'}, ...
        'M_{tip} = \frac{\sqrt{(\pi D\,n_{prop}\,(n_{cr}/100)/60)^2 + V^2}}{a}', ...
        @(v) sqrt((pi * v.D_prop_m * v.n_prop_rpm * (v.n_cruise_pct / 100) / 60)^2 ...
                  + (v.V_cruise_kmh / 3.6)^2) / v.a_cruise_ms)
    der(2, 'M_tip_static', '–', 'Statik pervane uç Mach sayısı (ISA, deniz seviyesi)', ...
        'Static propeller tip Mach number (ISA sea level)', ...
        {'D_prop_m', 'n_prop_rpm'}, ...
        'M_{tip,0} = \frac{\pi D\,n_{prop}/60}{a_0},\quad a_0 = a(h = 0)', ...
        @(v) (pi * v.D_prop_m * v.n_prop_rpm / 60) / gbd.phys.isa(0))
    % 2.5 rad/s yaw with 1.0 rad/s pitch: turboprop-from-turboshaft requirement LD-05
    der(2, 'M_gyro_Nm', 'N·m', 'Jiroskopik moment (pervane)', 'Gyroscopic moment (propeller)', ...
        {'prop_Ip_kgm2', 'n_prop_rpm'}, ...
        ['M_{gyro} = I_p\,\omega_{prop}\sqrt{\Omega_{yaw}^2 + \Omega_{pitch}^2},\quad ' ...
         '\Omega_{yaw} = 2.5,\; \Omega_{pitch} = 1.0\ \mathrm{rad/s}'], ...
        @(v) v.prop_Ip_kgm2 * gbd.phys.rpm2rads(v.n_prop_rpm) * hypot(2.5, 1.0))

    % ---- Step 3: constraints and objective
    num(3, 'm_max_kg', 'kg', 'Dişli kutusu kütle üst sınırı', 'Gearbox mass limit', 100, 5, 5000)
    num(3, 'SH_min', '–', 'En düşük çukurlaşma emniyet katsayısı S_H', ...
        'Minimum pitting safety factor S_H', 1.2, 1, 3)
    num(3, 'SF_min', '–', 'En düşük diş dibi eğilme emniyet katsayısı S_F', ...
        'Minimum tooth root bending safety factor S_F', 1.5, 1, 3)
    pick(3, 'objective', 'Optimizasyon hedefi', 'Optimization objective', {'min_mass'}, 'min_mass')
    ].';

rules = [
    % ---- whole numbers
    wholeRule('prop_blades')
    wholeRule('planet_counts')

    % ---- the maximum continuous power is at most the take-off power
    boundRule('P_MC_kW', '<=', {'P_TO_kW'}, @(v) v.P_TO_kW, ...
        @(v, f) sprintf('kalkış gücünü aşıyor (P_TO_kW = %s)', f.val('P_TO_kW')), ...
        @(v, f) sprintf('exceeds the take-off power (P_TO_kW = %s)', f.val('P_TO_kW')))

    % ---- the cruise speed alone must stay below the tip Mach limit: V < M_tip_max a
    boundRule('V_cruise_kmh', '<', {'M_tip_max', 'a_cruise_ms'}, @(v) 3.6 * v.M_tip_max * v.a_cruise_ms, ...
        @(v, f) sprintf(['uç Mach sınırıyla çelişiyor: seyir hızı tek başına sınıra ulaşıyor ' ...
            '(V/a = %s ≥ M_tip_max = %s; a = %s), hiçbir pervane devri sınırı sağlamaz'], ...
            f.num(v.V_cruise_kmh / 3.6 / v.a_cruise_ms), f.val('M_tip_max'), f.val('a_cruise_ms')), ...
        @(v, f) sprintf(['conflicts with the tip Mach limit: the cruise speed alone reaches it ' ...
            '(V/a = %s ≥ M_tip_max = %s; a = %s), so no propeller speed meets the limit'], ...
            f.num(v.V_cruise_kmh / 3.6 / v.a_cruise_ms), f.val('M_tip_max'), f.val('a_cruise_ms')))

    % ---- the propeller speed: M1 ratio range, tip Mach in cruise, static tip Mach
    boundRule('n_prop_rpm', '>=', {'n_out_rpm'}, @(v) v.n_out_rpm / M1_RATIO_MAX, ...
        @(v, f) sprintf('M1''in en büyük dişli oranını aşıyor (i = n_out_rpm/n_prop_rpm = %s > %s)', ...
            f.num(v.n_out_rpm / v.n_prop_rpm), f.num(M1_RATIO_MAX)), ...
        @(v, f) sprintf('needs a gear ratio above the largest of M1 (i = n_out_rpm/n_prop_rpm = %s > %s)', ...
            f.num(v.n_out_rpm / v.n_prop_rpm), f.num(M1_RATIO_MAX)))
    boundRule('n_prop_rpm', '<=', {'n_out_rpm'}, @(v) v.n_out_rpm / M1_RATIO_MIN, ...
        @(v, f) sprintf('M1''in en küçük dişli oranının altında kalıyor (i = n_out_rpm/n_prop_rpm = %s < %s)', ...
            f.num(v.n_out_rpm / v.n_prop_rpm), f.num(M1_RATIO_MIN)), ...
        @(v, f) sprintf('needs a gear ratio below the smallest of M1 (i = n_out_rpm/n_prop_rpm = %s < %s)', ...
            f.num(v.n_out_rpm / v.n_prop_rpm), f.num(M1_RATIO_MIN)))
    boundRule('n_prop_rpm', '<=', {'n_prop_max_rpm'}, @(v) v.n_prop_max_rpm, ...
        @(v, f) [sprintf('uç Mach sınırıyla çelişiyor (M_tip_max = %s', f.val('M_tip_max')) ...
            atSpeed('; bu devirde seyirde M_tip = %s', v.M_tip_cruise, f) ')'], ...
        @(v, f) [sprintf('conflicts with the tip Mach limit (M_tip_max = %s', f.val('M_tip_max')) ...
            atSpeed('; at this speed the cruise tip Mach is %s', v.M_tip_cruise, f) ')'])
    % n_static_max: the speed at which the static tip Mach reaches its optional limit
    boundRule('n_prop_rpm', '<=', {'M_tip_static_max', 'D_prop_m'}, ...
        @(v) v.M_tip_static_max * gbd.phys.isa(0) * 60 / (pi * v.D_prop_m), ...
        @(v, f) [sprintf('statik uç Mach sınırıyla çelişiyor (M_tip_static_max = %s', ...
            f.val('M_tip_static_max')) atSpeed('; bu devirde M_tip_static = %s', v.M_tip_static, f) ')'], ...
        @(v, f) [sprintf('conflicts with the static tip Mach limit (M_tip_static_max = %s', ...
            f.val('M_tip_static_max')) atSpeed('; at this speed M_tip_static = %s', v.M_tip_static, f) ')'])

    % ---- Plan 1 designs the M1 architecture only
    choiceRule('axis_layout', {'offset'}, 'M1 kaçık eksen ister; eş eksenli mimariler Plan 2''de', ...
        'M1 needs an offset propeller axis; coaxial architectures come in Plan 2')
    ].';
end

function e = num(step, id, unit, tr, en, default, lo, hi)
% A number input of the given step.
e = entry(id, inputKind(step), step, unit, tr, en, 'number', {}, default, lo, hi, {}, '', []);
end

function e = pick(step, id, tr, en, choices, default)
% A choice input of the given step; its value is one of the choices (char).
e = entry(id, inputKind(step), step, '', tr, en, 'choice', choices, default, [], [], {}, '', []);
end

function e = der(step, id, unit, tr, en, depends, tex, compute)
% A derived value shown in the given step.
e = entry(id, 'derived', step, unit, tr, en, 'number', {}, [], [], [], depends, tex, compute);
end

function k = inputKind(step)
kinds = {'driver', 'secondary', 'constraint'};
k = kinds{step};
end

function e = entry(id, kind, step, unit, tr, en, type, choices, default, lo, hi, depends, tex, compute)
e = struct('id', id, 'kind', kind, 'step', step, 'unit', unit, 'label_tr', tr, ...
    'label_en', en, 'type', type, 'choices', {choices}, 'default', {default}, 'lo', lo, ...
    'hi', hi, 'depends', {depends}, 'formula_tex', tex, 'compute', compute);
end

function r = wholeRule(id)
% Every element of number input id must be a whole number.
r = rule(id, 'whole', '', {}, [], {}, '', '');
end

function r = boundRule(id, op, depends, bound, tr, en)
% Number input id op bound(v), op one of '>=', '>', '<=', '<'.
r = rule(id, 'bound', op, depends, bound, {}, tr, en);
end

function r = choiceRule(id, allowed, tr, en)
% Choice input id must be one of allowed.
r = rule(id, 'choice', '', {}, [], allowed, tr, en);
end

function r = rule(id, kind, op, depends, bound, allowed, tr, en)
r = struct('id', id, 'kind', kind, 'op', op, 'depends', {depends}, 'bound', bound, ...
    'allowed', {allowed}, 'reason_tr', tr, 'reason_en', en);
end

function n = tipLimitedSpeed(w_max, V, D)
% Propeller speed [rpm] at which the helical tip speed sqrt((pi D n/60)^2 + V^2) equals
% w_max [m/s]; NaN when the flight speed V [m/s] alone reaches w_max, as then no speed
% meets the limit (a real NaN, never the complex root).
r = w_max^2 - V^2;
if r > 0
    n = 60 * sqrt(r) / (pi * D);
else
    n = NaN;
end
end

function s = atSpeed(fmt, x, f)
% The tip Mach at the entered speed for a conflict text; left out while it is unknown
% (a speed outside its static range).
if isfinite(x)
    s = sprintf(fmt, f.num(x));
else
    s = '';
end
end
