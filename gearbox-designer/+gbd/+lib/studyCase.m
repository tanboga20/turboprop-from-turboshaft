function S = studyCase()
%STUDYCASE Inputs of the T700 example, a turboprop gearbox of 895 kW, as the struct gbd.run takes.
%   S = gbd.lib.studyCase() returns every non-derived input of gbd.params.definitions,
%   in definition order, set to the values of the T700 example (its
%   own rows of data/engine_data.csv and data/examples.csv, plus the propeller tip
%   limit); gbd.run(S) computes the example by the script path:
%     step 1  P_TO = P_MC = 895 kW, n_out 22000 rpm, transient torque factor 1.375,
%             speed limits 110 % for a short time and 101 % continuous, D 2.67 m,
%             M_tip_max 0.85 at 100 % propeller speed in cruise,
%             V 450 km/h at h 6000 m, offset propeller axis, the example's architecture
%             M1 (architecture 'M1': a forced run, not the screening of auto)
%     step 2  n_prop 1700 rpm, propeller 76.4 kg and 15 kg m^2 with 5 blades,
%             thrust 20000 N, L10 12000 h, carb_1500 gear steel, planet counts [3 4 5],
%             the helical first stage of M1 (stage1_tooth 'helical': helix angle 15 deg),
%             roller planet bearings and modules from 2 mm; the three steps of its mission
%             with their thrust, the 1P moment 2000 N m, the overhang 250 mm and the
%             spans 300 mm and b + 50 mm
%     step 3  S_H,min 1.25, S_F,min 1.5
%   The example gives no certified torque limit, no static tip Mach limit and no smallest
%   axis offset: the optional inputs T_lim_Nm, M_tip_static_max and offset_min_mm are
%   NaN, not given, as in the script of gbd.report.writeScript. So are the inputs another
%   one of the example stands for: T_transient_Nm (K_transient), prop_cg_mm (overhang_mm) and
%   the aircraft and blade of the 1P estimate (M_1P_Nm). It uses the engine at its
%   own rating: the flat rating inputs the example does not give, the power the aircraft
%   needs P_req_kW, the corner temperature T_corner_C and the rating flat_pct, are NaN,
%   and the hottest day dT_hot_C and the airfield altitude h_TO_m are 0 (ISA sea level,
%   chosen values), so its results are those of the engine's own rating.
%   The example fixes no engine entry, MTOW, propeller rotation, propeller configuration
%   or objective. These are chosen values: engine_id 'study_t700',
%   MTOW_kg 5000, prop_rotation 'any' (none asked for), prop_config 'pusher', objective
%   'min_mass'.
%   S holds no derived value. The values of the engine, the mission and the layout are read
%   from the example's own rows (gbd.lib.engineData). The library entries study_t700 and
%   study_pc12 (data/engines.csv, data/propellers.csv) hold the same values, so the
%   study entered in the app (the library entries, then the other inputs) computes with
%   the values of S.

D = gbd.lib.engineData('study_t700');
own = @(q) D(strcmp({D.quantity}, q)).value;

S = struct();
% step 1: design drivers
S.engine_id        = 'study_t700';      % chosen
S.P_TO_kW          = 895;
S.P_MC_kW          = 895;
S.n_out_rpm        = 22000;
S.n_over_pct       = own('n_over_pct'); % 110 %, up to 20 s
S.n_cont_pct       = own('n_cont_pct'); % 101 %
S.T_lim_Nm         = NaN;               % not given
S.T_transient_Nm   = NaN;               % not given: K_transient
S.K_transient      = 1.375;             % 137.5 % torque for 20 s
S.P_req_kW         = NaN;               % not given
S.dT_hot_C         = 0;                 % chosen: ISA day
S.h_TO_m           = 0;                 % chosen: sea level
S.T_corner_C       = NaN;               % not given
S.flat_pct         = NaN;               % not given: the engine's own rating
S.D_prop_m         = 2.67;
S.M_tip_max        = 0.85;
S.M_tip_static_max = NaN;               % not given
S.n_cruise_pct     = 100;               % constant propeller speed
S.V_cruise_kmh     = 450;
S.h_cruise_m       = 6000;
S.MTOW_kg          = 5000;              % chosen
S.S_wing_m2        = NaN;               % not given: M_1P_Nm
S.b_wing_m         = NaN;               % not given: M_1P_Nm
S.V_climb_kmh      = NaN;               % not given: M_1P_Nm
S.axis_layout      = 'offset';
S.offset_min_mm    = NaN;               % not given
S.prop_rotation    = 'any';             % chosen
S.architecture     = 'M1';              % the example's architecture
S.prop_config      = 'pusher';          % chosen
% step 2: secondary data
S.n_prop_rpm       = 1700;
S.prop_mass_kg     = 76.4;
S.prop_Ip_kgm2     = 15;
S.prop_blades      = 5;
S.prop_chord_mm    = NaN;               % not given: M_1P_Nm
S.prop_cg_mm       = NaN;               % not given: overhang_mm
S.thrust_N         = 20000;
S.mission_mode     = 'given';
S.mission_t        = own('mission_t');  % 1/30, 28/30, 1/30
S.mission_T        = own('mission_T');
S.mission_F_N      = own('mission_F_N');
S.mission_V_kmh    = NaN;               % not given: mission_F_N
S.mission_h_m      = NaN;               % not given: mission_F_N
S.onep_mode        = 'given';
S.M_1P_Nm          = own('M_1P_Nm');
S.M_shaft_Nm       = NaN;               % not given: no published design moment
S.aircraft_category = 'auto';            % the manoeuvre itself is given below
S.gyro_yaw_rads    = 2.5;               % 14 CFR 23.371
S.gyro_pitch_rads  = 1;                 % 14 CFR 23.371
S.gyro_nz          = 2.5;               % 14 CFR 23.371
S.L10_req_h        = own('L10_req_h');  % 12000 h, three overhaul intervals of 4000 h
S.overhang_mm      = own('overhang_mm');
S.span_prop_mm     = own('span_prop_mm');
S.span_stage_mm    = own('span_stage_mm');
S.gear_steel       = 'carb_1500';
S.mat_gear         = 'P53';             % the materials the example's values stand for: they stay
S.mat_ring         = 'N13';             % when the app would choose others
S.mat_pin          = 'M50NiL';
S.mat_shaft        = '4340';
S.mat_carrier      = '4340';
S.mat_housing      = 'A357';
S.mat_race         = '52100';
S.mat_flown        = 'yes';             % says nothing here: every material above is given
S.planet_counts    = [3 4 5];
S.K_gamma_3        = 1.05;              % the defaults (gbd.arch.stage.loadSharing)
S.K_gamma_4        = 1.15;
S.K_gamma_5        = 1.19;
S.stage1_tooth     = 'helical';         % the example's helical first stage
S.planet_bearing   = 'roller';          % the example's roller planet bearings
S.m_min_mm         = 2;                 % the example's modules start at 2 mm
S.face_width_ratio = 0.8;               % the one ratio of the example (rgb_inputs psi1, psi2)
S.planet_rim_m     = NaN;               % the gear bodies of the drawing rules
S.ring_rim_m       = NaN;
S.web_ratio        = NaN;
% step 3: constraints and objective
S.SH_min           = gbd.audit.limit('pitting', 'N');
S.SF_min           = gbd.audit.limit('root_endless', 'N');
S.p_plain_MPa      = 7;                 % the default: rollers do not read it
S.T_oil_in_C       = 70;                % the default: rollers do not read it
S.T_oil_out_C      = 100;               % the default: rollers do not read it
S.planet_play_um   = 5;                 % the default, as the next four
S.case_tilt_mrad   = 0.1;
S.brg_class        = 'CN';
S.T_brg_C          = 120;
S.cleanliness      = 'normal';
S.shaft_brg_steel        = 'catalogue';
S.planet_steel     = 'catalogue';
S.brg_steel_a      = 1;
S.objective        = 'min_mass';        % chosen
S.goal_proof       = 'part';            % the default
S.goal_minutes     = 2;
S.goal_mass_mode   = 'limited';         % the default from here on: the lightest design
S.goal_mass_pct    = 50;                % reads none of these
S.goal_eta_min_pct = NaN;
S.goal_life_min_h  = NaN;
S.goal_D_max_mm    = NaN;
S.goal_L_max_mm    = NaN;
S.goal_dry_min     = NaN;
S.goal_dry_pct     = NaN;
S.goal_size        = 'diameter';
S.goal_mix         = 'operating';
S.goal_w_mass      = NaN;
S.goal_w_efficiency = NaN;
S.goal_w_overhaul  = NaN;
S.goal_w_size      = NaN;
S.goal_w_cost      = NaN;
S.goal_w_margin    = NaN;
S.goal_w_quiet     = NaN;
end
