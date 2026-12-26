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
%                  rules that read it do not apply.
%     lo, hi       static range of a number input: broad plausibility bounds, not the
%                  realism bands of the libraries; [] for choices and derived values.
%                  A value outside is kept and reported as a conflict.
%     depends      ids a derived value is computed from; {} for inputs
%     formula_tex  formula of a derived value, LaTeX math without $ delimiters; '' for inputs
%     compute      @(v) ... of a derived value, v being the struct of current values;
%                  [] for inputs
%     vector       true for a number input that holds a row of numbers: planet_counts and
%                  the steps of the mission (mission_t, mission_T, ...); any other number
%                  is a scalar
%
%   rules is a 1xM struct array of the checks beyond the static ranges, with the fields
%     id           input that is checked; a value that breaks the rule is a conflict of id
%     kind         'whole' (every element a whole number), 'bound' (value op bound),
%                  'choice' (one of allowed), 'check' (a condition on the whole value) or
%                  'needed' (data that is missing: no conflict, gbd.params.Registry missing)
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
%     bound        @(v) ... value of the bound; of a check: whether the value keeps it;
%                  of a needed rule: whether the data is missing now; [] for the other
%                  kinds
%     allowed      choices a 'choice' rule allows: a cellstr, or @(v) ... computing the
%                  cellstr from the current values (depends then lists what it reads);
%                  {} for the other kinds
%     reason_tr, reason_en   why the value breaks the rule, in whole sentences: @(v, f) text for a bound and
%                  for a choice rule that computes its allowed list, f.num(x) giving a
%                  number and f.val(id) a value with its unit, both in the number format
%                  of the text's language f.lang (gbd.ui.fmt); for such a choice rule the
%                  text is all that follows the value, what to choose or change included
%                  (left out when f.advice is false: Registry.explain).
%                  Text for a choice rule with a fixed list, after which the registry
%                  names the choices to choose from; '' for a whole number (the registry
%                  words it); of a check the reason with what to do, as for such a choice
%                  rule; of a needed rule why the data is needed, @() text
%     where_tr, where_en   of a needed rule, @() text: where one usually finds the data and
%                  what to do without it; [] for the other kinds
%     ways         of a needed rule: how it can be met, a cellstr of 'enter' (a value),
%                  'estimate' (the app estimates it from other inputs), 'continuous' (the
%                  whole life at the maximum continuous torque) and 'left_out' (go on
%                  without it); {} for the other kinds
%     lacks        of a needed rule with the way 'estimate': @(v) the ids of the inputs the
%                  estimate still needs; [] otherwise
%     blocks       of a needed rule: true when no run starts without the data; false when
%                  the run leaves out what needs it
%
%   Data of the engine, the aircraft and the propeller: every value comes from the engine's
%   own documents (gbd.lib.engineData), from the user, or, where a published method exists,
%   from an estimate with the design's own values, which a derived value takes while the
%   input is not given:
%     K_use          K_transient, else the engine's transient torque limit over its design
%                    torque, else 1.25 (14 CFR 23.361(c)(1), turboprops; no limit of the
%                    engine)
%     thrust_use_N   thrust_N, else the thrust of an ideal propeller at the design power
%                    standing at sea level, an upper bound (gbd.phys.discThrust)
%     prop_Ip_use    prop_Ip_kgm2, else 0.40 m D^2/12, an estimate (gbd.phys.propInertia)
%     M_1P_use_Nm    M_1P_Nm, else the largest estimate of gbd.arch.onePOf from the aircraft
%                    and the propeller; 0 when the 1P moment is left out (onep_mode)
%     gyro_yaw_use, gyro_pitch_use, gyro_nz_use   the manoeuvre given, else the one of the
%                    rules of the aircraft's category (gbd.lib.gyroCase)
%   What has no such method is missing until it is given or left out (the needed rules).
%   No value of the T700 example is a default: they are the example's own rows.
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
    pick(1, 'engine_id', 'Motor', 'Engine', engineChoices(), [])
    num(1, 'P_TO_kW', 'kW', 'Kalkış gücü', 'Take-off power', [], 50, 12000)
    num(1, 'P_MC_kW', 'kW', 'Azami sürekli güç', 'Maximum continuous power', [], 50, 12000)
    % the turbine of a small engine turns fast: 80,000 rpm at 90 kW (UST Magazine 31, p. 66)
    num(1, 'n_out_rpm', 'rpm', 'Motor çıkış devri (anma)', 'Engine output speed (rated)', [], 2000, 100000)
    % the speed limits of the engine or its propeller, optional; published ones reach
    % 115.8 % for a moment (data/engine_data.csv)
    num(1, 'n_over_pct', '%', 'Kısa süreli devir sınırı', 'Short-time speed limit', NaN, 100, 150)
    num(1, 'n_cont_pct', '%', 'Sürekli devir sınırı', 'Continuous speed limit', NaN, 100, 120)
    % optional (NaN: not given); the torque range spans the power and speed ranges
    num(1, 'T_lim_Nm', 'N·m', 'Sertifikalı tork sınırı', 'Certified torque limit', NaN, 5, 60000)
    % optional: with K_transient not given, it gives the overload factor (K_use)
    num(1, 'T_transient_Nm', 'N·m', 'Kısa süreli tork sınırı', 'Short-time torque limit', NaN, 5, 120000)
    num(1, 'K_transient', '–', 'Kısa süreli tork katsayısı', 'Short-time torque factor', NaN, 1, 2)
    % flat rating (gbd.phys.flatRating): what the aircraft asks of the engine, and the
    % rating chosen. The power the aircraft needs, the engine's corner temperature and
    % the rating are optional (NaN: not given); the hot day and the airfield start at
    % ISA sea level. The ranges: the power that of P_TO_kW; the corners of
    % the type certificates, 26.1-73 °C (EASA TCDS IM.E.008, PDF p. 15) and 33-41 °C
    % (EASA TCDS IM.E.010, PDF p. 24), lie inside -10-80 °C, and the largest reduction
    % of the real examples, 40.3 % (data/flat_rating_examples.csv), inside 0-60 %
    num(1, 'P_req_kW', 'kW', 'Uçağın istediği kalkış gücü', 'Take-off power needed', NaN, 50, 12000)
    num(1, 'dT_hot_C', '°C', 'En sıcak gün (ISA + ΔT)', 'Hottest day (ISA + ΔT)', 0, 0, 50)
    num(1, 'h_TO_m', 'm', 'Kalkış pistinin irtifası', 'Take-off airfield altitude', ...
        0, 0, 4500)
    num(1, 'T_corner_C', '°C', 'Köşe sıcaklığı', 'Corner temperature', NaN, -10, 80)
    num(1, 'flat_pct', '%', 'Flat rating: gücü kısma oranı', 'Flat rating: power reduction', NaN, 0, 60)
    num(1, 'D_prop_m', 'm', 'Pervane çapı', 'Propeller diameter', [], 0.5, 6.5)
    num(1, 'M_tip_max', '–', 'Seyirde uç Mach sınırı', 'Cruise tip Mach limit', [], 0.5, 1)
    % optional (NaN: not given); a design driver like M_tip_max, which it stands beside
    num(1, 'M_tip_static_max', '–', 'Kalkışta uç Mach sınırı', 'Take-off tip Mach limit', NaN, 0.5, 0.95)
    num(1, 'n_cruise_pct', '%', 'Seyirdeki pervane devri', 'Propeller speed in cruise', 100, 50, 100)
    num(1, 'V_cruise_kmh', 'km/h', 'Seyir hızı', 'Cruise speed', [], 50, 950)
    % the altitude range is the validity range of gbd.phys.isa (troposphere)
    num(1, 'h_cruise_m', 'm', 'Seyir irtifası', 'Cruise altitude', [], 0, 11000)
    num(1, 'MTOW_kg', 'kg', 'Azami kalkış kütlesi', 'Maximum take-off mass', [], 100, 250000)
    % the aircraft of the 1P estimate (gbd.arch.onePOf), optional
    num(1, 'S_wing_m2', 'm²', 'Kanat alanı', 'Wing area', NaN, 1, 1000)
    num(1, 'b_wing_m', 'm', 'Kanat açıklığı', 'Wing span', NaN, 2, 100)
    num(1, 'V_climb_kmh', 'km/h', 'Tırmanış hızı', 'Climb speed', ...
        NaN, 50, 950)
    % 'any': either axis will do
    pick(1, 'axis_layout', 'Pervane ekseninin yeri', 'Propeller axis position', ...
        {'offset', 'coaxial', 'any'}, [])
    % optional (NaN: not given); the architectures with an offset axis select among the
    % designs whose axis offset is at least this (gbd.arch.catalog: reads)
    num(1, 'offset_min_mm', 'mm', 'En küçük eksen kaçıklığı', 'Smallest axis offset', NaN, 1, 2000)
    % 'any': either direction will do
    pick(1, 'prop_rotation', 'Pervanenin dönüş yönü', 'Propeller rotation', ...
        {'same', 'opposite', 'any'}, 'any')
    % 'auto' designs every architecture that passes the screening; a code forces one
    pick(1, 'architecture', 'Dişli düzeni', 'Gear arrangement', [{'auto'}, {gbd.arch.catalog().code}], 'auto')
    pick(1, 'prop_config', 'Pervanenin konumu', 'Propeller position', ...
        {'tractor', 'pusher'}, [])

    % ---- Step 1: derived
    der(1, 'omega_out_rads', 'rad/s', 'Motor çıkış milinin açısal hızı', 'Angular speed of the engine output shaft', ...
        {'n_out_rpm'}, '\omega_{out} = \frac{2\pi\,n_{out}}{60}', ...
        @(v) gbd.phys.rpm2rads(v.n_out_rpm))
    % the flat-rated power sizes the gearbox; P_TO_kW stays the engine's own rating. A
    % rating not given (NaN) leaves the power, and every torque below, as P_TO_kW gives it
    der(1, 'P_rated_kW', 'kW', 'Kullanılan kalkış gücü', 'Take-off power used', ...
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
    % the flat rating lowers the certified torque limit by
    % the same share, so the margin between the rating and the limit stays. NaN while
    % the limit is not given
    der(1, 'T_lim_rated_Nm', 'N·m', 'Kısılmış tork sınırı', 'Reduced torque limit', ...
        {'T_lim_Nm', 'flat_pct'}, 'T_{lim,rated} = T_{lim}\,(1 - r_{flat}/100)', ...
        @(v) rated(v.T_lim_Nm, v.flat_pct))
    % max ignores a NaN limit (not given): the take-off torque is then the design torque.
    % It reads the limit and the rating, not T_lim_rated_Nm, whose NaN the registry would
    % carry into it as a value that cannot be computed
    der(1, 'T_design_Nm', 'N·m', 'Tasarım torku (çıkış mili)', 'Design torque (output shaft)', ...
        {'T_TO_Nm', 'T_lim_Nm', 'flat_pct'}, ...
        'T_{design} = \max(T_{TO},\, T_{lim,rated}),\quad T_{lim,rated} = T_{lim}\,(1 - r_{flat}/100)', ...
        @(v) max(v.T_TO_Nm, rated(v.T_lim_Nm, v.flat_pct)))
    % the transient torque limit over the design torque; a flat rating lowers both by the
    % same share. The arrows of the formula: the next one while a value is not given
    der(1, 'K_use', '–', 'Kullanılan kısa süreli tork katsayısı', 'Short-time torque factor used', ...
        {'K_transient', 'T_transient_Nm', 'T_design_Nm', 'flat_pct'}, ...
        ['K_{use} = K_{tr} \rightarrow \frac{T_{tr,lim}\,(1 - r_{flat}/100)}{T_{design}} ' ...
         '\rightarrow 1.25'], ...
        @(v) overload(v.K_transient, rated(v.T_transient_Nm, v.flat_pct), v.T_design_Nm))
    % the range of ratings the aircraft allows (gbd.phys.flatRating): the smallest that
    % holds the power on the hottest day, a corner not given taken as 15 °C (ISA sea
    % level: not flat rated); the largest that keeps the power the aircraft needs, NaN
    % while that is not given
    der(1, 'flat_pct_min', '%', 'Flat rating: en küçük kısma oranı', 'Flat rating: smallest reduction', ...
        {'P_TO_kW', 'T_corner_C', 'dT_hot_C', 'h_TO_m'}, ...
        ['r_{flat,min} = \max(0,\, 100\,(1 - P_{hot}/P_{TO})),\quad P_{hot} = \min(P_{TO},\, ' ...
         '\delta\,P_{TO}\,(1 - k\,(T_{ISA} + \Delta T_{hot} - T_c))),\quad \delta = p(h_{TO})/p_0'], ...
        @(v) pctMin(v.P_TO_kW, v.T_corner_C, v.dT_hot_C, v.h_TO_m))
    der(1, 'flat_pct_max', '%', 'Flat rating: en büyük kısma oranı', 'Flat rating: largest reduction', ...
        {'P_TO_kW', 'P_req_kW'}, 'r_{flat,max} = 100\,(1 - P_{req}/P_{TO})', ...
        @(v) pctMax(v.P_TO_kW, v.P_req_kW))
    der(1, 'a_cruise_ms', 'm/s', 'Seyir irtifasındaki ses hızı', 'Speed of sound at cruise altitude', ...
        {'h_cruise_m'}, 'a = \sqrt{1.4\,R\,T},\quad T = 288.15 - 0.0065\,h,\quad R = 287.05', ...
        @(v) gbd.phys.isa(v.h_cruise_m))
    % NaN when the cruise speed alone reaches the tip limit (M_tip_max a <= V)
    der(1, 'n_prop_max_rpm', 'rpm', 'İzin verilen en yüksek pervane devri', 'Highest allowed propeller speed', ...
        {'M_tip_max', 'a_cruise_ms', 'V_cruise_kmh', 'D_prop_m', 'n_cruise_pct'}, ...
        ['n_{prop,max} = \frac{60\sqrt{(M_{tip,max}\,a)^2 - V^2}}{\pi D\,(n_{cr}/100)},\quad ' ...
         'V = \frac{V_{cruise}}{3.6}'], ...
        @(v) tipLimitedSpeed(v.M_tip_max * v.a_cruise_ms, v.V_cruise_kmh / 3.6, v.D_prop_m) ...
             / (v.n_cruise_pct / 100))
    der(1, 'i_min', '–', 'En küçük dişli oranı', 'Smallest gear ratio', ...
        {'n_out_rpm', 'n_prop_max_rpm'}, 'i_{min} = \frac{n_{out}}{n_{prop,max}}', ...
        @(v) v.n_out_rpm / v.n_prop_max_rpm)

    % ---- Step 2: secondary data
    num(2, 'n_prop_rpm', 'rpm', 'Pervane devri', 'Propeller speed', [], 300, 6000)
    num(2, 'prop_mass_kg', 'kg', 'Pervane kütlesi', 'Propeller mass', [], 1, 1500)
    num(2, 'prop_Ip_kgm2', 'kg·m²', 'Pervanenin atalet momenti', 'Propeller moment of inertia', NaN, 0.01, 5000)
    num(2, 'prop_blades', '–', 'Pal sayısı', 'Number of blades', [], 2, 8)
    num(2, 'prop_chord_mm', 'mm', 'Pal genişliği', 'Blade width', NaN, 20, 1500)
    num(2, 'prop_cg_mm', 'mm', 'Flanştan ağırlık merkezine', 'Flange to centre of gravity', NaN, 1, 2000)
    % a plausibility minimum: a propeller without thrust would size a thrust bearing that
    % carries nothing
    num(2, 'thrust_N', 'N', 'Pervane itkisi', 'Propeller thrust', ...
        NaN, 100, 200000)
    % the mission: steps of equal length in every row (gbd.arch.missionOf), or the whole
    % life at the maximum continuous torque
    pick(2, 'mission_mode', 'Görev profili', 'Mission profile', {'given', 'continuous'}, 'given')
    row(2, 'mission_t', '–', 'Adımların süre payları', 'Time shares of the steps', NaN, 0, 1)
    row(2, 'mission_T', '–', 'Adımların tork payları', 'Torque shares of the steps', NaN, 0, 1)
    row(2, 'mission_F_N', 'N', 'Adımlardaki itki', 'Thrust in the steps', NaN, 0, 200000)
    row(2, 'mission_V_kmh', 'km/h', 'Adımlardaki uçuş hızı', 'Airspeed in the steps', ...
        NaN, 0, 950)
    row(2, 'mission_h_m', 'm', 'Adımlardaki irtifa', 'Altitude in the steps', ...
        NaN, 0, 11000)
    % the steady 1P moment in the fatigue of the propeller shaft
    pick(2, 'onep_mode', 'Mil yorulmasında 1P momenti', '1P moment in shaft fatigue', {'given', 'left_out'}, 'given')
    num(2, 'M_1P_Nm', 'N·m', 'Pervanenin 1P momenti', '1P moment of the propeller', NaN, 0, 200000)
    % the cyclic bending moment the maker built the shaft for, weight and 1P moment together,
    % optional: the fatigue of the shaft takes it when it is the larger one
    % (gbd.arch.layout.propMoments)
    num(2, 'M_shaft_Nm', 'N·m', 'Milin tasarım eğilme momenti', 'Design bending moment of the shaft', NaN, 1, 500000)
    % the manoeuvre of the limit load by the rules the aircraft is built to; its rates and
    % load factor are optional: not given, they are those of the rules (gbd.lib.gyroCase)
    pick(2, 'aircraft_category', 'Uçağın sınıfı', 'Aircraft category', {'auto', 'cs23', 'cs25'}, 'auto')
    num(2, 'gyro_yaw_rads', 'rad/s', 'Manevrada sapma hızı', 'Yaw rate in the manoeuvre', NaN, 0, 10)
    num(2, 'gyro_pitch_rads', 'rad/s', 'Manevrada yunuslama hızı', 'Pitch rate in the manoeuvre', ...
        NaN, 0, 10)
    num(2, 'gyro_nz', '–', 'Manevrada yük katsayısı', 'Load factor in the manoeuvre', NaN, 0, 10)
    % the designer's wish: no default
    num(2, 'L10_req_h', 'h', 'İstenen rulman ömrü (L10)', 'Required bearing life (L10)', ...
        [], 500, 100000)
    % the layout, optional: not given, it follows from the design's own shaft and bearings
    % (gbd.arch.layout.overhang, propSpan, stageSpan)
    num(2, 'overhang_mm', 'mm', 'Rulmandan ağırlık merkezine', 'Bearing to centre of gravity', NaN, 1, 2000)
    num(2, 'span_prop_mm', 'mm', 'Pervane milinin rulman mesafesi', 'Bearing span, propeller shaft', NaN, 20, 2000)
    num(2, 'span_stage_mm', 'mm', 'Birinci kademede ek mesafe', 'Extra span in the first stage', NaN, 1, 500)
    % the choice ids carry the contact fatigue limit sigma_Hlim in MPa (carburized steel);
    % each is a quality grade of ISO 6336-5 with both limits (gbd.arch.gearSteels)
    pick(2, 'gear_steel', 'Dişli çeliği', 'Gear steel', ...
        {'carb_1500', 'carb_1300'}, [])
    % the materials of the main parts: the app chooses, or the user (gbd.mat.choose)
    materials()
    % planet load sharing K_gamma is known for 3-5 planets (gbd.arch.stage.loadSharing)
    row(2, 'planet_counts', '–', 'Denenecek planet sayıları', 'Planet counts to try', ...
        [3 4 5], 3, 5)
    % the load of the most loaded planet over the mean one, for each count the searches can
    % try; the defaults and their sources: gbd.arch.stage.loadSharing
    num(2, 'K_gamma_3', '–', '3 planette yük paylaşımı', 'Load sharing with 3 planets', sharing(3), 1, 2)
    num(2, 'K_gamma_4', '–', '4 planette yük paylaşımı', 'Load sharing with 4 planets', sharing(4), 1, 2)
    num(2, 'K_gamma_5', '–', '5 planette yük paylaşımı', 'Load sharing with 5 planets', sharing(5), 1, 2)
    % the tooth of the first stage of M1 (gbd.arch.catalog: reads): helical with the helix
    % angle of the example, 15 deg, or spur, 0 deg; a spur stage keeps every other factor of
    % the helical one (gbd.arch.m1.toLegacyInputs)
    pick(2, 'stage1_tooth', 'M1 birinci kademenin dişi', 'Teeth of the M1 first stage', ...
        {'helical', 'spur'}, 'helical')
    % the bearing of the planets on their pins in every planetary stage: rollers rated by
    % ISO 281 (planet_bearing) or an oil film (gbd.arch.stage.plainPlanetarySize)
    pick(2, 'planet_bearing', 'Planet yatağı', 'Planet bearing', {'roller', 'plain'}, 'roller')
    % the first module the searches try: ISO 54 below the 2 mm the example starts at
    % (gbd.arch.baseInputs)
    num(2, 'm_min_mm', 'mm', 'En küçük normal modül', 'Smallest normal module', 2, 1, 2)
    % the face width over the gear diameter in every stage: not given, the app searches it
    % (gbd.arch.stage.widths, gbd.goal.everyWidth); 0.8 is the ratio of the T700 example
    num(2, 'face_width_ratio', '–', 'Diş genişliği oranı', 'Face width ratio', NaN, 0.4, 1)
    % the thickness of the gear bodies, optional: not given, the app takes that of its rules
    % (data/cad/geometry.csv; gbd.arch.baseInputs, gbd.arch.stage.ringMass)
    num(2, 'planet_rim_m', '–', 'Planet jantının kalınlığı (modül)', 'Rim thickness of the planets (modules)', NaN, 1, 12)
    num(2, 'ring_rim_m', '–', 'Halka jantının kalınlığı (modül)', 'Rim thickness of the ring gear (modules)', NaN, 1, 20)
    num(2, 'web_ratio', '–', 'Perde kalınlığı oranı', 'Web thickness ratio', NaN, 0.05, 1)

    % ---- Step 2: derived
    der(2, 'i_total', '–', 'Toplam dişli oranı', 'Overall gear ratio', ...
        {'n_out_rpm', 'n_prop_rpm'}, 'i = \frac{n_{out}}{n_{prop}}', ...
        @(v) v.n_out_rpm / v.n_prop_rpm)
    der(2, 'T_prop_Nm', 'N·m', 'Pervane mili torku (kalkış)', 'Propeller shaft torque (take-off)', ...
        {'P_rated_kW', 'n_prop_rpm'}, 'T_{prop} = \frac{1000\,P_{rated}}{2\pi\,n_{prop}/60}', ...
        @(v) 1000 * v.P_rated_kW / gbd.phys.rpm2rads(v.n_prop_rpm))
    der(2, 'M_tip_cruise', '–', 'Seyirde uç Mach sayısı', 'Cruise tip Mach number', ...
        {'D_prop_m', 'n_prop_rpm', 'n_cruise_pct', 'V_cruise_kmh', 'a_cruise_ms'}, ...
        'M_{tip} = \frac{\sqrt{(\pi D\,n_{prop}\,(n_{cr}/100)/60)^2 + V^2}}{a}', ...
        @(v) sqrt((pi * v.D_prop_m * v.n_prop_rpm * (v.n_cruise_pct / 100) / 60)^2 ...
                  + (v.V_cruise_kmh / 3.6)^2) / v.a_cruise_ms)
    der(2, 'M_tip_static', '–', 'Kalkışta uç Mach sayısı', 'Take-off tip Mach number', ...
        {'D_prop_m', 'n_prop_rpm'}, ...
        'M_{tip,0} = \frac{\pi D\,n_{prop}/60}{a_0},\quad a_0 = a(h = 0)', ...
        @(v) (pi * v.D_prop_m * v.n_prop_rpm / 60) / gbd.phys.isa(0))
    % the values used while an input is not given (header)
    der(2, 'thrust_use_N', 'N', 'Kullanılan en büyük itki', 'Largest thrust used', ...
        {'thrust_N', 'T_design_Nm', 'omega_out_rads', 'D_prop_m'}, ...
        ['F_{use} = F_{thrust} \rightarrow (2\,\rho_0\,A\,P^2)^{1/3},\quad A = \frac{\pi D^2}{4},' ...
         '\quad P = T_{design}\,\omega_{out}'], ...
        @(v) given(v.thrust_N, standingThrust(v.T_design_Nm * v.omega_out_rads, v.D_prop_m)))
    der(2, 'prop_Ip_use', 'kg·m²', 'Kullanılan atalet momenti', 'Moment of inertia used', {'prop_Ip_kgm2', 'prop_mass_kg', 'D_prop_m'}, ...
        'I_{use} = I_p \rightarrow 0.40\,\frac{m_p D^2}{12}', ...
        @(v) given(v.prop_Ip_kgm2, gbd.phys.propInertia(v.prop_mass_kg, v.D_prop_m)))
    % the largest moment over the flight, of two methods and, without the blade width, three
    % widths (gbd.arch.onePOf); NaN while an input it needs is not given
    der(2, 'M_1P_use_Nm', 'N·m', 'Kullanılan 1P momenti', '1P moment used', ...
        {'onep_mode', 'M_1P_Nm', 'T_design_Nm', 'omega_out_rads', 'n_prop_rpm', 'D_prop_m', ...
         'prop_blades', 'prop_chord_mm', 'MTOW_kg', 'S_wing_m2', 'b_wing_m', 'V_climb_kmh', ...
         'mission_T', 'mission_V_kmh', 'mission_h_m'}, ...
        'M_{use} = M_{1P} \rightarrow \max_j M_{1P,est}(P_j, V_j, h_j)', ...
        @(v) onePUsed(v.onep_mode, v.M_1P_Nm, struct('T_design_Nm', v.T_design_Nm, ...
            'omega_out_rads', v.omega_out_rads, 'n_prop_rpm', v.n_prop_rpm, 'D_prop_m', v.D_prop_m, ...
            'prop_blades', v.prop_blades, 'prop_chord_mm', v.prop_chord_mm, 'MTOW_kg', v.MTOW_kg, ...
            'S_wing_m2', v.S_wing_m2, 'b_wing_m', v.b_wing_m, 'V_climb_kmh', v.V_climb_kmh, ...
            'mission_T', v.mission_T, 'mission_V_kmh', v.mission_V_kmh, 'mission_h_m', v.mission_h_m)))
    % the manoeuvre the design takes: what is given, else the rules of the aircraft's category
    der(2, 'gyro_yaw_use', 'rad/s', 'Kullanılan sapma hızı', 'Yaw rate used', ...
        {'gyro_yaw_rads', 'aircraft_category', 'MTOW_kg'}, ...
        '\Omega_{yaw,use} = \Omega_{yaw} \rightarrow 2.5\ (CS\ 23),\ 1.5\ (CS\ 25)', ...
        @(v) gbd.lib.gyroCase(struct('gyro_yaw_rads', v.gyro_yaw_rads, ...
            'aircraft_category', v.aircraft_category, 'MTOW_kg', v.MTOW_kg)).yaw)
    der(2, 'gyro_pitch_use', 'rad/s', 'Kullanılan yunuslama hızı', 'Pitch rate used', ...
        {'gyro_pitch_rads', 'aircraft_category', 'MTOW_kg'}, ...
        '\Omega_{pitch,use} = \Omega_{pitch} \rightarrow 1.0', ...
        @(v) gbd.lib.gyroCase(struct('gyro_pitch_rads', v.gyro_pitch_rads, ...
            'aircraft_category', v.aircraft_category, 'MTOW_kg', v.MTOW_kg)).pitch)
    der(2, 'gyro_nz_use', '–', 'Kullanılan yük katsayısı', 'Load factor used', ...
        {'gyro_nz', 'aircraft_category', 'MTOW_kg'}, ...
        'n_{use} = n_z \rightarrow 2.5\ (CS\ 23),\ 3.2\ (CS\ 25)', ...
        @(v) gbd.lib.gyroCase(struct('gyro_nz', v.gyro_nz, ...
            'aircraft_category', v.aircraft_category, 'MTOW_kg', v.MTOW_kg)).nz)
    % the yaw and pitch rates of the manoeuvre (gyro_yaw_use, gyro_pitch_use). The couple
    % is I_p ω Ω for three or more evenly spaced blades and at most twice it, 2 I_p ω Ω, for two blades (AMC 23.371: EASA CS-23,
    % Amendment 4, PDF p. 178): k_B = 2 for B = prop_blades = 2, else 1
    der(2, 'M_gyro_Nm', 'N·m', 'Pervanenin jiroskopik momenti', 'Gyroscopic moment of the propeller', ...
        {'prop_Ip_use', 'n_prop_rpm', 'prop_blades', 'gyro_yaw_use', 'gyro_pitch_use'}, ...
        ['M_{gyro} = k_B\,I_{use}\,\omega_{prop}\sqrt{\Omega_{yaw,use}^2 + \Omega_{pitch,use}^2},\quad ' ...
         'k_B = 2\ (B = 2),\ k_B = 1\ (B > 2)'], ...
        @(v) (1 + (v.prop_blades == 2)) * v.prop_Ip_use * gbd.phys.rpm2rads(v.n_prop_rpm) ...
             * hypot(v.gyro_yaw_use, v.gyro_pitch_use))

    % ---- Step 3: constraints and objective
    num(3, 'SH_min', '–', 'En küçük çukurlaşma emniyeti', 'Smallest pitting safety factor', ...
        gbd.audit.limit('pitting', 'N'), 1, 3)
    num(3, 'SF_min', '–', 'En küçük diş dibi emniyeti', 'Smallest root safety factor', ...
        gbd.audit.limit('root_endless', 'N'), 1, 3)
    % read only with plain planet bearings; the default is the limit of a copper-lead
    % lining in general machinery (ISO 7902-3:2026, Table 3), the calculator's
    num(3, 'p_plain_MPa', 'MPa', 'Kaymalı yatak, basınç sınırı', 'Plain bearing pressure limit', ...
        gbd.calc.plainbearing.limits().p_lim_MPa.cu_pb, 1, 20)
    % read only with plain planet bearings: the one inlet temperature of the design, taken
    % by the sizing, the losses, the plain bearing page and the lubrication page; the
    % default is the plain bearing page's
    num(3, 'T_oil_in_C', '°C', 'Kaymalı yatak, yağ girişi', 'Plain bearing oil inlet', ...
        gbd.calc.plainbearing.limits().T_en_C, 40, 100)
    % read only with plain planet bearings: the limit of the oil leaving them, at the rated
    % load; the default is that of general machinery (ISO 7902-3:2026, Table 4). The upper
    % end is the hottest oil of NASA's planet bearing test (NTRS 20010033258, PDF p. 6:
    % about 120 °C at the inlet and at most 30 °C more at the outlet)
    num(3, 'T_oil_out_C', '°C', 'Kaymalı yatak, yağ çıkış sınırı', 'Plain bearing oil outlet limit', ...
        gbd.calc.plainbearing.limits().T_force_C, 60, 150)
    % the running conditions the bearing lives rest on (gbd.arch.stage.rollerCase,
    % gbd.calc.bearing.designSets); the first is read only with roller planet bearings
    num(3, 'planet_play_um', 'µm', 'Planet yatağının en küçük boşluğu', 'Smallest planet bearing clearance', 5, 0, 100)
    num(3, 'case_tilt_mrad', 'mrad', 'Rulmanların gövdeden gelen eğikliği', 'Bearing tilt from the housing', 0.1, 0, 1)
    pick(3, 'brg_class', 'Mil rulmanlarının boşluk sınıfı', 'Clearance class of the shaft bearings', {'CN', 'C3', 'C4'}, 'CN')
    num(3, 'T_brg_C', '°C', 'Rulmanların çalışma sıcaklığı', 'Bearing running temperature', 120, 40, 150)
    pick(3, 'cleanliness', 'Yağın temizliği', 'Oil cleanliness', ...
        cellstr(unique(gbd.calc.bearing.factors().ec.class, 'stable')).', 'normal')
    % what the bearings are made of (gbd.arch.steelFactors): the default is the steel ISO 281 and
    % the catalogues count with, and so do the usual required lives; the second is read only with
    % roller planet bearings, the factor only with a steel of one's own
    pick(3, 'shaft_brg_steel', 'Mil rulmanlarının çeliği', 'Steel of the shaft bearings', gbd.calc.bearing.steel(), 'catalogue')
    pick(3, 'planet_steel', 'Planet yatağının çeliği', 'Steel of the planet bearing', gbd.calc.bearing.steel(), 'catalogue')
    num(3, 'brg_steel_a', '–', 'Kendi çeliğinin ömür katsayısı', 'Life factor of a steel not in the list', 1, 1, 20)
    % the goal of the design and its conditions (gbd.goal.spec). The lightest design is the
    % ordinary run; every other goal searches all modules and face widths (gbd.goal.search)
    pick(3, 'objective', 'Hedef', 'Goal', ...
        {'min_mass', 'efficiency', 'overhaul', 'size', 'cost', 'margin', 'quiet', 'mix'}, 'min_mass')
    pick(3, 'goal_proof', 'En hafif tasarımın kanıtı', 'Proof of the lightest design', {'part', 'complete'}, 'part')
    % how much work gbd.goal.search may take, in minutes of a usual computer (gbd.goal.seconds)
    num(3, 'goal_minutes', 'min', 'Arama süresi', 'Search time', 2, 1, 60)
    pick(3, 'goal_mass_mode', 'Kütle payı', 'Mass allowance', {'limited', 'free'}, 'limited')
    num(3, 'goal_mass_pct', '%', 'En çok ne kadar ağır olabilir', 'How much heavier it may be', 50, 0, 1000)
    num(3, 'goal_eta_min_pct', '%', 'En düşük verim', 'Lowest efficiency', NaN, 90, 100)
    num(3, 'goal_life_min_h', 'h', 'En kısa bakım aralığı', 'Shortest overhaul interval', NaN, 10, 200000)
    num(3, 'goal_D_max_mm', 'mm', 'Gövdenin en büyük çapı', 'Largest housing diameter', NaN, 50, 5000)
    num(3, 'goal_L_max_mm', 'mm', 'Gövdenin en büyük boyu', 'Largest housing length', NaN, 50, 5000)
    % minutes without oil: a condition the special cases check (gbd.goal.spec, dry_min)
    num(3, 'goal_dry_min', 'min', 'Yağsız çalışma süresi', 'Time without oil', NaN, 1, 300)
    num(3, 'goal_dry_pct', '%', 'Yağsız çalışmada güç', 'Power without oil', NaN, 1, 100)
    pick(3, 'goal_size', 'Küçük olması istenen ölçü', 'Size to keep small', {'diameter', 'length', 'offset'}, 'diameter')
    % the weights of a combined goal: a ready set with its source (gbd.goal.weights), or own ones
    pick(3, 'goal_mix', 'Birleşik hedefin ağırlıkları', 'Weights of the combined goal', ...
        {'operating', 'rotorcraft', 'own'}, 'operating')
    num(3, 'goal_w_mass', '–', 'Ağırlık: kütle', 'Weight: mass', NaN, 0, 100)
    num(3, 'goal_w_efficiency', '–', 'Ağırlık: güç kaybı', 'Weight: power loss', NaN, 0, 100)
    num(3, 'goal_w_overhaul', '–', 'Ağırlık: bakım aralığı', 'Weight: overhaul interval', NaN, 0, 100)
    num(3, 'goal_w_size', '–', 'Ağırlık: boyut', 'Weight: size', NaN, 0, 100)
    num(3, 'goal_w_cost', '–', 'Ağırlık: maliyet', 'Weight: cost', NaN, 0, 100)
    num(3, 'goal_w_margin', '–', 'Ağırlık: yük payı', 'Weight: load reserve', NaN, 0, 100)
    num(3, 'goal_w_quiet', '–', 'Ağırlık: gürültü', 'Weight: noise', NaN, 0, 100)
    ].';

rules = [
    % ---- whole numbers
    wholeRule('prop_blades')
    wholeRule('planet_counts')

    % ---- the maximum continuous power is at most the take-off power
    boundRule('P_MC_kW', '<=', {'P_TO_kW'}, @(v) v.P_TO_kW, ...
        @(v, f) sprintf('Azami sürekli güç, kalkış gücünden büyük olamaz. Kalkış gücü %s.', f.val('P_TO_kW')), ...
        @(v, f) sprintf(['The maximum continuous power cannot be above the take-off power. The take-off ' ...
            'power is %s.'], f.val('P_TO_kW')))

    % ---- the engine's limits against each other: the short-time speed at least the
    % continuous one, the transient torque at least the torque limit and the take-off torque
    boundRule('n_over_pct', '>=', {'n_cont_pct'}, @(v) v.n_cont_pct, ...
        @(v, f) sprintf('Kısa süreli devir sınırı, sürekli devir sınırından küçük olamaz. Sürekli sınır %s.', ...
            f.val('n_cont_pct')), ...
        @(v, f) sprintf(['The short-time speed limit cannot be below the continuous one. The continuous limit ' ...
            'is %s.'], f.val('n_cont_pct')))
    boundRule('T_transient_Nm', '>=', {'T_lim_Nm'}, @(v) v.T_lim_Nm, ...
        @(v, f) sprintf(['Kısa süreli tork sınırı, sertifikalı tork sınırından küçük olamaz. Sertifikalı ' ...
            'sınır %s.'], f.val('T_lim_Nm')), ...
        @(v, f) sprintf(['The short-time torque limit cannot be below the certified torque limit. The ' ...
            'certified limit is %s.'], f.val('T_lim_Nm')))
    boundRule('T_transient_Nm', '>=', {'P_TO_kW', 'omega_out_rads'}, @(v) 1000 * v.P_TO_kW / v.omega_out_rads, ...
        @(v, f) sprintf('Kısa süreli tork sınırı, kalkış torkundan küçük olamaz. Kalkış torku %s N·m.', ...
            f.lo(1000 * v.P_TO_kW / v.omega_out_rads)), ...
        @(v, f) sprintf(['The short-time torque limit cannot be below the take-off torque. The take-off ' ...
            'torque is %s N·m.'], f.lo(1000 * v.P_TO_kW / v.omega_out_rads)))

    % ---- the oil heats up in a plain planet bearing: it leaves hotter than it enters
    boundRule('T_oil_out_C', '>', {'planet_bearing', 'T_oil_in_C'}, @(v) plainInlet(v.planet_bearing, v.T_oil_in_C), ...
        @(v, f) sprintf(['Yağ yatakta ısınır, bu yüzden çıkış sınırı giriş sıcaklığının üstünde olmalı. Yağ ' ...
            'yatağa %s ile giriyor.'], f.val('T_oil_in_C')), ...
        @(v, f) sprintf(['The oil heats up in the bearing, so the outlet limit must be above the inlet ' ...
            'temperature. The oil enters at %s.'], f.val('T_oil_in_C')))

    % ---- a rim or a web too thin for the strength formulas of the teeth
    checkRule('planet_rim_m', {}, @(v) v.planet_rim_m >= 2.7, 'input_planet_rim_thin', @(v, f) {})
    checkRule('ring_rim_m', {}, @(v) v.ring_rim_m >= 3.5, 'input_ring_rim_thin', @(v, f) {})
    checkRule('web_ratio', {}, @(v) v.web_ratio >= gbd.cad.edit.rule('web_ratio_min'), 'input_web_thin', @(v, f) {})

    % ---- the climb after take-off is slower than the cruise
    boundRule('V_climb_kmh', '<=', {'V_cruise_kmh'}, @(v) v.V_cruise_kmh, ...
        @(v, f) sprintf('Tırmanış hızı, seyir hızından büyük olamaz. Seyir hızı %s.', f.val('V_cruise_kmh')), ...
        @(v, f) sprintf('The climb speed cannot be above the cruise speed. The cruise speed is %s.', ...
            f.val('V_cruise_kmh')))

    % ---- the steps of the mission: as many in every row, the time shares together 1
    % (0.2 % for rounded numbers; gbd.arch.missionOf spreads it), a torque in one of them,
    % and no thrust above the largest one
    checkRule('mission_t', {}, @(v) abs(sum(v.mission_t) - 1) <= 2e-3, 'input_mission_sum', ...
        @(v, f) {f.num(sum(v.mission_t))})
    checkRule('mission_T', {'mission_t'}, @(v) numel(v.mission_T) == numel(v.mission_t), ...
        'input_mission_length', @(v, f) {f.num(numel(v.mission_T)), f.num(numel(v.mission_t))})
    checkRule('mission_T', {}, @(v) max(v.mission_T) > 0, 'input_mission_no_torque', @(v, f) {})
    checkRule('mission_F_N', {'mission_t'}, @(v) numel(v.mission_F_N) == numel(v.mission_t), ...
        'input_mission_length', @(v, f) {f.num(numel(v.mission_F_N)), f.num(numel(v.mission_t))})
    checkRule('mission_V_kmh', {'mission_t'}, @(v) numel(v.mission_V_kmh) == numel(v.mission_t), ...
        'input_mission_length', @(v, f) {f.num(numel(v.mission_V_kmh)), f.num(numel(v.mission_t))})
    checkRule('mission_h_m', {'mission_t'}, @(v) numel(v.mission_h_m) == numel(v.mission_t), ...
        'input_mission_length', @(v, f) {f.num(numel(v.mission_h_m)), f.num(numel(v.mission_t))})
    boundRule('mission_F_N', '<=', {'thrust_use_N'}, @(v) v.thrust_use_N, ...
        @(v, f) sprintf('Bir adımın itkisi pervanenin en büyük itkisini aşıyor. En büyük itki %s.', ...
            f.val('thrust_use_N')), ...
        @(v, f) sprintf(['The thrust of a step is above the largest thrust of the propeller. The largest ' ...
            'thrust is %s.'], f.val('thrust_use_N')))

    % ---- data that is missing: first what stops a run, then what a check does without
    neededRule('mission_mode', @(v) strcmp(v.mission_mode, 'given') && (blank(v.mission_t) || blank(v.mission_T)), ...
        {'enter', 'continuous'}, [], true)
    neededRule('M_1P_Nm', @(v) strcmp(v.onep_mode, 'given') && blank(v.M_1P_Nm) && blank(v.M_1P_use_Nm), ...
        {'enter', 'estimate', 'left_out'}, @(v) onePLacks(v), true)
    neededRule('goal_w_mass', @(v) noWeights(v), {'enter'}, [], true)
    neededRule('L10_req_h', @(v) blank(v.L10_req_h), {'enter'}, [], true)
    neededRule('n_over_pct', @(v) blank(v.n_over_pct), {'enter'}, [], false)
    neededRule('n_cont_pct', @(v) blank(v.n_cont_pct), {'enter'}, [], false)
    neededRule('prop_cg_mm', @(v) blank(v.prop_cg_mm) && blank(v.overhang_mm), {'enter'}, [], false)

    % ---- flat rating (gbd.phys.flatRating). The power the aircraft needs is at most what
    % the engine gives on the hottest day, P_avail,hot = P_TO (1 - flat_pct_min/100) (its
    % status 'insufficient' otherwise); the rating lies between the smallest reduction
    % that holds the power on that day and the largest that keeps the power the aircraft
    % needs, which applies once that is given. The most the engine gives is rounded down,
    % as its advice shows it, so the two never read equal while they conflict
    boundRule('P_req_kW', '<=', {'P_TO_kW', 'flat_pct_min'}, @(v) v.P_TO_kW * (1 - v.flat_pct_min / 100), ...
        @(v, f) sprintf('Motor en sıcak günde bu kadar güç veremez. O gün (%s) en çok %s kW verebilir.', ...
            hotDay(v, f), f.hi(v.P_TO_kW * (1 - v.flat_pct_min / 100))), ...
        @(v, f) sprintf(['The engine cannot give this much power on the hottest day. On that day (%s) it ' ...
            'gives at most %s kW.'], hotDay(v, f), f.hi(v.P_TO_kW * (1 - v.flat_pct_min / 100))))
    boundRule('flat_pct', '>=', {'flat_pct_min'}, @(v) v.flat_pct_min, ...
        @(v, f) heldReason(v, f), @(v, f) heldReason(v, f))
    boundRule('flat_pct', '<=', {'P_TO_kW', 'P_req_kW'}, @(v) pctMax(v.P_TO_kW, v.P_req_kW), ...
        @(v, f) sprintf('Güç bu kadar kısılırsa uçağa yetmez. Motor %s kW verir, uçak ise %s istiyor.', ...
            f.num(v.P_TO_kW * (1 - v.flat_pct / 100)), f.val('P_req_kW')), ...
        @(v, f) sprintf(['With this reduction the power is not enough for the aircraft. The engine gives %s kW, ' ...
            'but the aircraft needs %s.'], f.num(v.P_TO_kW * (1 - v.flat_pct / 100)), f.val('P_req_kW')))

    % ---- the cruise speed alone must stay below the tip Mach limit: V < M_tip_max a
    boundRule('V_cruise_kmh', '<', {'M_tip_max', 'a_cruise_ms'}, @(v) 3.6 * v.M_tip_max * v.a_cruise_ms, ...
        @(v, f) sprintf(['Uçak bu hızda uçarken pal ucu, pervane hiç dönmese bile uç Mach sınırına ulaşır. ' ...
            'Seyir hızının Mach sayısı %s, sınır ise %s değerinde (ses hızı %s). Hiçbir pervane devri yetmez.'], ...
            f.short(v.V_cruise_kmh / 3.6 / v.a_cruise_ms, v.M_tip_max), f.val('M_tip_max'), f.val('a_cruise_ms')), ...
        @(v, f) sprintf(['At this airspeed the blade tip reaches the tip Mach limit even if the propeller does ' ...
            'not turn. The Mach number of the cruise speed is %s, the limit is %s (speed of sound %s). No ' ...
            'propeller speed can meet the limit.'], ...
            f.short(v.V_cruise_kmh / 3.6 / v.a_cruise_ms, v.M_tip_max), f.val('M_tip_max'), f.val('a_cruise_ms')))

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
        @(v, f) [sprintf('Pal ucu seyirde fazla hızlı döner. Uç Mach sayısı en çok %s olabilir', ...
            f.val('M_tip_max')) atSpeed(', bu devirde %s çıkıyor', v.M_tip_cruise, f, v.M_tip_max) '.' ...
            slower(v, ' Pervane seyirde kalkıştakinden yavaş dönüyorsa “Seyirdeki pervane devri” girdisini doldur.')], ...
        @(v, f) [sprintf('In cruise the blade tip is too fast. The tip Mach number may be at most %s', ...
            f.val('M_tip_max')) atSpeed(', and at this speed it is %s', v.M_tip_cruise, f, v.M_tip_max) '.' ...
            slower(v, ' If the propeller turns slower in cruise than at take-off, fill in “Propeller speed in cruise”.')])
    % n_static_max: the speed at which the static tip Mach reaches its optional limit
    boundRule('n_prop_rpm', '<=', {'M_tip_static_max', 'D_prop_m'}, ...
        @(v) v.M_tip_static_max * gbd.phys.isa(0) * 60 / (pi * v.D_prop_m), ...
        @(v, f) [sprintf('Uçak yerde dururken pal ucu fazla hızlı döner. Uç Mach sayısı orada en çok %s olabilir', ...
            f.val('M_tip_static_max')) atSpeed(', bu devirde %s çıkıyor', v.M_tip_static, f, v.M_tip_static_max) '.'], ...
        @(v, f) [sprintf('While the aircraft stands, the blade tip is too fast. The tip Mach number may be at most %s there', ...
            f.val('M_tip_static_max')) atSpeed(', and at this speed it is %s', v.M_tip_static, f, v.M_tip_static_max) '.'])
    % a sonic tip at take-off, M_tip_static = 1, whether or not that limit is given: the
    % speed 60 a(0)/(pi D_prop_m) itself is not allowed; the reason gives M_tip_static at
    % the speed entered, as the other tip rules do
    boundRule('n_prop_rpm', '<', {'D_prop_m'}, @(v) 60 * gbd.phys.isa(0) / (pi * v.D_prop_m), ...
        @(v, f) ['Uçak yerde dururken bile pal ucu ses hızına ulaşır. Uç Mach sayısı 1''den küçük olmalı' ...
            atSpeed(', bu devirde %s çıkıyor', v.M_tip_static, f, 1) '.'], ...
        @(v, f) ['Even while the aircraft stands, the blade tip reaches the speed of sound. The tip Mach number must be ' ...
            'below 1' atSpeed(', and at this speed it is %s', v.M_tip_static, f, 1) '.'])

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

function e = row(step, id, unit, tr, en, default, lo, hi)
% A number input of the given step that holds a row of numbers.
e = num(step, id, unit, tr, en, default, lo, hi);
e.vector = true;
end

function e = pick(step, id, tr, en, choices, default)
% A choice input of the given step; its value is one of the choices (char).
e = entry(id, inputKind(step), step, '', tr, en, 'choice', choices, default, [], [], {}, '', []);
end

function e = materials()
% The inputs that choose the materials of the main parts, one row each, and whether the app
% itself may take only what flies in such a part (gbd.mat.choose).
e = [arrayfun(@(m) pick(2, m.id, m.label_tr, m.label_en, m.values, 'auto'), gbd.mat.inputs().')
    pick(2, 'mat_flown', 'Yalnız uçuşta kanıtlanmış malzemeler', 'Only materials proven in flight', {'yes', 'no'}, 'yes')];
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
    'hi', hi, 'depends', {depends}, 'formula_tex', tex, 'compute', compute, 'vector', false);
end

function r = wholeRule(id)
% Every element of number input id must be a whole number.
r = rule(id, 'whole', '', {}, [], {}, '', '');
end

function t = slower(v, t)
% The hint t at a propeller that turns as fast in cruise as at take-off, the default; '' at another.
if v.n_cruise_pct < 100
    t = '';
end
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

function r = checkRule(id, depends, keeps, text, args)
% The whole value of number input id must keep keeps(v); the reason is the dictionary text
% of that id with the numbers args(v, f), a cell row.
say = @(v, f, lang) texts(text, lang, args(v, f));
r = rule(id, 'check', '', depends, keeps, {}, @(v, f) say(v, f, 'tr'), @(v, f) say(v, f, 'en'));
end

function K = sharing(n)
% The default load sharing factor of n planets.
[N, K] = gbd.arch.stage.loadSharing();
K = K(N == n);
end

function r = neededRule(id, lacking, ways, lacks, blocks)
% Input id is missing while lacking(v); why it is needed and where one finds it are the
% dictionary texts input_need_<id>_why and input_need_<id>_where.
r = rule(id, 'needed', '', {}, lacking, {}, @() gbd.ui.str(['input_need_' id '_why'], 'tr'), ...
    @() gbd.ui.str(['input_need_' id '_why'], 'en'));
r.where_tr = @() gbd.ui.str(['input_need_' id '_where'], 'tr');
r.where_en = @() gbd.ui.str(['input_need_' id '_where'], 'en');
[r.ways, r.lacks, r.blocks] = deal(ways, lacks, blocks);
end

function r = rule(id, kind, op, depends, bound, allowed, tr, en)
r = struct('id', id, 'kind', kind, 'op', op, 'depends', {depends}, 'bound', bound, ...
    'allowed', {allowed}, 'reason_tr', tr, 'reason_en', en, 'where_tr', [], 'where_en', [], ...
    'ways', {{}}, 'lacks', [], 'blocks', false);
end

function s = texts(id, lang, args)
% The dictionary text of id in lang with its numbers.
s = sprintf(gbd.ui.str(id, lang), args{:});
end

function tf = blank(x)
% An input unfilled or not given, a derived value that is not known.
tf = isempty(x) || (isnumeric(x) && all(isnan(x)));
end

function y = given(x, fallback)
% The value x of an input, or fallback while it is not given (NaN).
y = x;
if isnan(x)
    y = fallback;
end
end

function T = plainInlet(bearing, T_in)
% The inlet temperature T_in of the oil of plain planet bearings [°C]; 0 with rollers, which
% do not read it.
T = 0;
if strcmp(bearing, 'plain')
    T = T_in;
end
end

function K = overload(K, T_transient, T_design)
% The transient overload factor: K itself when given; else the transient torque limit over
% the design torque, at least 1; else 1.25, the factor of the mean torque of a turboprop
% installation in 14 CFR 23.361(c)(1), text before 2017 (risingup.com).
if isnan(K)
    K = 1.25;
    if ~isnan(T_transient)
        K = max(1, T_transient / T_design);
    end
end
end

function F = standingThrust(P_W, D_m)
% The thrust of an ideal propeller at the power P_W [W], standing at sea level, where the
% air is densest: no speed and no altitude gives more [N].
[~, ~, rho] = gbd.phys.isa(0);
F = gbd.phys.discThrust(P_W, D_m, 0, rho);
end

function M = onePUsed(mode, M, o)
% The 1P moment used [N·m]: 0 when it is left out, the given value M, else the estimate.
if strcmp(mode, 'left_out')
    M = 0;
elseif isnan(M)
    M = gbd.arch.onePOf(o);
end
end

function ids = onePLacks(v)
% The inputs the estimate of the 1P moment still needs; it goes without the blade width.
ids = {'MTOW_kg', 'S_wing_m2', 'b_wing_m', 'V_climb_kmh', 'D_prop_m', 'prop_blades', 'n_prop_rpm'};
ids = ids(cellfun(@(id) blank(v.(id)), ids));
end

function tf = noWeights(v)
% Whether a combined goal with the user's own weights has none above 0.
tf = false;
if strcmp(v.objective, 'mix') && strcmp(v.goal_mix, 'own')
    w = [v.goal_w_mass, v.goal_w_efficiency, v.goal_w_overhaul, v.goal_w_size, v.goal_w_cost, v.goal_w_margin, ...
        v.goal_w_quiet];
    tf = ~any(w > 0);
end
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
s = gbd.ui.isaText(dT, f.num);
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
        s = sprintf('Bu kısma oranı yetmiyor. Motor bu gücü en sıcak günde (%s) koruyamaz.', hotDay(v, f));
    else
        s = sprintf(['This reduction is not enough. The engine cannot hold this power on the hottest day ' ...
            '(%s).'], hotDay(v, f));
    end
elseif tr
    s = sprintf(['Bu kısma oranı yetmiyor. Motor bu gücü ancak %s gününe kadar korur, en sıcak gün ise ' ...
        '%s.'], isaText(R.T_corner_new_dT, f), hotDay(v, f));
else
    s = sprintf(['This reduction is not enough. The engine holds this power only up to a day of %s, but the ' ...
        'hottest day is %s.'], isaText(R.T_corner_new_dT, f), hotDay(v, f));
end
end

function s = atSpeed(fmt, x, f, limit)
% The tip Mach at the entered speed, beside its limit, for a conflict text; left out while it is unknown
% (a speed outside its static range).
if isfinite(x)
    s = sprintf(fmt, f.short(x, limit));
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
% of the selectable architectures ("Dişli oranı 133,33 olur. Seçilebilen düzenler (M0, M1,
% M2, M3, M4) yalnız 2 – 100 aralığındaki oranları verebilir."); a forced architecture is
% named as the chosen one with its own window, whether or not the axis and rotation asked
% for make it selectable ("... Seçilen düzen (M4) yalnız 2,566 – 10 aralığındaki oranları
% verebilir.").
hull = [gbd.arch.hull(v.architecture, v.axis_layout, v.prop_rotation, 'lo'), ...
    gbd.arch.hull(v.architecture, v.axis_layout, v.prop_rotation, 'hi')];
i = gbd.arch.ratioText(v.n_out_rpm / v.n_prop_rpm, hull, f.lang);
window = gbd.arch.windowText(hull, f.lang);
[lo, hi] = deal(extractBefore(window, ' – '), extractAfter(window, ' – '));
tr = strcmp(f.lang, 'tr');
if ~strcmp(v.architecture, 'auto')
    if tr
        s = sprintf(['Dişli oranı %s olur. Seçilen düzen (%s) yalnız %s – %s aralığındaki oranları ' ...
            'verebilir.'], i, v.architecture, lo, hi);
    else
        s = sprintf('The gear ratio becomes %s. The chosen arrangement (%s) gives only ratios in the range %s – %s.', ...
            i, v.architecture, lo, hi);
    end
    return
end
codes = strjoin(gbd.arch.selectable(v.axis_layout, v.prop_rotation), ', ');
if tr
    s = sprintf(['Dişli oranı %s olur. Seçilebilen düzenler (%s) yalnız %s – %s aralığındaki oranları ' ...
        'verebilir.'], i, codes, lo, hi);
else
    s = sprintf(['The gear ratio becomes %s. The arrangements that can be chosen (%s) give only ratios ' ...
        'in the range %s – %s.'], i, codes, lo, hi);
end
end

function s = architectureReason(v, f)
% Why the architecture does not fit the propeller axis and rotation asked for, then what
% to choose or change, in the language of f; without the latter when f.advice is false
% (Registry.explain, whose fixes say what to change). A forced architecture names itself
% and each property that does not match ("M1 düzeninde pervane ekseni motor ekseninden
% kaçıktır. Şu seçim buna uymuyor: axis_layout = coaxial."); auto, which conflicts only
% when no architecture is selectable, names the axis and the rotation asked for.
tr = strcmp(f.lang, 'tr');
advise = ~isfield(f, 'advice') || f.advice;
codes = gbd.arch.selectable(v.axis_layout, v.prop_rotation);
if strcmp(v.architecture, 'auto')
    if tr
        s = sprintf('Şu iki seçime birlikte uyan düzen yok: axis_layout = %s ve prop_rotation = %s.', ...
            v.axis_layout, v.prop_rotation);
        advice = ' Bu iki seçimden birini değiştir.';
    else
        s = sprintf('No arrangement fits these two choices together: axis_layout = %s and prop_rotation = %s.', ...
            v.axis_layout, v.prop_rotation);
        advice = ' Change one of these two choices.';
    end
    if advise
        s = [s advice];
    end
    return
end
a = gbd.arch.byCode(gbd.arch.catalog(), v.architecture);
does = {};                                  % what the architecture is or does, a sentence each
asked = {};                                 % the values asked for against it
if ~any(strcmp(v.axis_layout, {'any', a.axis}))
    does{end + 1} = propertyText(a.code, 'axis', a.axis, tr);
    asked{end + 1} = ['axis_layout = ' v.axis_layout];
end
if ~any(strcmp(v.prop_rotation, {'any', a.rotation}))
    does{end + 1} = propertyText(a.code, 'rotation', a.rotation, tr);
    asked{end + 1} = ['prop_rotation = ' v.prop_rotation];
end
if tr
    s = sprintf('%s Şu seçim buna uymuyor: %s.', strjoin(does, ' '), strjoin(asked, ', '));
    if ~advise
        return
    elseif isempty(codes)
        s = [s ' Pervane ekseninin yerini ya da dönüş yönünü değiştir.'];
    else
        s = sprintf('%s Otomatik seçeneğini ya da şu düzenlerden birini seç: %s.', s, strjoin(codes, ', '));
    end
else
    s = sprintf('%s This choice does not fit it: %s.', strjoin(does, ' '), strjoin(asked, ', '));
    if ~advise
        return
    elseif isempty(codes)
        s = [s ' Change the position of the propeller axis or its rotation.'];
    else
        s = sprintf('%s Choose automatic or one of these arrangements: %s.', s, strjoin(codes, ', '));
    end
end
end

function s = propertyText(code, what, value, tr)
% What the axis or the rotation value of architecture code means, a sentence in Turkish
% (tr) or English.
switch [what ' ' value]
    case 'axis offset'
        t = {'%s düzeninde pervane ekseni motor ekseninden kaçıktır.', ...
            'In arrangement %s the propeller axis is offset from the engine axis.'};
    case 'axis coaxial'
        t = {'%s düzeninde pervane motorla aynı eksendedir.', ...
            'In arrangement %s the propeller is on the engine axis.'};
    case 'rotation opposite'
        t = {'%s düzeni pervaneyi motor milinin tersi yönde döndürür.', ...
            'Arrangement %s turns the propeller opposite to the engine shaft.'};
    case 'rotation same'
        t = {'%s düzeni pervaneyi motor miliyle aynı yönde döndürür.', ...
            'Arrangement %s turns the propeller in the same direction as the engine shaft.'};
    otherwise
        error('gbd:params:definitions', 'gbd.arch.catalog: unknown %s %s.', what, value);
end
s = sprintf(t{2 - tr}, code);
end

function ids = engineChoices()
% The engines of the library (data/engines.csv), read once, and the user's own.
persistent known
if isempty(known)
    T = gbd.lib.engines();
    known = [reshape(cellstr(T.id), 1, []), {'custom'}];
end
ids = known;
end
