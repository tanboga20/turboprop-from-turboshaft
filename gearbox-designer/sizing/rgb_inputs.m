function in = rgb_inputs()
%RGB_INPUTS  The general choices the sizing functions start from, in one struct.
%   in = rgb_inputs()
%
%   Rating rules, materials, criteria, search ranges and the rough mass model: the same for
%   every engine. data/general_choices.csv says of each one what it is and where it comes
%   from, a standard or an assumption of the app. The limits come from gbd.audit.limit.
%   What belongs to an engine, a propeller, an aircraft or a layout is NaN here. The app
%   writes it over from the inputs of the design (gbd.arch.baseInputs) or of the page
%   (gbd.calc.planetary.legacyInputs). A value nobody wrote then stops the calculation
%   instead of giving one engine the number of another.
%   Units: W, N, N m, mm, rpm, MPa, kg, h unless noted. Tested by SizingFunctionsTest.

% Engine, propeller, aircraft and layout: from the inputs of the design
in.P = NaN;                                 % W, design power
in.n_PT = NaN;                              % rpm, output shaft of the engine
in.n_prop = NaN;                            % rpm, propeller
in.i_target = NaN;                          % n_PT / n_prop
in.i_tol = 0.005;                           % relative tolerance of the ratio
in.T_PT = NaN;                              % N m, design torque of the output shaft
in.T_prop = NaN;                            % N m, design torque of the propeller
in.K_over = NaN;                            % transient torque / design torque
in.overspeed = NaN;                         % highest transient speed / rated speed
in.mission = NaN(1, 2);                     % [time share, torque share] of each step
in.L10_req = NaN;                           % h, life of the bearings over the mission
in.s0_min = gbd.audit.limit('bearing_static', 'L');      % bearing static safety at limit load
in.SH_min = gbd.audit.limit('pitting', 'N');      % pitting safety
in.SF_min = gbd.audit.limit('root_endless', 'N');      % bending safety
in.m_prop = NaN;                            % kg, propeller mass
in.Ip_prop = NaN;                           % kg m^2, polar moment of inertia of the propeller
in.g = 9.81;                                % m/s^2
in.thrust = NaN;                            % N, in either direction
in.M_gyro = NaN;                            % N m, gyroscopic moment of the propeller
in.nz_gyro = 2.5;                           % normal load factor taken with M_gyro (14 CFR 23.371)
in.ult_factor = gbd.audit.limit('ultimate_load', 'U');      % shafts: no failure at 1.5 x limit load (14 CFR 23.303)
in.n_cont_max = NaN;                        % top of the continuous speed range / rated speed
in.ncr_margin = gbd.audit.limit('speed_margin', 'N');      % bending critical speeds at least 20% above it

% Tooth counts (search ranges and rules)
in.z1_range = 25:40;                        % first-stage pinion
in.u1_range = [2.6 3.8];                    % first-stage ratio z2/z1
in.zs_range = 18:45;                        % sun
in.zp_range = 15:70;                        % planet; ring zr = zs + 2 zp
in.N_list = [3 4 5];                        % planet counts
in.tip_clear_min = 1.0;                     % modules between neighbouring planet tips

% Gear geometry
in.alpha_n = 20;                            % deg, normal pressure angle, no profile shift
in.modules = [2 2.25 2.5 2.75 3 3.5 4 4.5 5 5.5 6 7 8];   % mm, ISO 54 series from 2 mm
in.beta1 = 15;                              % deg, first stage single helical
in.psi1 = 0.8;                              % b1 = ceil(psi1 d1)
in.psi2 = 0.8;                              % b2 = ceil(psi2 min(d_s, d_p))
in.post_gap_min = 15;                       % mm between neighbouring planet tip circles (carrier post)
in.rim = 3;                                 % planet rim below the root circle, in modules

% Gear rating (ISO 6336:2019 in simplified form; iso6336_lite says what is simplified)
in.f = struct('KA', 1.25, 'Kv', 1.1, 'KHb', gbd.audit.limit('load_spread', 'N'), 'KHa', 1.0, 'Kgam', 1.0, ...
              'ZNT', 0.85, 'YNT', 0.85, 'ZLvR', 0.95, 'ZE', 189.8, ...
              'sHlim1', 1500, 'sFlim1', 500, 'sHlim2', 1500, 'sFlim2', 500, ...
              'YM1', 1.0, 'YM2', 1.0, 'fZCa', 1.0);   % carburized steel MQ on both gears
% K_A 1.25: ISO 6336-1:2019 Table 4 for a gas turbine with uniform operation (Table 5)
% driving a propeller taken as light shocks, like the fans and axial compressors of Table 7.
% f_ZCa 1.0: ISO 6336-2:2019 Table 3; needs optimised flank modifications on stage 1.
in.Kgam = [1.00 1.15 1.19];                 % planet load sharing for N_list: AGMA 6123-C16 Table 7, level 3
in.ZNT_static = 1.6;                        % static life factors, case-carburized steel
in.YNT_static = 2.5;
in.ring_sHlim = 1250;                       % MPa, nitrided ring, MQ
in.ring_sFlim = 420;
in.ring_ZNT_static = 1.3;                   % static life factors of the nitrided ring
in.ring_YNT_static = 1.6;
in.YM_planet = 0.7;                         % a planet tooth bends both ways

% Planet bearing: cylindrical rollers, the planet bore is the outer race
in.brg_Dw_ratio = 0.138;                    % roller diameter / outer race diameter
in.brg_pitch = 1.2;                         % roller pitch on the pitch circle / roller diameter
in.brg_Lw_ratio = 0.8;                      % roller length / face width

% Shafts: AISI 4340 (AMS 6414), hollow; Goodman line with Marin factors (Shigley, 10th ed.)
in.shaft_su = 1240;                         % MPa, ultimate tensile strength
in.shaft_sy = 1100;                         % MPa, yield strength
in.shaft_E = 205e3;                         % MPa
in.shaft_bore = 0.6;                        % d_i / d_o
in.shaft_step = 5;                          % mm, d_o steps
in.shaft_d0_stage1 = 20;                    % mm, first d_o tried on the input and intermediate shafts
in.shaft_d0_prop = NaN;                     % mm, first d_o tried on the propeller shaft (gbd.arch.layout.propStart)
in.shaft_d_max = 200;                       % mm, size_shaft gives up above this
in.Kf = 2.0;                                % fatigue notch factor in bending (grooves, shoulders)
in.Kfs = 1.6;                               % fatigue notch factor in torsion
in.ka = 1.38 * in.shaft_su^(-0.067);        % surface factor, ground
in.ke = 0.753;                              % reliability factor, 99.9%
in.nf_min = gbd.audit.limit('shaft_fatigue', 'N');      % Goodman fatigue safety

% Shaft layout and propeller loads: from the inputs of the design
in.span1_extra = NaN;                       % mm, first-stage shaft span = b1 + span1_extra
in.prop_span = NaN;                         % mm between the propeller shaft bearings
in.prop_overhang = NaN;                     % mm, outer bearing to propeller centre of gravity
in.M_1P = NaN;                              % N m, steady 1P bending moment for fatigue

% Main bearings: two roller bearings and a QJ per shaft; the QJ is radially free (P = 1.07 F_a)
in.thrust_spectrum = NaN(1, 2);             % [time share, thrust N] of each step of the mission
in.DN_max = gbd.audit.limit('bearing_dn', 'N');      % bore (mm) x speed (rpm) at the overspeed

% Materials and mass
in.rho_steel = 7.85e-6;                     % kg/mm^3
in.rho_al = 2.68e-6;                        % kg/mm^3, A357 cast aluminium housing
in.housing_wall = 5;                        % mm
in.housing_factor = 1.6;                    % ribs, flanges and bearing seats
in.m_accessory = NaN;                       % kg, accessory drives: the app gives no mass for them here
in.misc_share = 0.10;                       % seals, jets, tubes, bolts and sensors, share of the subtotal

% Selection
in.m_max = NaN;                             % kg, dry mass limit: an input of the design
in.select_band = 0.5;                       % kg: designs this close to the lightest count as equally light
end
