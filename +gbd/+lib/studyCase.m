function S = studyCase()
%STUDYCASE Inputs of the T700-class turboprop study, as the struct gbd.run takes.
%   S = gbd.lib.studyCase() returns every non-derived input of gbd.params.definitions
%   (36), in definition order, set to the values of the turboprop-from-turboshaft study
%   (the inputs of the verified step 1.3 sizing, legacy rgb_inputs, plus the propeller
%   tip limit); gbd.run(S) computes the study by the script path:
%     step 1  P_TO = P_MC = 895 kW, n_out 22000 rpm, transient torque factor 1.375,
%             D 2.67 m, M_tip_max 0.85 at 100 % propeller speed in cruise,
%             V 450 km/h at h 6000 m, offset propeller axis, the study's architecture
%             M1 (architecture 'M1': a forced run, not the screening of auto)
%     step 2  n_prop 1700 rpm, propeller 76.4 kg and 15 kg m^2 with 5 blades,
%             thrust 20000 N, L10 12000 h, carb_1500 gear steel, planet counts [3 4 5],
%             the helical first stage of M1 (stage1_tooth 'helical': helix angle 15 deg)
%     step 3  m_max 100 kg, S_H,min 1.2, S_F,min 1.5
%   The study gives no certified torque limit, no static tip Mach limit and no smallest
%   axis offset: the optional inputs T_lim_Nm, M_tip_static_max and offset_min_mm are
%   NaN, not given, as in the script of gbd.report.writeScript. It uses the engine at its
%   own rating: the flat rating inputs the study does not give, the power the aircraft
%   needs P_req_kW, the corner temperature T_corner_C and the rating flat_pct, are NaN,
%   and the hottest day dT_hot_C and the airfield altitude h_TO_m are 0 (ISA sea level,
%   chosen values), so its results are those of the engine's own rating.
%   The study fixes no engine entry, MTOW, propeller rotation, propeller configuration
%   or objective. These are chosen values, not study data: engine_id 'study_t700',
%   MTOW_kg 5000, prop_rotation 'any' (none asked for), prop_config 'pusher', objective
%   'min_mass'.
%   S holds no derived value and no file is read. The library entries study_t700 and
%   study_pc12 (data/engines.csv, data/propellers.csv) hold the same values, so the
%   study entered in the app (the library entries, then the other inputs) computes with
%   the values of S.

S = struct();
% step 1: design drivers
S.engine_id        = 'study_t700';      % chosen
S.P_TO_kW          = 895;
S.P_MC_kW          = 895;
S.n_out_rpm        = 22000;
S.T_lim_Nm         = NaN;               % not given
S.K_transient      = 1.375;             % LD-01: 137.5 % torque for 20 s
S.P_req_kW         = NaN;               % not given
S.dT_hot_C         = 0;                 % chosen: ISA day
S.h_TO_m           = 0;                 % chosen: sea level
S.T_corner_C       = NaN;               % not given
S.flat_pct         = NaN;               % not given: the engine's own rating
S.D_prop_m         = 2.67;
S.M_tip_max        = 0.85;
S.M_tip_static_max = NaN;               % not given
S.n_cruise_pct     = 100;               % constant propeller speed (A-05)
S.V_cruise_kmh     = 450;
S.h_cruise_m       = 6000;
S.MTOW_kg          = 5000;              % chosen
S.axis_layout      = 'offset';
S.offset_min_mm    = NaN;               % not given
S.prop_rotation    = 'any';             % chosen
S.architecture     = 'M1';              % the study's architecture
S.prop_config      = 'pusher';          % chosen
% step 2: secondary data
S.n_prop_rpm       = 1700;
S.prop_mass_kg     = 76.4;
S.prop_Ip_kgm2     = 15;
S.prop_blades      = 5;
S.thrust_N         = 20000;
S.L10_req_h        = 12000;
S.gear_steel       = 'carb_1500';
S.planet_counts    = [3 4 5];
S.stage1_tooth     = 'helical';         % the study's helical first stage
% step 3: constraints and objective
S.m_max_kg         = 100;
S.SH_min           = 1.2;
S.SF_min           = 1.5;
S.objective        = 'min_mass';        % chosen
end
