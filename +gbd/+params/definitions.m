function [defs, rules] = definitions()
%DEFINITIONS Parameter definitions of the gearbox designer, one entry per parameter.
%   [defs, rules] = gbd.params.definitions()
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
%     depends      ids the bound, or the allowed list of a choice rule, is computed
%                  from. The rule does not apply while one of them is unfilled or an
%                  optional input not given, and a bound is unknown while one is in
%                  conflict. The conflict names the inputs behind them. {} for the other
%                  kinds. They stand for inputs of the step of id or an earlier one
%                  (directly or through derived values): the conflict then falls on id,
%                  the input of the later step, and the app, which keeps the steps after
%                  an incomplete one closed, never locks the step a rule's input is
%                  entered in (ConflictTest checks it)
%     bound        @(v) ... value of the bound; [] for the other kinds
%     allowed      choices a 'choice' rule allows: a cellstr, or @(v) ... computing the
%                  cellstr from the current values (depends then lists what it reads);
%                  {} for the other kinds
%     reason_tr, reason_en   why the value breaks the rule: @(v, f) text for a bound and
%                  for a choice rule that computes its allowed list, f.num(x) giving a
%                  number and f.val(id) a value with its unit, both in the number format
%                  of the text's language f.lang (gbd.ui.fmt); for such a choice rule the
%                  text is all that follows the value, what to choose or change included
%                  (left out when f.advice is false: Registry.explain).
%                  Text for a choice rule with a fixed list, after which the registry
%                  names the choices to choose from; '' for a whole number (the registry
%                  words it)
%
%   Units: power kW, shaft speed rpm, lengths m, airspeed km/h, altitude m. The
%   formulas convert: W = 1000 kW, m/s = (km/h)/3.6, rad/s = rpm 2 pi/60. Speeds of
%   sound come from gbd.phys.isa (ISA troposphere); the static tip Mach uses the ISA
%   sea-level value gbd.phys.isa(0). n_cruise_pct is the propeller speed in cruise as a
%   percentage of the rated propeller speed n_prop_rpm: the tip Mach limit holds in
%   cruise, at that speed.
%
%   Flat rating: temperatures are in °C, the hottest day dT_hot_C as its difference from
%   the ISA temperature at the airfield altitude h_TO_m. The rating flat_pct lowers the
%   take-off power to P_rated_kW and the certified torque limit to T_lim_rated_Nm by the
%   same share; the torques that size the gearbox (T_TO_Nm, T_MC_Nm, T_design_Nm,
%   T_prop_Nm) come from them. Without a rating (NaN) every value is that of the engine's
%   own rating. The range of ratings the aircraft allows, flat_pct_min to flat_pct_max,
%   and the power the engine gives on the hottest day come from gbd.phys.flatRating.
%
%   The architectures come from gbd.arch.catalog: architecture is 'auto' (every
%   architecture that passes the screening) or a code of the catalog. The axis and the
%   rotation asked for ('any' asks for none) decide which architectures are selectable
%   (gbd.arch.selectable), and the propeller speed must give a ratio inside the hull of
%   their ratio windows (gbd.arch.hull).

defs = [
    % ---- Step 1: design drivers
    pick(1, 'engine_id', 'Motor', 'Engine', {'study_t700', 'pt6a_1971', 't56_a1', 'ct7_9', 'custom'}, [])
    num(1, 'P_TO_kW', 'kW', 'Kalkış gücü', 'Take-off power', [], 50, 12000)
    num(1, 'P_MC_kW', 'kW', 'Azami sürekli güç', 'Maximum continuous power', [], 50, 12000)
    num(1, 'n_out_rpm', 'rpm', 'Motor çıkış mili anma devri', ...
        'Engine output shaft rated speed', [], 2000, 60000)
    % optional (NaN: not given); the torque range spans the power and speed ranges
    num(1, 'T_lim_Nm', 'N·m', 'Motorun sertifikalı tork sınırı (çıkış mili)', ...
        'Certified engine torque limit (output shaft)', NaN, 5, 60000)
    num(1, 'K_transient', '–', 'Anlık aşırı yük katsayısı (tork)', ...
        'Transient overload factor (torque)', 1.375, 1, 2)
    % flat rating (gbd.phys.flatRating): what the aircraft asks of the engine, and the
    % rating chosen. The power the aircraft needs, the engine's corner temperature and
    % the rating are optional (NaN: not given); the hot day and the airfield start at
    % ISA sea level. The ranges are those of the flat rating plan (docs/plans/
    % 2026-12-11-plan-flat-rating.md, Task 2): the power that of P_TO_kW; the corners of
    % the type certificates, 26.1-73 °C (EASA TCDS IM.E.008, PDF p. 15) and 33-41 °C
    % (EASA TCDS IM.E.010, PDF p. 24), lie inside -10-80 °C, and the largest reduction
    % of the real examples, 40.3 % (data/flat_rating_examples.csv), inside 0-60 %
    num(1, 'P_req_kW', 'kW', 'Uçağın kalkışta istediği mil gücü', ...
        'Take-off shaft power the aircraft needs', NaN, 50, 12000)
    num(1, 'dT_hot_C', '°C', 'Bu gücün korunacağı en sıcak gün (ISA + ΔT)', ...
        'Hottest day the power must hold on (ISA + ΔT)', 0, 0, 50)
    num(1, 'h_TO_m', 'm', 'Kalkış pisti basınç irtifası', 'Take-off airfield pressure altitude', ...
        0, 0, 4500)
    num(1, 'T_corner_C', '°C', 'Motorun bugünkü flat rating sıcaklığı (köşe)', ...
        'Engine''s present flat rating temperature (corner)', NaN, -10, 80)
    num(1, 'flat_pct', '%', 'Flat rating: güç indirimi', 'Flat rating: power reduction', NaN, 0, 60)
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
    num(1, 'MTOW_kg', 'kg', 'Azami kalkış kütlesi', 'Maximum take-off mass', [], 100, 250000)
    % 'any': either axis will do
    pick(1, 'axis_layout', 'Pervane ekseni yerleşimi', 'Propeller axis layout', ...
        {'offset', 'coaxial', 'any'}, [])
    % optional (NaN: not given); the architectures with an offset axis select among the
    % designs whose axis offset is at least this (gbd.arch.catalog: reads)
    num(1, 'offset_min_mm', 'mm', 'En küçük eksen kaçıklığı (kaçık mimariler)', ...
        'Minimum axis offset (offset architectures)', NaN, 1, 2000)
    % 'any': either direction will do
    pick(1, 'prop_rotation', 'Pervane dönüş yönü (motor çıkış miline göre)', ...
        'Propeller direction of rotation (relative to the engine output shaft)', ...
        {'same', 'opposite', 'any'}, 'any')
    % 'auto' designs every architecture that passes the screening; a code forces one
    pick(1, 'architecture', 'Mimari', 'Architecture', [{'auto'}, {gbd.arch.catalog().code}], 'auto')
    pick(1, 'prop_config', 'Pervane düzeni', 'Propeller configuration', ...
        {'tractor', 'pusher'}, [])

    % ---- Step 1: derived
    der(1, 'omega_out_rads', 'rad/s', 'Çıkış mili açısal hızı', 'Output shaft angular speed', ...
        {'n_out_rpm'}, '\omega_{out} = \frac{2\pi\,n_{out}}{60}', ...
        @(v) gbd.phys.rpm2rads(v.n_out_rpm))
    % the flat-rated power sizes the gearbox; P_TO_kW stays the engine's own rating. A
    % rating not given (NaN) leaves the power, and every torque below, as P_TO_kW gives it
    der(1, 'P_rated_kW', 'kW', 'Flat-rated kalkış gücü', 'Flat-rated take-off power', ...
        {'P_TO_kW', 'flat_pct'}, 'P_{rated} = P_{TO}\,(1 - r_{flat}/100)', ...
        @(v) rated(v.P_TO_kW, v.flat_pct))
    der(1, 'T_TO_Nm', 'N·m', 'Kalkış torku (çıkış mili)', 'Take-off torque (output shaft)', ...
        {'P_rated_kW', 'omega_out_rads'}, 'T_{TO} = \frac{1000\,P_{rated}}{\omega_{out}}', ...
        @(v) 1000 * v.P_rated_kW / v.omega_out_rads)
    % a flat rating below the maximum continuous power caps it too
    der(1, 'T_MC_Nm', 'N·m', 'Azami sürekli tork (çıkış mili)', ...
        'Maximum continuous torque (output shaft)', ...
        {'P_MC_kW', 'P_rated_kW', 'omega_out_rads'}, ...
        'T_{MC} = \frac{1000\,\min(P_{MC},\, P_{rated})}{\omega_{out}}', ...
        @(v) 1000 * min(v.P_MC_kW, v.P_rated_kW) / v.omega_out_rads)
    % decision of the flat rating plan: the rating lowers the certified torque limit by
    % the same share, so the margin between the rating and the limit stays. NaN while
    % the limit is not given
    der(1, 'T_lim_rated_Nm', 'N·m', 'Flat-rated tork sınırı (çıkış mili)', ...
        'Flat-rated torque limit (output shaft)', ...
        {'T_lim_Nm', 'flat_pct'}, 'T_{lim,rated} = T_{lim}\,(1 - r_{flat}/100)', ...
        @(v) rated(v.T_lim_Nm, v.flat_pct))
    % max ignores a NaN limit (not given): the take-off torque is then the design torque.
    % It reads the limit and the rating, not T_lim_rated_Nm, whose NaN the registry would
    % carry into it as a value that cannot be computed
    der(1, 'T_design_Nm', 'N·m', 'Tasarım torku (çıkış mili)', 'Design torque (output shaft)', ...
        {'T_TO_Nm', 'T_lim_Nm', 'flat_pct'}, ...
        'T_{design} = \max(T_{TO},\, T_{lim,rated}),\quad T_{lim,rated} = T_{lim}\,(1 - r_{flat}/100)', ...
        @(v) max(v.T_TO_Nm, rated(v.T_lim_Nm, v.flat_pct)))
    % the range of ratings the aircraft allows (gbd.phys.flatRating): the smallest that
    % holds the power on the hottest day, a corner not given taken as 15 °C (ISA sea
    % level: not flat rated); the largest that keeps the power the aircraft needs, NaN
    % while that is not given
    der(1, 'flat_pct_min', '%', 'Flat rating: en küçük indirim (en sıcak gün için)', ...
        'Flat rating: smallest reduction (for the hottest day)', ...
        {'P_TO_kW', 'T_corner_C', 'dT_hot_C', 'h_TO_m'}, ...
        ['r_{flat,min} = \max(0,\, 100\,(1 - P_{hot}/P_{TO})),\quad P_{hot} = \min(P_{TO},\, ' ...
         '\delta\,P_{TO}\,(1 - k\,(T_{ISA} + \Delta T_{hot} - T_c))),\quad \delta = p(h_{TO})/p_0'], ...
        @(v) pctMin(v.P_TO_kW, v.T_corner_C, v.dT_hot_C, v.h_TO_m))
    der(1, 'flat_pct_max', '%', 'Flat rating: en büyük indirim (uçağın istediği güç için)', ...
        'Flat rating: largest reduction (for the power the aircraft needs)', ...
        {'P_TO_kW', 'P_req_kW'}, 'r_{flat,max} = 100\,(1 - P_{req}/P_{TO})', ...
        @(v) pctMax(v.P_TO_kW, v.P_req_kW))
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
    % the choice ids carry the contact fatigue limit sigma_Hlim in MPa (carburized steel);
    % each is a quality grade of ISO 6336-5 with both limits (gbd.arch.gearSteels)
    pick(2, 'gear_steel', 'Dişli çeliği (kalite sınıfı, σHlim ve σFlim)', ...
        'Gear steel (quality grade, σHlim and σFlim)', ...
        {'carb_1500', 'carb_1300'}, [])
    % planet load sharing K_gamma is tabulated for 3-5 planets (legacy rgb_inputs, AGMA 6123-C16)
    num(2, 'planet_counts', '–', 'Aranacak planet sayıları', 'Planet counts to search', ...
        [3 4 5], 3, 5)
    % the tooth of the first stage of M1 (gbd.arch.catalog: reads): helical with the helix
    % angle of the study, 15 deg, or spur, 0 deg; a spur stage keeps every other factor of
    % the helical one (gbd.arch.m1.toLegacyInputs)
    pick(2, 'stage1_tooth', 'M1 birinci kademe dişi', 'M1 first-stage teeth', ...
        {'helical', 'spur'}, 'helical')

    % ---- Step 2: derived
    der(2, 'i_total', '–', 'Toplam dişli oranı', 'Overall gear ratio', ...
        {'n_out_rpm', 'n_prop_rpm'}, 'i = \frac{n_{out}}{n_{prop}}', ...
        @(v) v.n_out_rpm / v.n_prop_rpm)
    der(2, 'T_prop_Nm', 'N·m', 'Pervane mili torku (kalkış)', 'Propeller shaft torque (take-off)', ...
        {'P_rated_kW', 'n_prop_rpm'}, 'T_{prop} = \frac{1000\,P_{rated}}{2\pi\,n_{prop}/60}', ...
        @(v) 1000 * v.P_rated_kW / gbd.phys.rpm2rads(v.n_prop_rpm))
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
    % 2.5 rad/s yaw with 1.0 rad/s pitch: turboprop-from-turboshaft requirement LD-05, the
    % rates of CS 23.371(a)(2). The couple is I_p ω Ω for three or more evenly spaced
    % blades and at most twice it, 2 I_p ω Ω, for two blades (AMC 23.371: EASA CS-23,
    % Amendment 4, PDF p. 178): k_B = 2 for B = prop_blades = 2, else 1
    der(2, 'M_gyro_Nm', 'N·m', 'Jiroskopik moment (pervane)', 'Gyroscopic moment (propeller)', ...
        {'prop_Ip_kgm2', 'n_prop_rpm', 'prop_blades'}, ...
        ['M_{gyro} = k_B\,I_p\,\omega_{prop}\sqrt{\Omega_{yaw}^2 + \Omega_{pitch}^2},\quad ' ...
         '\Omega_{yaw} = 2.5,\; \Omega_{pitch} = 1.0\ \mathrm{rad/s},\quad k_B = 2\ (B = 2),\ ' ...
         'k_B = 1\ (B > 2)'], ...
        @(v) (1 + (v.prop_blades == 2)) * v.prop_Ip_kgm2 * gbd.phys.rpm2rads(v.n_prop_rpm) * hypot(2.5, 1.0))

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

    % ---- flat rating (gbd.phys.flatRating). The power the aircraft needs is at most what
    % the engine gives on the hottest day, P_avail,hot = P_TO (1 - flat_pct_min/100) (its
    % status 'insufficient' otherwise); the rating lies between the smallest reduction
    % that holds the power on that day and the largest that keeps the power the aircraft
    % needs, which applies once that is given. The most the engine gives is rounded down,
    % as its advice shows it, so the two never read equal while they conflict
    boundRule('P_req_kW', '<=', {'P_TO_kW', 'flat_pct_min'}, @(v) v.P_TO_kW * (1 - v.flat_pct_min / 100), ...
        @(v, f) sprintf('motor en sıcak günde (%s) en çok %s kW verebilir', hotDay(v, f), ...
            f.hi(v.P_TO_kW * (1 - v.flat_pct_min / 100))), ...
        @(v, f) sprintf('on the hottest day (%s) the engine gives at most %s kW', hotDay(v, f), ...
            f.hi(v.P_TO_kW * (1 - v.flat_pct_min / 100))))
    boundRule('flat_pct', '>=', {'flat_pct_min'}, @(v) v.flat_pct_min, ...
        @(v, f) heldReason(v, f), @(v, f) heldReason(v, f))
    boundRule('flat_pct', '<=', {'P_TO_kW', 'P_req_kW'}, @(v) pctMax(v.P_TO_kW, v.P_req_kW), ...
        @(v, f) sprintf('flat-rated güç %s kW, uçağın istediği %s''ın altında kalır', ...
            f.num(v.P_TO_kW * (1 - v.flat_pct / 100)), f.val('P_req_kW')), ...
        @(v, f) sprintf('the flat-rated power, %s kW, stays below the %s the aircraft needs', ...
            f.num(v.P_TO_kW * (1 - v.flat_pct / 100)), f.val('P_req_kW')))

    % ---- the cruise speed alone must stay below the tip Mach limit: V < M_tip_max a
    boundRule('V_cruise_kmh', '<', {'M_tip_max', 'a_cruise_ms'}, @(v) 3.6 * v.M_tip_max * v.a_cruise_ms, ...
        @(v, f) sprintf(['uç Mach sınırıyla çelişiyor: seyir hızı tek başına sınıra ulaşıyor ' ...
            '(V/a = %s ≥ M_tip_max = %s; a = %s), hiçbir pervane devri sınırı sağlamaz'], ...
            f.num(v.V_cruise_kmh / 3.6 / v.a_cruise_ms), f.val('M_tip_max'), f.val('a_cruise_ms')), ...
        @(v, f) sprintf(['conflicts with the tip Mach limit: the cruise speed alone reaches it ' ...
            '(V/a = %s ≥ M_tip_max = %s; a = %s), so no propeller speed meets the limit'], ...
            f.num(v.V_cruise_kmh / 3.6 / v.a_cruise_ms), f.val('M_tip_max'), f.val('a_cruise_ms')))

    % ---- the propeller speed: the ratio hull of the architectures, tip Mach in cruise,
    % static tip Mach. The ratio i = n_out_rpm/n_prop_rpm must lie in the hull of the
    % ratio windows of the architectures the design may take (gbd.arch.hull: the
    % selectable ones for auto, else the forced one); a ratio in a gap between two
    % windows is inside the hull, and the screening of the run reports it.
    boundRule('n_prop_rpm', '>=', {'n_out_rpm', 'architecture', 'axis_layout', 'prop_rotation'}, ...
        @(v) v.n_out_rpm / gbd.arch.hull(v.architecture, v.axis_layout, v.prop_rotation, 'hi'), ...
        @(v, f) hullReason(v, f), @(v, f) hullReason(v, f))
    boundRule('n_prop_rpm', '<=', {'n_out_rpm', 'architecture', 'axis_layout', 'prop_rotation'}, ...
        @(v) v.n_out_rpm / gbd.arch.hull(v.architecture, v.axis_layout, v.prop_rotation, 'lo'), ...
        @(v, f) hullReason(v, f), @(v, f) hullReason(v, f))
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
    % a sonic tip at take-off, M_tip_static = 1, whether or not that limit is given: the
    % speed 60 a(0)/(pi D_prop_m) itself is not allowed; the reason gives M_tip_static at
    % the speed entered, as the other tip rules do
    boundRule('n_prop_rpm', '<', {'D_prop_m'}, @(v) 60 * gbd.phys.isa(0) / (pi * v.D_prop_m), ...
        @(v, f) ['statik uç Mach 1''e ulaşıyor (ses üstü uç hızı' ...
            atSpeed('; bu devirde M_tip_static = %s', v.M_tip_static, f) ')'], ...
        @(v, f) ['the static tip Mach number reaches 1 (supersonic tip speed' ...
            atSpeed('; at this speed M_tip_static = %s', v.M_tip_static, f) ')'])

    % ---- the architecture: auto while some architecture gives the propeller axis and
    % rotation asked for, or one of those (gbd.arch.allowedChoices)
    choiceRule('architecture', @(v) gbd.arch.allowedChoices(v.axis_layout, v.prop_rotation), ...
        {'axis_layout', 'prop_rotation'}, @(v, f) architectureReason(v, f), ...
        @(v, f) architectureReason(v, f))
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

function r = choiceRule(id, allowed, depends, tr, en)
% Choice input id must be one of allowed: a cellstr (depends {}, tr and en texts), or
% @(v) ... computing it from the values of depends (tr and en @(v, f) texts).
r = rule(id, 'choice', '', depends, [], allowed, tr, en);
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

function y = rated(x, pct)
% A power or torque x of the engine under the flat rating pct [%]: x itself while no
% rating is given (pct NaN), so the values of a design without one stay as they were.
if isnan(pct)
    y = x;
else
    y = x * (1 - pct / 100);
end
end

function p = pctMin(P_TO, T_corner, dT_hot, h)
% The smallest rating reduction [%] that holds the power P_TO [kW] on the hottest day
% ISA + dT_hot [°C] at the airfield altitude h [m], the engine's corner T_corner [°C]
% (NaN: 15 °C): pct_min of gbd.phys.flatRating, which needs no power of the aircraft.
R = gbd.phys.flatRating(P_TO, T_corner, NaN, dT_hot, h, NaN);
p = R.pct_min;
end

function p = pctMax(P_TO, P_req)
% The largest rating reduction [%] that keeps the power P_req [kW] the aircraft needs,
% pct_max of gbd.phys.flatRating, 100 (1 - P_req/P_TO); NaN while P_req is not given.
p = 100 * (1 - P_req / P_TO);
end

function s = isaText(dT, f)
% A day ISA + dT [°C] for a conflict text: 'ISA+19 °C', 'ISA−3 °C' below ISA.
if dT < 0
    s = sprintf('ISA−%s °C', f.num(-dT));
else
    s = sprintf('ISA+%s °C', f.num(dT));
end
end

function s = hotDay(v, f)
% The hottest day asked for, with the airfield altitude when it is above sea level.
s = isaText(v.dT_hot_C, f);
if v.h_TO_m > 0
    s = sprintf('%s, %s m', s, f.num(v.h_TO_m));
end
end

function s = heldReason(v, f)
% Why the rating flat_pct is too small, in the language of f: the hottest day the rating
% holds the power on (gbd.phys.flatRating, T_corner_new_dT) against the one asked for;
% the first left out when the rating is no valid reduction.
R = gbd.phys.flatRating(v.P_TO_kW, v.T_corner_C, NaN, v.dT_hot_C, v.h_TO_m, v.flat_pct);
tr = strcmp(f.lang, 'tr');
if isnan(R.T_corner_new_dT)
    if tr
        s = sprintf('bu oranla motor gücü istenen en sıcak günde (%s) korunmaz', hotDay(v, f));
    else
        s = sprintf('at this rating the engine does not hold its power on the hottest day asked for (%s)', ...
            hotDay(v, f));
    end
elseif tr
    s = sprintf('bu oranla motor gücü ancak %s''ye kadar korur; istenen en sıcak gün %s', ...
        isaText(R.T_corner_new_dT, f), hotDay(v, f));
else
    s = sprintf('at this rating the engine holds its power only up to %s; the hottest day asked for is %s', ...
        isaText(R.T_corner_new_dT, f), hotDay(v, f));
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

function s = hullReason(v, f)
% Why the ratio of the propeller speed is outside the ratio hull, in the language of f:
% the ratio (two decimals, more when two would read as inside the hull:
% gbd.arch.ratioText), the architectures behind the hull and the hull as the screening
% writes windows (gbd.arch.windowText: three decimals rounded inward, a whole end
% without them). With auto the hull is that
% of the selectable architectures ("i = 133,33, seçilebilir mimarilerin (M0, M1, M2, M3,
% M4) oran pencerelerinin zarfı 2 – 100 dışında"); a forced architecture is named as the
% forced one with its own window, whether or not the axis and rotation asked for make it
% selectable ("i = 12,94, zorlanan mimarinin (M4) oran penceresi 2,566 – 10 dışında").
hull = [gbd.arch.hull(v.architecture, v.axis_layout, v.prop_rotation, 'lo'), ...
    gbd.arch.hull(v.architecture, v.axis_layout, v.prop_rotation, 'hi')];
i = gbd.arch.ratioText(v.n_out_rpm / v.n_prop_rpm, hull, f.lang);
window = gbd.arch.windowText(hull, f.lang);
[lo, hi] = deal(extractBefore(window, ' – '), extractAfter(window, ' – '));
tr = strcmp(f.lang, 'tr');
if ~strcmp(v.architecture, 'auto')
    if tr
        s = sprintf('i = %s, zorlanan mimarinin (%s) oran penceresi %s – %s dışında', ...
            i, v.architecture, lo, hi);
    else
        s = sprintf('i = %s, outside the ratio window of the forced architecture (%s), %s – %s', ...
            i, v.architecture, lo, hi);
    end
    return
end
codes = strjoin(gbd.arch.selectable(v.axis_layout, v.prop_rotation), ', ');
if tr
    s = sprintf('i = %s, seçilebilir mimarilerin (%s) oran pencerelerinin zarfı %s – %s dışında', ...
        i, codes, lo, hi);
else
    s = sprintf('i = %s, outside the hull of the ratio windows of the selectable architectures (%s), %s – %s', ...
        i, codes, lo, hi);
end
end

function s = architectureReason(v, f)
% Why the architecture does not fit the propeller axis and rotation asked for, then what
% to choose or change, in the language of f; without the latter when f.advice is false
% (Registry.explain, whose fixes say what to change). A forced architecture names itself
% and each property that does not match ("M1 kaçık eksen ister; axis_layout = coaxial ile
% çelişiyor"); auto, which conflicts only when no architecture is selectable, names the
% axis and the rotation asked for.
tr = strcmp(f.lang, 'tr');
advise = ~isfield(f, 'advice') || f.advice;
codes = gbd.arch.selectable(v.axis_layout, v.prop_rotation);
if strcmp(v.architecture, 'auto')
    if tr
        s = sprintf('axis_layout = %s ve prop_rotation = %s ile seçilebilir mimari yok', ...
            v.axis_layout, v.prop_rotation);
        advice = '; axis_layout ya da prop_rotation değiştirin';
    else
        s = sprintf('no architecture is selectable with axis_layout = %s and prop_rotation = %s', ...
            v.axis_layout, v.prop_rotation);
        advice = '; change axis_layout or prop_rotation';
    end
    if advise
        s = [s advice];
    end
    return
end
a = gbd.arch.byCode(gbd.arch.catalog(), v.architecture);
does = {};                                  % what the architecture needs or does
asked = {};                                 % the values asked for against it
if ~any(strcmp(v.axis_layout, {'any', a.axis}))
    does{end + 1} = propertyText('axis', a.axis, tr);
    asked{end + 1} = ['axis_layout = ' v.axis_layout];
end
if ~any(strcmp(v.prop_rotation, {'any', a.rotation}))
    does{end + 1} = propertyText('rotation', a.rotation, tr);
    asked{end + 1} = ['prop_rotation = ' v.prop_rotation];
end
if tr
    s = sprintf('%s %s; %s ile çelişiyor', a.code, strjoin(does, ' ve '), strjoin(asked, ' ve '));
    if ~advise
        return
    elseif isempty(codes)
        s = [s '. axis_layout ya da prop_rotation değiştirin'];
    else
        s = sprintf('%s. Otomatik ya da şunlardan birini seçin: %s', s, strjoin(codes, ', '));
    end
else
    s = sprintf('%s %s; conflicts with %s', a.code, strjoin(does, ' and '), strjoin(asked, ' and '));
    if ~advise
        return
    elseif isempty(codes)
        s = [s '. Change axis_layout or prop_rotation'];
    else
        s = sprintf('%s. Choose automatic or one of these: %s', s, strjoin(codes, ', '));
    end
end
end

function s = propertyText(what, value, tr)
% What an architecture with the axis or the rotation value needs or does, in Turkish
% (tr) or English.
switch [what ' ' value]
    case 'axis offset'
        t = {'kaçık eksen ister', 'needs an offset propeller axis'};
    case 'axis coaxial'
        t = {'eş eksen ister', 'needs a coaxial propeller axis'};
    case 'rotation opposite'
        t = {'pervaneyi motor çıkış miline göre ters döndürür', ...
            'turns the propeller opposite to the engine output shaft'};
    case 'rotation same'
        t = {'pervaneyi motor çıkış miline göre aynı yönde döndürür', ...
            'turns the propeller in the same direction as the engine output shaft'};
    otherwise
        error('gbd:params:definitions', 'gbd.arch.catalog: unknown %s %s.', what, value);
end
s = t{2 - tr};
end
