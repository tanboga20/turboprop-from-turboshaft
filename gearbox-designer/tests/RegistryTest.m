classdef RegistryTest < matlab.unittest.TestCase
    methods (Test)
        function testTorqueIsDerived(tc)
            reg = studyRegistry();
            tc.verifyEqual(reg.value('T_TO_Nm'), 388.483, 'AbsTol', 1e-3);
            reg.set('P_TO_kW', 1000);
            tc.verifyEqual(reg.value('T_TO_Nm'), 1000e3 / (2*pi*22000/60), 'RelTol', 1e-12);
        end

        function testDerivedNotEditable(tc)
            reg = studyRegistry();
            tc.verifyError(@() reg.set('T_TO_Nm', 500), 'gbd:params:derived');
            tc.verifyTrue(reg.isDerived('T_TO_Nm'));
            tc.verifyFalse(reg.isDerived('P_TO_kW'));
            r0 = reg.revision();
            err = [];
            try
                reg.set('T_TO_Nm', 500);
            catch err
            end
            tc.assertNotEmpty(err);
            tc.verifySubstring(err.message, 'P_TO_kW');     % the inputs to change instead
            tc.verifySubstring(err.message, 'n_out_rpm');   % reached through omega_out_rads
            tc.verifyEqual(reg.value('T_TO_Nm'), 388.483, 'AbsTol', 1e-3);
            tc.verifyEqual(reg.revision(), r0);
        end

        function testTipLimitDerived(tc)
            reg = studyRegistry();                 % D 2.67 m, M 0.85, V 450 km/h, h 6000 m, n_out 22000
            tc.verifyEqual(reg.value('n_prop_max_rpm'), 1703.51, 'AbsTol', 0.01);
            tc.verifyEqual(reg.value('i_min'), 12.9145, 'AbsTol', 1e-4);
            tc.verifyEqual(reg.value('M_tip_cruise'), 0.8486, 'AbsTol', 1e-4);   % n_prop 1700
        end

        function testStudyMatchesLegacyInputs(tc)
            % The verified step 1.3 inputs (legacy rgb_inputs) check the other formulas.
            reg = studyRegistry();
            in = exampleInputs();
            tc.verifyEqual(reg.value('omega_out_rads'), 2*pi*22000/60, 'RelTol', 1e-12);
            tc.verifyEqual(reg.value('T_TO_Nm'), in.T_PT, 'RelTol', 1e-12);
            tc.verifyEqual(reg.value('T_MC_Nm'), in.T_PT, 'RelTol', 1e-12);   % P_MC = P_TO in the study
            tc.verifyEqual(reg.value('a_cruise_ms'), 316.428, 'AbsTol', 1e-3);
            tc.verifyEqual(reg.value('i_total'), in.i_target, 'RelTol', 1e-12);
            tc.verifyEqual(reg.value('T_prop_Nm'), in.T_prop, 'RelTol', 1e-12);
            tc.verifyEqual(reg.value('M_gyro_Nm'), in.M_gyro, 'RelTol', 1e-12);
            tc.verifyEqual(reg.value('M_tip_static'), 0.6984, 'AbsTol', 1e-4);   % 237.66 / 340.29
        end

        function testTwoBladedPropellerDoublesTheGyroscopicMoment(tc)
            % AMC 23.371: the largest gyroscopic couple of a two-bladed propeller is
            % 2 I_p ω Ω, that of three or more evenly spaced blades I_p ω Ω; all else equal,
            % the derived moment doubles from three blades to two and stays from three up
            reg = studyRegistry();
            reg.set('prop_blades', 3);
            three = reg.value('M_gyro_Nm');
            tc.verifyEqual(three, 15 * 1700 * 2 * pi / 60 * hypot(2.5, 1.0), 'RelTol', 1e-12);
            reg.set('prop_blades', 2);
            tc.verifyEqual(reg.value('M_gyro_Nm'), 2 * three, 'RelTol', 1e-15);
            for blades = [4 5 8]
                reg.set('prop_blades', blades);
                tc.verifyEqual(reg.value('M_gyro_Nm'), three, 'RelTol', 1e-15);
            end
            defs = gbd.params.definitions();
            d = defs(strcmp({defs.id}, 'M_gyro_Nm'));
            tc.verifyEqual(d.depends, {'prop_Ip_use', 'n_prop_rpm', 'prop_blades', 'gyro_yaw_use', 'gyro_pitch_use'});
            tc.verifyEqual(gbd.ui.texText(d.formula_tex, 'en'), ['M_gyro = k_B I_use ω_prop√(Ω_yaw,use² + ' ...
                'Ω_pitch,use²), k_B = 2 (B = 2), k_B = 1 (B > 2)']);
            tc.verifyFalse(any(strcmp(gbd.arch.unusedInputs(), 'prop_blades')));   % it reaches the sizing
        end

        function testDefinitionsTable(tc)
            defs = gbd.params.definitions();
            tc.verifyEqual(fieldnames(defs)', {'id', 'kind', 'step', 'unit', 'label_tr', ...
                'label_en', 'type', 'choices', 'default', 'lo', 'hi', 'depends', ...
                'formula_tex', 'compute', 'vector'});
            T = {
                'engine_id'      'driver'     1 ''      'choice'
                'P_TO_kW'        'driver'     1 'kW'    'number'
                'P_MC_kW'        'driver'     1 'kW'    'number'
                'n_out_rpm'      'driver'     1 'rpm'   'number'
                'n_over_pct'     'driver'     1 '%'     'number'
                'n_cont_pct'     'driver'     1 '%'     'number'
                'T_lim_Nm'       'driver'     1 'N·m'   'number'
                'T_transient_Nm' 'driver'     1 'N·m'   'number'
                'K_transient'    'driver'     1 '–'     'number'
                'P_req_kW'       'driver'     1 'kW'    'number'
                'dT_hot_C'       'driver'     1 '°C'    'number'
                'h_TO_m'         'driver'     1 'm'     'number'
                'T_corner_C'     'driver'     1 '°C'    'number'
                'flat_pct'       'driver'     1 '%'     'number'
                'D_prop_m'       'driver'     1 'm'     'number'
                'M_tip_max'      'driver'     1 '–'     'number'
                'M_tip_static_max' 'driver'   1 '–'     'number'
                'n_cruise_pct'   'driver'     1 '%'     'number'
                'V_cruise_kmh'   'driver'     1 'km/h'  'number'
                'h_cruise_m'     'driver'     1 'm'     'number'
                'MTOW_kg'        'driver'     1 'kg'    'number'
                'S_wing_m2'      'driver'     1 'm²'    'number'
                'b_wing_m'       'driver'     1 'm'     'number'
                'V_climb_kmh'    'driver'     1 'km/h'  'number'
                'axis_layout'    'driver'     1 ''      'choice'
                'offset_min_mm'  'driver'     1 'mm'    'number'
                'prop_rotation'  'driver'     1 ''      'choice'
                'architecture'   'driver'     1 ''      'choice'
                'prop_config'    'driver'     1 ''      'choice'
                'omega_out_rads' 'derived'    1 'rad/s' 'number'
                'P_rated_kW'     'derived'    1 'kW'    'number'
                'T_TO_Nm'        'derived'    1 'N·m'   'number'
                'T_MC_Nm'        'derived'    1 'N·m'   'number'
                'T_lim_rated_Nm' 'derived'    1 'N·m'   'number'
                'T_design_Nm'    'derived'    1 'N·m'   'number'
                'K_use'          'derived'    1 '–'     'number'
                'flat_pct_min'   'derived'    1 '%'     'number'
                'flat_pct_max'   'derived'    1 '%'     'number'
                'a_cruise_ms'    'derived'    1 'm/s'   'number'
                'n_prop_max_rpm' 'derived'    1 'rpm'   'number'
                'i_min'          'derived'    1 '–'     'number'
                'n_prop_rpm'     'secondary'  2 'rpm'   'number'
                'prop_mass_kg'   'secondary'  2 'kg'    'number'
                'prop_Ip_kgm2'   'secondary'  2 'kg·m²' 'number'
                'prop_blades'    'secondary'  2 '–'     'number'
                'prop_chord_mm'  'secondary'  2 'mm'    'number'
                'prop_cg_mm'     'secondary'  2 'mm'    'number'
                'thrust_N'       'secondary'  2 'N'     'number'
                'mission_mode'   'secondary'  2 ''      'choice'
                'mission_t'      'secondary'  2 '–'     'number'
                'mission_T'      'secondary'  2 '–'     'number'
                'mission_F_N'    'secondary'  2 'N'     'number'
                'mission_V_kmh'  'secondary'  2 'km/h'  'number'
                'mission_h_m'    'secondary'  2 'm'     'number'
                'onep_mode'      'secondary'  2 ''      'choice'
                'M_1P_Nm'        'secondary'  2 'N·m'   'number'
                'M_shaft_Nm'     'secondary'  2 'N·m'   'number'
                'aircraft_category' 'secondary' 2 ''    'choice'
                'gyro_yaw_rads'  'secondary'  2 'rad/s' 'number'
                'gyro_pitch_rads' 'secondary' 2 'rad/s' 'number'
                'gyro_nz'        'secondary'  2 '–'     'number'
                'L10_req_h'      'secondary'  2 'h'     'number'
                'overhang_mm'    'secondary'  2 'mm'    'number'
                'span_prop_mm'   'secondary'  2 'mm'    'number'
                'span_stage_mm'  'secondary'  2 'mm'    'number'
                'gear_steel'     'secondary'  2 ''      'choice'
                'mat_gear'       'secondary'  2 ''      'choice'
                'mat_ring'       'secondary'  2 ''      'choice'
                'mat_pin'        'secondary'  2 ''      'choice'
                'mat_shaft'      'secondary'  2 ''      'choice'
                'mat_carrier'    'secondary'  2 ''      'choice'
                'mat_housing'    'secondary'  2 ''      'choice'
                'mat_race'       'secondary'  2 ''      'choice'
                'mat_flown'      'secondary'  2 ''      'choice'
                'planet_counts'  'secondary'  2 '–'     'number'
                'K_gamma_3'      'secondary'  2 '–'     'number'
                'K_gamma_4'      'secondary'  2 '–'     'number'
                'K_gamma_5'      'secondary'  2 '–'     'number'
                'stage1_tooth'   'secondary'  2 ''      'choice'
                'planet_bearing' 'secondary'  2 ''      'choice'
                'm_min_mm'       'secondary'  2 'mm'    'number'
                'face_width_ratio' 'secondary' 2 '–'    'number'
                'planet_rim_m'   'secondary'  2 '–'     'number'
                'ring_rim_m'     'secondary'  2 '–'     'number'
                'web_ratio'      'secondary'  2 '–'     'number'
                'i_total'        'derived'    2 '–'     'number'
                'T_prop_Nm'      'derived'    2 'N·m'   'number'
                'M_tip_cruise'   'derived'    2 '–'     'number'
                'M_tip_static'   'derived'    2 '–'     'number'
                'thrust_use_N'   'derived'    2 'N'     'number'
                'prop_Ip_use'    'derived'    2 'kg·m²' 'number'
                'M_1P_use_Nm'    'derived'    2 'N·m'   'number'
                'gyro_yaw_use'   'derived'    2 'rad/s' 'number'
                'gyro_pitch_use' 'derived'    2 'rad/s' 'number'
                'gyro_nz_use'    'derived'    2 '–'     'number'
                'M_gyro_Nm'      'derived'    2 'N·m'   'number'
                'SH_min'         'constraint' 3 '–'     'number'
                'SF_min'         'constraint' 3 '–'     'number'
                'p_plain_MPa'    'constraint' 3 'MPa'   'number'
                'T_oil_in_C'     'constraint' 3 '°C'    'number'
                'T_oil_out_C'    'constraint' 3 '°C'    'number'
                'planet_play_um' 'constraint' 3 'µm'    'number'
                'case_tilt_mrad' 'constraint' 3 'mrad'  'number'
                'brg_class'      'constraint' 3 ''      'choice'
                'T_brg_C'        'constraint' 3 '°C'    'number'
                'cleanliness'    'constraint' 3 ''      'choice'
                'shaft_brg_steel'      'constraint' 3 ''      'choice'
                'planet_steel'   'constraint' 3 ''      'choice'
                'brg_steel_a'    'constraint' 3 '–'     'number'
                'objective'      'constraint' 3 ''      'choice'
                'goal_proof'     'constraint' 3 ''      'choice'
                'goal_minutes'   'constraint' 3 'min'   'number'
                'goal_mass_mode' 'constraint' 3 ''      'choice'
                'goal_mass_pct'  'constraint' 3 '%'     'number'
                'goal_eta_min_pct' 'constraint' 3 '%'   'number'
                'goal_life_min_h' 'constraint' 3 'h'    'number'
                'goal_D_max_mm'  'constraint' 3 'mm'    'number'
                'goal_L_max_mm'  'constraint' 3 'mm'    'number'
                'goal_dry_min'   'constraint' 3 'min'   'number'
                'goal_dry_pct'   'constraint' 3 '%'     'number'
                'goal_size'      'constraint' 3 ''      'choice'
                'goal_mix'       'constraint' 3 ''      'choice'
                'goal_w_mass'    'constraint' 3 '–'     'number'
                'goal_w_efficiency' 'constraint' 3 '–'  'number'
                'goal_w_overhaul' 'constraint' 3 '–'    'number'
                'goal_w_size'    'constraint' 3 '–'     'number'
                'goal_w_cost'    'constraint' 3 '–'     'number'
                'goal_w_margin'  'constraint' 3 '–'     'number'
                'goal_w_quiet'   'constraint' 3 '–'     'number'
                };
            tc.verifySize(defs, [1 size(T, 1)]);
            tc.verifyEqual({defs.id}, T(:, 1)');
            % a propeller without thrust is no input: the static range starts at 100 N
            thrust = defs(strcmp({defs.id}, 'thrust_N'));
            tc.verifyEqual([thrust.lo, thrust.hi], [100, 200000]);
            tc.verifyEqual({defs.kind}, T(:, 2)');
            tc.verifyEqual([defs.step], [T{:, 3}]);
            tc.verifyEqual({defs.unit}, T(:, 4)');
            tc.verifyEqual({defs.type}, T(:, 5)');
            % the inputs that hold a row of numbers
            tc.verifyEqual({defs([defs.vector]).id}, {'mission_t', 'mission_T', 'mission_F_N', 'mission_V_kmh', ...
                'mission_h_m', 'planet_counts'});
            % the engines are the rows of data/engines.csv in their order, then the user's own;
            % the architectures are those of the catalog, after auto
            library = gbd.lib.readLibrary(fullfile(fileparts(which('gbd_setup')), 'data', 'engines.csv'), {});
            choices = struct('engine_id', {[cellstr(library.id)', {'custom'}]}, ...
                'axis_layout', {{'offset', 'coaxial', 'any'}}, ...
                'prop_rotation', {{'same', 'opposite', 'any'}}, ...
                'architecture', {[{'auto'}, {gbd.arch.catalog().code}]}, ...
                'prop_config', {{'tractor', 'pusher'}}, 'gear_steel', {{'carb_1500', 'carb_1300'}}, ...
                'stage1_tooth', {{'helical', 'spur'}}, 'planet_bearing', {{'roller', 'plain'}}, ...
                'brg_class', {{'CN', 'C3', 'C4'}}, 'cleanliness', {{'extreme', 'high', 'normal', 'slight', 'typical', 'severe', 'very_severe'}}, ...
                'shaft_brg_steel', {{'catalogue', 'cevm', 'vimvar', 'own'}}, 'planet_steel', {{'catalogue', 'cevm', 'vimvar', 'own'}}, ...
                'objective', {{'min_mass', 'efficiency', 'overhaul', 'size', 'cost', 'margin', 'quiet', 'mix'}}, ...
                'goal_proof', {{'part', 'complete'}}, 'goal_mass_mode', {{'limited', 'free'}}, 'goal_size', {{'diameter', 'length', 'offset'}}, ...
                'goal_mix', {{'operating', 'rotorcraft', 'own'}}, ...
                'mission_mode', {{'given', 'continuous'}}, 'onep_mode', {{'given', 'left_out'}}, ...
                'aircraft_category', {{'auto', 'cs23', 'cs25'}}, 'mat_flown', {{'yes', 'no'}});
            for m = gbd.mat.inputs()                % the grades of the library: MaterialChoiceTest
                choices.(m.id) = m.values;
            end
            for d = defs
                derived = strcmp(d.kind, 'derived');
                tc.verifyNotEmpty(d.label_tr, d.id);
                tc.verifyNotEmpty(d.label_en, d.id);
                tc.verifyEqual(isa(d.compute, 'function_handle'), derived, d.id);
                tc.verifyEqual(~isempty(d.depends), derived, d.id);
                tc.verifyEqual(~isempty(d.formula_tex), derived, d.id);
                if strcmp(d.type, 'choice')
                    tc.verifyEqual(d.choices, choices.(d.id), d.id);
                else
                    tc.verifyEmpty(d.choices, d.id);
                end
                if strcmp(d.type, 'number') && ~derived
                    tc.verifyLessThan(d.lo, d.hi, d.id);    % static range of a number input
                else
                    tc.verifyEmpty([d.lo d.hi], d.id);
                end
            end
            % every engine but a custom one is an entry of the engine library, which
            % names it; those of the examples are the examples' engines
            E = gbd.lib.engines();
            tc.verifyEqual(sort(cellstr(E.id))', sort(setdiff(choices.engine_id, {'custom'})));
            X = gbd.lib.examples();
            tc.verifyEqual(sort(X.value(X.param == "engine_id"))', sort(string(setdiff(choices.engine_id, {'custom'}))));
            % the tooth of the first stage of M1, helical unless spur is chosen; the
            % names of its choices give the helix angle
            tooth = defs(strcmp({defs.id}, 'stage1_tooth'));
            tc.verifyEqual({tooth.label_tr, tooth.label_en, tooth.default}, ...
                {'M1 birinci kademenin dişi', 'Teeth of the M1 first stage', 'helical'});
            names = @(lang) cellfun(@(c) gbd.ui.str(['choice_stage1_tooth_' c], lang), tooth.choices, ...
                'UniformOutput', false);
            tc.verifyEqual(names('tr'), {'Helisel (β = 15°)', 'Düz (β = 0°)'});
            tc.verifyEqual(names('en'), {'Helical (β = 15°)', 'Spur (β = 0°)'});
        end

        function testDependsMatchFormula(tc)
            % A formula reads exactly the ids in its depends list: the order of the
            % computation and the error message of set rely on it.
            defs = gbd.params.definitions();
            for d = defs(strcmp({defs.kind}, 'derived'))
                t = regexp(func2str(d.compute), '\<v\.(\w+)', 'tokens');
                used = unique(cellfun(@(c) c{1}, t, 'UniformOutput', false));
                tc.verifyEqual(used, sort(d.depends), d.id);
            end
        end

        function testStudyAndDefaultsInsideStaticRanges(tc)
            % Values outside [lo, hi] are conflicts; the study itself must not conflict.
            % NaN is an optional input left out (T_lim_Nm, M_tip_static_max, offset_min_mm).
            reg = studyRegistry();
            defs = gbd.params.definitions();
            for d = defs(strcmp({defs.type}, 'number') & ~strcmp({defs.kind}, 'derived'))
                v = reg.value(d.id);
                v = v(~isnan(v));
                tc.verifyTrue(all(v >= d.lo & v <= d.hi), d.id);
                x = d.default(~isnan(d.default));
                tc.verifyTrue(all(x >= d.lo & x <= d.hi), d.id);
            end
        end

        function testThrustBelowPlausibleMinimumConflicts(tc)
            % no thrust (0 N) would size a thrust bearing that carries nothing
            reg = studyRegistry();
            reg.set('thrust_N', 0);
            C = reg.conflicts();
            tc.verifyEqual({C.id}, {'thrust_N'});
            tc.verifyEqual([C.lo, C.hi], [100, 200000]);
            reg.set('mission_F_N', []);                % the study's steps ask for more
            reg.set('thrust_N', 100);
            tc.verifyEmpty(reg.conflicts());
        end

        function testOilLeavesHotterThanItEnters(tc)
            % the oil heats up in a plain planet bearing: a limit at or below its inlet
            % temperature conflicts; with rollers nothing reads the two
            reg = studyRegistry();
            reg.set('T_oil_in_C', 80);
            reg.set('T_oil_out_C', 80);
            tc.verifyEmpty(reg.conflicts());
            reg.set('planet_bearing', 'plain');
            C = reg.conflicts();
            tc.verifyEqual({C.id}, {'T_oil_out_C'});
            tc.verifySubstring(C.msg_tr, 'ısınır');
            tc.verifySubstring(C.msg_en, 'inlet temperature');
            reg.set('T_oil_out_C', 90);
            tc.verifyEmpty(reg.conflicts());
        end

        function testFreshRegistryStartsFromDefaults(tc)
            reg = gbd.params.Registry();
            given = struct('T_lim_Nm', NaN, 'K_transient', NaN, 'n_cruise_pct', 100, ...
                'thrust_N', NaN, 'prop_Ip_kgm2', NaN, 'planet_counts', [3 4 5], 'K_gamma_3', 1.05, 'K_gamma_4', 1.15, 'K_gamma_5', 1.19, ...
                'n_over_pct', NaN, 'n_cont_pct', NaN, 'T_transient_Nm', NaN, 'S_wing_m2', NaN, 'b_wing_m', NaN, ...
                'V_climb_kmh', NaN, 'prop_chord_mm', NaN, 'prop_cg_mm', NaN, 'mission_mode', 'given', ...
                'mission_t', NaN, 'mission_T', NaN, 'mission_F_N', NaN, 'mission_V_kmh', NaN, 'mission_h_m', NaN, ...
                'onep_mode', 'given', 'M_1P_Nm', NaN, 'M_shaft_Nm', NaN, 'aircraft_category', 'auto', ...
                'gyro_yaw_rads', NaN, 'gyro_pitch_rads', NaN, 'gyro_nz', NaN, ...
                'overhang_mm', NaN, 'span_prop_mm', NaN, 'span_stage_mm', NaN, ...
                'SH_min', 1.25, 'SF_min', 1.5, 'M_tip_static_max', NaN, ...
                'objective', 'min_mass', 'prop_rotation', 'any', 'offset_min_mm', NaN, ...
                'goal_proof', 'part', 'goal_minutes', 2, 'goal_mass_mode', 'limited', 'goal_mass_pct', 50, 'goal_eta_min_pct', NaN, 'goal_life_min_h', NaN, ...
                'goal_D_max_mm', NaN, 'goal_L_max_mm', NaN, 'goal_dry_min', NaN, 'goal_dry_pct', NaN, 'goal_size', 'diameter', 'goal_mix', 'operating', ...
                'goal_w_mass', NaN, 'goal_w_efficiency', NaN, 'goal_w_overhaul', NaN, 'goal_w_size', NaN, ...
                'goal_w_cost', NaN, 'goal_w_margin', NaN, 'goal_w_quiet', NaN, ...
                'architecture', 'auto', 'stage1_tooth', 'helical', ...
                'planet_bearing', 'roller', 'm_min_mm', 2, 'face_width_ratio', NaN, ...
                'planet_rim_m', NaN, 'ring_rim_m', NaN, 'web_ratio', NaN, ...
                'p_plain_MPa', gbd.calc.plainbearing.limits().p_lim_MPa.cu_pb, 'T_oil_in_C', 70, 'T_oil_out_C', 100, 'P_req_kW', NaN, ...
                'planet_play_um', 5, 'case_tilt_mrad', 0.1, 'brg_class', 'CN', 'T_brg_C', 120, 'cleanliness', 'normal', ...
                'shaft_brg_steel', 'catalogue', 'planet_steel', 'catalogue', 'brg_steel_a', 1, ...
                'dT_hot_C', 0, 'h_TO_m', 0, 'T_corner_C', NaN, 'flat_pct', NaN, ...   % NaN: optional, not given
                'mat_flown', 'yes');
            for m = gbd.mat.inputs()
                given.(m.id) = 'auto';
            end
            defs = gbd.params.definitions();
            for d = defs(~strcmp({defs.kind}, 'derived'))
                if isfield(given, d.id)
                    tc.verifyEqual(reg.value(d.id), given.(d.id), d.id);
                else
                    tc.verifyEmpty(reg.value(d.id), d.id);    % no default: starts unfilled
                end
            end
            tc.verifyEmpty(reg.value('T_TO_Nm'));             % its inputs are unfilled
            reg.set('P_TO_kW', 895);
            tc.verifyEmpty(reg.value('T_TO_Nm'));             % n_out_rpm still unfilled
            reg.set('n_out_rpm', 22000);
            tc.verifyEqual(reg.value('T_TO_Nm'), 388.483, 'AbsTol', 1e-3);
            reg.set('n_out_rpm', []);                         % clearing empties what needs it
            tc.verifyEmpty(reg.value('n_out_rpm'));
            tc.verifyEmpty(reg.value('omega_out_rads'));
            tc.verifyEmpty(reg.value('T_TO_Nm'));
        end

        function testSources(tc)
            reg = gbd.params.Registry();
            tc.verifyEqual(reg.source('n_cruise_pct'), 'varsayılan');   % definition default
            tc.verifyEqual(reg.source('thrust_N'), '');             % optional, not given
            tc.verifyEqual(reg.source('P_TO_kW'), '');              % unfilled
            tc.verifyEqual(reg.source('T_TO_Nm'), 'hesap');
            reg.set('P_TO_kW', 895);
            tc.verifyEqual(reg.source('P_TO_kW'), 'kullanıcı');
            reg.set('n_out_rpm', 22000, "kütüphane: study_t700 (bir belge)");
            tc.verifyEqual(reg.source('n_out_rpm'), 'kütüphane: study_t700 (bir belge)');
            tc.verifyEqual(reg.source('T_TO_Nm'), 'hesap');
            tc.verifyError(@() reg.set('n_out_rpm', 22000, 42), 'gbd:params:source');
        end

        function testRevisionCountsSuccessfulSets(tc)
            reg = gbd.params.Registry();
            tc.verifyEqual(reg.revision(), 0);
            reg.set('P_TO_kW', 895);
            reg.set('P_TO_kW', 895);                          % the same value is still a set
            reg.set('axis_layout', 'offset');
            tc.verifyEqual(reg.revision(), 3);
            tc.verifyError(@() reg.set('T_TO_Nm', 1), 'gbd:params:derived');
            tc.verifyError(@() reg.set('axis_layout', 'diagonal'), 'gbd:params:value');
            tc.verifyEqual(reg.revision(), 3);
        end

        function testToStructHasEveryParameter(tc)
            reg = studyRegistry();
            S = reg.toStruct();
            defs = gbd.params.definitions();
            tc.verifyEqual(fieldnames(S)', {defs.id});
            for k = 1:numel(defs)
                tc.verifyEqual(S.(defs(k).id), reg.value(defs(k).id), defs(k).id);
            end
            tc.verifyEqual(S.planet_counts, [3 4 5]);
            tc.verifyEqual(S.axis_layout, 'offset');
        end

        function testManyInputsAtOnceAreAsOneByOne(tc)
            % A run sets a hundred inputs: their derived values are computed once, and nothing else differs.
            defs = gbd.params.definitions();
            ids = {defs(~strcmp({defs.kind}, 'derived')).id};
            for example = {'t56_a1', 'm601e'}
                from = gbd.params.Registry();
                gbd.lib.applyExample(from, example{1});
                values = cellfun(@(id) from.value(id), ids, 'UniformOutput', false);
                [one, all_] = deal(gbd.params.Registry(), gbd.params.Registry());
                sources = repmat({'betik'}, size(ids));
                for k = 1:numel(ids)
                    one.set(ids{k}, values{k}, sources{k});
                end
                all_.setAll(ids, values, sources);
                tc.verifyEqual(all_.toStruct(), one.toStruct());
                tc.verifyEqual(cellfun(@(d) all_.source(d), ids, 'UniformOutput', false), ...
                    cellfun(@(d) one.source(d), ids, 'UniformOutput', false));
                tc.verifyEqual([all_.revision(), numel(all_.conflicts())], [one.revision(), numel(one.conflicts())]);
            end
            tc.verifyError(@() all_.setAll({'n_prop_rpm', 'no_such_id'}, {1000, 1}, {'betik', 'betik'}), 'gbd:params:unknown');
            tc.verifyError(@() all_.setAll({'n_prop_rpm', 'axis_layout'}, {1000, 3}, {'betik', 'betik'}), 'gbd:params:value');
            tc.verifyEqual(all_.toStruct(), one.toStruct());  % nothing changed
        end

        function testInvalidValuesRejected(tc)
            reg = studyRegistry();
            tc.verifyError(@() reg.set('no_such_id', 1), 'gbd:params:unknown');
            tc.verifyError(@() reg.value('no_such_id'), 'gbd:params:unknown');
            tc.verifyError(@() reg.set('axis_layout', 'diagonal'), 'gbd:params:value');
            tc.verifyError(@() reg.set('axis_layout', 3), 'gbd:params:value');
            tc.verifyError(@() reg.set('P_TO_kW', '895'), 'gbd:params:value');
            tc.verifyError(@() reg.set('P_TO_kW', NaN), 'gbd:params:value');
            tc.verifyError(@() reg.set('P_TO_kW', 895 + 1i), 'gbd:params:value');
            tc.verifyError(@() reg.set('P_TO_kW', [895 900]), 'gbd:params:value');
            tc.verifyEqual(reg.value('P_TO_kW'), 895);        % nothing changed
            reg.set('axis_layout', "coaxial");                % a string is stored as char
            tc.verifyEqual(reg.value('axis_layout'), 'coaxial');
            reg.set('planet_counts', [4; 5]);                 % the vector parameter, kept as a row
            tc.verifyEqual(reg.value('planet_counts'), [4 5]);
        end

        function testCruiseBeyondTipLimitDoesNotThrow(tc)
            % M_tip_max a <= V: no propeller speed meets the limit. set and toStruct
            % still work and the value is not a usable number (a real NaN, with a
            % conflict on V_cruise_kmh: ConflictTest).
            reg = studyRegistry();
            reg.set('V_cruise_kmh', 1100);
            S = reg.toStruct();
            tc.verifyFalse(isreal(S.n_prop_max_rpm) && isfinite(S.n_prop_max_rpm));
        end

        function testDerivedFollowDependencyOrder(tc)
            % c is listed before the b it needs; the registry still computes b first.
            defs = [toyEntry('speed', 'driver', {}, [], 2), ...
                    toyEntry('c', 'derived', {'b'}, @(v) v.b + 1, []), ...
                    toyEntry('b', 'derived', {'speed'}, @(v) 10 * v.speed, [])];
            reg = gbd.params.Registry(defs);
            tc.verifyEqual(reg.value('c'), 21);
            reg.set('speed', 3);
            tc.verifyEqual(reg.value('c'), 31);
            err = [];
            try
                reg.set('c', 0);
            catch err
            end
            tc.assertNotEmpty(err);
            tc.verifyEqual(err.identifier, 'gbd:params:derived');
            tc.verifySubstring(err.message, 'speed');         % the input behind b
        end

        function testDependencyCycleRejected(tc)
            defs = [toyEntry('speed', 'driver', {}, [], 2), ...
                    toyEntry('p', 'derived', {'q', 'speed'}, @(v) v.q + v.speed, []), ...
                    toyEntry('q', 'derived', {'p'}, @(v) 2 * v.p, [])];
            tc.verifyError(@() gbd.params.Registry(defs), 'gbd:params:definitions');
        end

        function testChoiceRuleWithComputedAllowedList(tc)
            % A choice rule may compute its allowed choices from other values: it applies
            % only once they are given, its conflict names the inputs behind them, and
            % its reasons, functions of the values, give the whole text after the value.
            % A rule with a fixed list keeps the advice to choose one of it.
            defs = [toyChoice('shape', {'round', 'square'}, []), ...
                    toyChoice('fit', {'loose', 'tight'}, 'tight'), ...
                    toyChoice('finish', {'bare', 'painted'}, 'painted')];
            rules = [toyChoiceRule('fit', @(v) toyFits(v.shape), {'shape'}, ...
                         @(v, f) sprintf('%s parça %s ister.', v.shape, strjoin(toyFits(v.shape), ' ya da ')), ...
                         @(v, f) sprintf('A %s part takes %s.', v.shape, strjoin(toyFits(v.shape), ' or '))), ...
                     toyChoiceRule('finish', {'bare'}, {}, 'Boyanamaz.', 'It cannot be painted.')];
            reg = gbd.params.Registry(defs, rules);
            C = reg.conflicts();
            tc.verifyEqual({C.id}, {'finish'});               % shape not given: fit is not checked
            tc.verifyEqual(C.with, cell(1, 0));
            tc.verifyEqual(C.msg_tr, 'finish = painted. Boyanamaz. Şunu seç: bare.');
            tc.verifyEqual(C.msg_en, 'finish = painted. It cannot be painted. Choose bare.');
            reg.set('finish', 'bare');
            reg.set('shape', 'round');                        % round takes either fit
            tc.verifyEmpty(reg.conflicts());
            reg.set('shape', 'square');                       % square takes loose only
            C = reg.conflicts();
            tc.verifyEqual({C.id}, {'fit'});
            tc.verifyEqual(C.with, {'shape'});
            tc.verifyTrue(isnan(C.lo) && isnan(C.hi));
            tc.verifyEqual(C.msg_tr, 'fit = tight. square parça loose ister.');
            tc.verifyEqual(C.msg_en, 'fit = tight. A square part takes loose.');
            tc.verifyFalse(reg.stepComplete(1));
            reg.set('fit', 'loose');
            tc.verifyEmpty(reg.conflicts());
            tc.verifyTrue(reg.stepComplete(1));
            % a computed list needs its depends and reasons that are functions
            bad = rules(1); bad.depends = {};
            tc.verifyError(@() gbd.params.Registry(defs, bad), 'gbd:params:definitions');
            bad = rules(1); bad.reason_tr = 'boyanamaz';
            tc.verifyError(@() gbd.params.Registry(defs, bad), 'gbd:params:definitions');
            bad = rules(2); bad.allowed = {'glossy'};          % a fixed list holds choices only
            tc.verifyError(@() gbd.params.Registry(defs, bad), 'gbd:params:definitions');
        end
    end
end

function e = toyEntry(id, kind, depends, compute, default)
% One definition entry with the fields of gbd.params.definitions.
defs = gbd.params.definitions();
e = defs(strcmp({defs.id}, 'P_TO_kW'));
e.id = id;
e.kind = kind;
e.depends = depends;
e.compute = compute;
e.default = default;
if strcmp(kind, 'derived')
    e.lo = [];
    e.hi = [];
    e.formula_tex = id;
else
    e.lo = 0;
    e.hi = 10;
end
end

function e = toyChoice(id, choices, default)
% One choice input of step 1 with the fields of gbd.params.definitions.
e = toyEntry(id, 'driver', {}, [], default);
e.unit = '';
e.type = 'choice';
e.choices = choices;
e.lo = [];
e.hi = [];
end

function r = toyChoiceRule(id, allowed, depends, tr, en)
% A choice rule with the fields of gbd.params.definitions: allowed a fixed list or a
% function of the values.
r = struct('id', id, 'kind', 'choice', 'op', '', 'depends', {depends}, 'bound', [], ...
    'allowed', {allowed}, 'reason_tr', tr, 'reason_en', en);
end

function c = toyFits(shape)
% The fits a toy part of the given shape takes.
if strcmp(shape, 'round')
    c = {'loose', 'tight'};
else
    c = {'loose'};
end
end
