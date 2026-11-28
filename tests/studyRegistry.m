function reg = studyRegistry()
%STUDYREGISTRY Registry holding the values of the T700-class turboprop study.
%   reg = studyRegistry() returns a gbd.params.Registry with every step 1-3 input
%   set to the values of the turboprop-from-turboshaft study (the inputs of the
%   verified step 1.3 sizing, legacy rgb_inputs, plus the propeller tip limit):
%     step 1  P_TO = P_MC = 895 kW, n_out 22000 rpm, transient torque factor 1.375,
%             D 2.67 m, M_tip_max 0.85 at 100 % propeller speed in cruise,
%             V 450 km/h at h 6000 m, offset propeller axis
%     step 2  n_prop 1700 rpm, propeller 76.4 kg and 15 kg m^2 with 5 blades,
%             thrust 20000 N, L10 12000 h, carb_1500 gear steel, planet counts [3 4 5]
%     step 3  m_max 100 kg, S_H,min 1.2, S_F,min 1.5
%   The study gives no certified torque limit and no static tip Mach limit: the
%   optional inputs T_lim_Nm and M_tip_static_max stay not given (NaN).
%   The study fixes no engine entry, aircraft type, MTOW, propeller configuration
%   or objective. These are chosen values, not study data: engine_id 'study_t700',
%   aircraft_type 'uav', MTOW_kg 5000, prop_config 'pusher', objective 'min_mass'.
%
%   Shared helper of the tests (not a test itself).

study = {
    % step 1: design drivers
    'engine_id'      'study_t700'   % chosen
    'P_TO_kW'        895
    'P_MC_kW'        895
    'n_out_rpm'      22000
    'K_transient'    1.375          % LD-01: 137.5 % torque for 20 s
    'D_prop_m'       2.67
    'M_tip_max'      0.85
    'n_cruise_pct'   100            % constant propeller speed (A-05)
    'V_cruise_kmh'   450
    'h_cruise_m'     6000
    'aircraft_type'  'uav'          % chosen
    'MTOW_kg'        5000           % chosen
    'axis_layout'    'offset'
    'prop_config'    'pusher'       % chosen
    % step 2: secondary data
    'n_prop_rpm'     1700
    'prop_mass_kg'   76.4
    'prop_Ip_kgm2'   15
    'prop_blades'    5
    'thrust_N'       20000
    'L10_req_h'      12000
    'gear_steel'     'carb_1500'
    'planet_counts'  [3 4 5]
    % step 3: constraints and objective
    'm_max_kg'       100
    'SH_min'         1.2
    'SF_min'         1.5
    'objective'      'min_mass'     % chosen
    };

reg = gbd.params.Registry();
for k = 1:size(study, 1)
    reg.set(study{k, 1}, study{k, 2});
end
end
