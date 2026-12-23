function in = baseInputs(S, base)
%BASEINPUTS Inputs of the legacy sizing functions from the design parameters, for any architecture.
%   in = gbd.arch.baseInputs(S)
%
%   S holds the parameter values with the parameter ids as field names
%   (gbd.params.Registry toStruct). in starts from legacy rgb_inputs(), the verified
%   step 1.3 inputs and assumptions, without the tooth-count search ranges of M1
%   (z1_range, u1_range, zs_range, zp_range: each architecture searches its own ranges)
%   and without m_max, which no function of the app reads. Only its general choices reach a
%   design (materials, rating rules, criteria, search and mass model:
%   gbd.lib.generalChoice); every value of an engine, a propeller, an aircraft or a layout
%   comes from S:
%     T_PT      = T_design_Nm, the design torque max(T_TO, T_lim)           [N·m]
%     P         = T_design_Nm 2 pi n_out_rpm/60, the design power           [W]
%                 (the take-off power while no torque limit is above T_TO)
%     K_over    = K_use
%     n_PT      = n_out_rpm,  n_prop = n_prop_rpm,  i_target = n_PT/n_prop
%     T_prop    = P/(2 pi n_prop/60)                                        [N·m]
%     overspeed  = n_over_pct/100,  n_cont_max = n_cont_pct/100; 1 while a limit is not
%                 given: the checks then hold at the rated speed only
%     mission, thrust_spectrum = the steps of gbd.arch.missionOf, [time share, torque share]
%                 and [time share, thrust N]
%     M_1P      = M_1P_use_Nm, 0 when it is left out                        [N·m]
%     M_shaft   = M_shaft_Nm, a field only when it is given                 [N·m]
%     M_gyro    = M_gyro_Nm,  nz_gyro = gyro_nz
%     D_prop    = D_prop_m, a field only for a propeller above 2.74 m, whose limit load
%                 takes M_gyro and M_1P together (gbd.arch.layout.limitMoment)  [m]
%     m_prop    = prop_mass_kg,  Ip_prop = prop_Ip_use,  thrust = thrust_use_N
%     m_accessory = m_accessory_kg; 0 while it is not given: the mass is then that without
%                 the accessory drives
%     prop_overhang = overhang_mm, else the design's own (gbd.arch.layout.overhang, with
%                 prop_cg_mm, or the gearbox's part alone while that is not given)
%     prop_span = span_prop_mm, else that of gbd.arch.layout.propSpan
%     span1_extra = span_stage_mm, else that of gbd.arch.layout.stageSpan
%     N_list    = unique(planet_counts): each planet count once, ascending (a repeated
%                 count would be searched twice); Kgam: their load sharing factors
%                 (gbd.arch.stage.loadSharing)
%     L10_req   = L10_req_h, the life of the bearings and of the gears
%     f.sHlim1 = f.sHlim2 and f.sFlim1 = f.sFlim2, the contact and bending fatigue
%                 limits of the gear_steel grade, case-carburised steel of ISO 6336-5
%                 (ISO 6336-5:2016, case-carburised steels, quality grades ML and MQ):
%                 carb_1500 grade MQ, 1500 and 500 MPa (the values of rgb_inputs),
%                 carb_1300 grade ML, 1300 and 312 MPa (gbd.arch.gearSteels)
%     SH_min,  SF_min
%     modules   the list of rgb_inputs (from 2 mm on); with m_min_mm below 2 the values of
%                 ISO 54 from m_min_mm on before it (1, 1.125, 1.25, 1.375, 1.5, 1.75)
%   and, only when planet_bearing is 'plain', four fields rgb_inputs does not have:
%     planet_bearing = 'plain' (gbd.arch.stage.isPlain reads it), p_plain_MPa, the
%                 allowable mean pressure of the planet bearings [MPa], T_oil_in_C, the
%                 temperature of the oil fed to them, and T_oil_out_C, the highest one it
%                 may leave them with [°C]
%   With roller planet bearings one field more, roller, for their life with tilt, clearance
%   and oil (gbd.arch.stage.rollerCase): play_um, the smallest clearance the parts are ground
%   to, tilt_mrad, the tilt that comes from the housing, T_C, the temperature of the
%   bearings, and clean, the cleanliness class of the oil
%   The search for the propeller shaft starts at the smallest diameter that keeps its
%   critical speed clear, at least the 20 mm of the other shafts (shaft_d0_prop:
%   gbd.arch.layout.propStart), for every engine but the T700 study, which keeps its first
%   diameter of 60 mm. The study
%   (engine_id study_t700) takes its values from its own rows like any engine
%   (gbd.lib.engineData), and in is then rgb_inputs field by field. For any other engine,
%   and for the study with one of its values taken away, in has one field more, origin, a
%   struct that says where each of these values comes from:
%     'given'       a value entered or published (its source stands in the run's sources)
%     'rule'        a regulation, no limit of the engine (K_over)
%     'bound'       an upper bound from the design's own power and propeller (thrust,
%                   thrust_spectrum)
%     'estimate'    a published method or published propellers, with the design's own data
%                   (M_1P, Ip_prop)
%     'design'      follows from the design's own shaft and bearings (prop_overhang,
%                   prop_span, span1_extra)
%     'continuous'  the whole life at the maximum continuous torque (mission)
%     'left_out'    left out by the user's choice (M_1P)
%     'none'        not known: what needs it is not evaluated (overspeed, n_cont_max,
%                   m_accessory, prop_cg)
%   gbd.run builds the entries every run starts with from in (gbd.arch.sharedEntries),
%   gbd.arch.rank reads select_band from it, and the shared blocks of the architectures
%   (gbd.arch.stage, gbd.arch.layout) take it as the in of the legacy functions they call.
%   M1 adds its search ranges (gbd.arch.m1.toLegacyInputs).
%
%   in = gbd.arch.baseInputs(S, base) starts from the struct base instead of rgb_inputs()
%   (tests: a value of the study that is changed in it must not reach another engine).
%
%   The derived values (T_design_Nm, K_use, thrust_use_N, ...) are used as S holds them, so
%   S must come from one registry (its derived values agree with its inputs); the ratio and
%   the torques computed here follow from the speeds and T_design_Nm in S.
%   Error gbd:arch:steel when gear_steel names no grade of this list.

if nargin < 2
    base = rgb_inputs();
end
study = strcmp(char(S.engine_id), 'study_t700');
in = rmfield(base, {'z1_range', 'u1_range', 'zs_range', 'zp_range', 'm_max'});

% Torques, power and speeds
in.n_PT = S.n_out_rpm;
in.n_prop = S.n_prop_rpm;
in.i_target = in.n_PT / in.n_prop;
in.T_PT = S.T_design_Nm;
in.P = in.T_PT * (in.n_PT * 2 * pi / 60);
in.T_prop = in.P / (in.n_prop * 2 * pi / 60);
in.K_over = S.K_use;

% Speed limits, the mission and the propeller loads
in.overspeed = limitOf(S.n_over_pct);
in.n_cont_max = limitOf(S.n_cont_pct);
m = gbd.arch.missionOf(S);
in.mission = [m.t, m.T];
in.thrust_spectrum = [m.t, m.F];
in.M_1P = S.M_1P_use_Nm;
if isfield(S, 'M_shaft_Nm') && S.M_shaft_Nm > 0
    in.M_shaft = S.M_shaft_Nm;
end
in.M_gyro = S.M_gyro_Nm;
in.nz_gyro = S.gyro_nz;
if S.D_prop_m > 2.74                        % nine feet: EASA CS-23, Amendment 4, AMC 23.371(a), PDF p. 178
    in.D_prop = S.D_prop_m;
end
in.m_prop = S.prop_mass_kg;
in.Ip_prop = S.prop_Ip_use;
in.thrust = S.thrust_use_N;
in.m_accessory = S.m_accessory_kg;
if isnan(S.m_accessory_kg)
    in.m_accessory = 0;
end

% Planet counts (each once, ascending) and their load sharing factors
in.N_list = reshape(unique(S.planet_counts), 1, []);
[N, K] = gbd.arch.stage.loadSharing();
in.Kgam = interp1(N, K, in.N_list);

% Bearing life, gear steel and criteria
in.L10_req = S.L10_req_h;
grades = gbd.arch.gearSteels();
steel = char(S.gear_steel);
k = find(strcmp({grades.id}, steel), 1);
if isempty(k)
    error('gbd:arch:steel', 'gear_steel = %s names no gear steel grade (%s).', steel, ...
        strjoin({grades.id}, ' or '));
end
[in.f.sHlim1, in.f.sHlim2] = deal(grades(k).sHlim);
[in.f.sFlim1, in.f.sFlim2] = deal(grades(k).sFlim);
in.SH_min = S.SH_min;
in.SF_min = S.SF_min;

% Modules below the study's list (ISO 54), and the plain planet bearing
if isfield(S, 'm_min_mm') && S.m_min_mm < 2
    fine = [1 1.125 1.25 1.375 1.5 1.75];
    in.modules = [fine(fine >= S.m_min_mm), in.modules];
end
if gbd.arch.stage.isPlain(S)
    in.planet_bearing = 'plain';
    in.p_plain_MPa = S.p_plain_MPa;
    if isfield(S, 'T_oil_in_C')
        in.T_oil_in_C = S.T_oil_in_C;
    end
    if isfield(S, 'T_oil_out_C')
        in.T_oil_out_C = S.T_oil_out_C;
    end
elseif isfield(S, 'planet_play_um')
    in.roller = struct('play_um', S.planet_play_um, 'tilt_mrad', S.case_tilt_mrad, 'T_C', S.T_brg_C, ...
        'clean', char(S.cleanliness));
end

% The layout: given, or from the design's own shaft and bearings
if ~study
    in.shaft_d0_prop = in.shaft_d0_stage1;
end
cg = S.prop_cg_mm;
if isnan(cg)
    cg = 0;
end
for k = 1:20                                        % a thicker shaft has wider bearings
    in.prop_overhang = given(S.overhang_mm, @() gbd.arch.layout.overhang(in, cg));
    in.prop_span = given(S.span_prop_mm, @() gbd.arch.layout.propSpan(in));
    d = gbd.arch.layout.propStart(in);
    if study || d <= in.shaft_d0_prop
        break
    end
    in.shaft_d0_prop = d;
end
in.span1_extra = given(S.span_stage_mm, @() gbd.arch.layout.stageSpan(in));

o = originOf(S, m);
if ~study || ~all(strcmp(struct2cell(o), 'given'))
    in.origin = o;
end
end

function k = limitOf(pct)
% A speed limit in percent of the rated speed as a factor; 1 while it is not given.
k = 1;
if ~isnan(pct)
    k = pct / 100;
end
end

function x = given(x, fallback)
% The value x of an input, or that of fallback() while it is not given (NaN).
if isnan(x)
    x = fallback();
end
end

function o = originOf(S, m)
% Where each value of the engine, the propeller, the aircraft and the layout comes from.
o = struct('K_over', word([S.K_transient, S.T_transient_Nm], 'rule'), ...
    'overspeed', word(S.n_over_pct, 'none'), 'n_cont_max', word(S.n_cont_pct, 'none'), ...
    'mission', m.basis, 'thrust_spectrum', m.F_basis, 'thrust', word(S.thrust_N, 'bound'), ...
    'Ip_prop', word(S.prop_Ip_kgm2, 'estimate'), 'M_1P', word(S.M_1P_Nm, 'estimate'), ...
    'm_accessory', word(S.m_accessory_kg, 'none'), ...
    'prop_cg', word([S.prop_cg_mm, S.overhang_mm], 'none'), ...
    'prop_overhang', word(S.overhang_mm, 'design'), 'prop_span', word(S.span_prop_mm, 'design'), ...
    'span1_extra', word(S.span_stage_mm, 'design'));
if strcmp(S.onep_mode, 'left_out')
    o.M_1P = 'left_out';
end
end

function w = word(x, fallback)
% 'given' when one of the inputs x is given, else fallback.
w = 'given';
if all(isnan(x))
    w = fallback;
end
end
