classdef OwnDataTest < matlab.unittest.TestCase
%OWNDATATEST Every engine is sized with its own data (gbd.arch.baseInputs, gbd.lib.applyEngine).
%   The T700 study keeps its inputs bit for bit, from its own rows. For any other engine no
%   value of the study reaches a design: a value is the engine's own, an estimate with the
%   design's own data that says so, or missing, and the parameter model then names what is
%   missing, what it is needed for and where one finds it. Another engine leaves nothing of
%   the one before behind, and a record of an earlier version says what changed.

    properties (Constant)
        OWN = {'overspeed', 'mission', 'n_cont_max', 'span1_extra', 'prop_span', 'prop_overhang', ...
            'M_1P', 'thrust_spectrum', 'shaft_d0_prop'}    % of rgb_inputs, the study's only
        ENGINES = {'pt6a_1971', 't56_a1', 'ct7_9'}
    end

    methods (Test)
        function testStudyInputsStayExact(tc)
            % beside them the running conditions of the planet bearing, which the earlier
            % project did not have
            want = studyInputs();
            want.roller = gbd.arch.baseInputs(gbd.params.derive(gbd.lib.studyCase())).roller;
            S = gbd.params.derive(gbd.lib.studyCase());
            want.propeller = [S.D_prop_m, S.prop_mass_kg, S.prop_blades];
            tc.verifyTrue(isequal(gbd.arch.m1.toLegacyInputs(S), want));
            % the example leaves the face width ratio to the search; the study held it at 0.8
            example = todayMaterials(applied('study_t700')).toStruct();
            tc.verifyTrue(isnan(example.face_width_ratio));
            example.face_width_ratio = 0.8;
            tc.verifyTrue(isequal(gbd.arch.m1.toLegacyInputs(example), want));
            tc.verifyTrue(isequal([110 101] / 100, [want.overspeed want.n_cont_max]));
            % every architecture takes the same inputs
            for code = {gbd.arch.catalog().code}
                S.architecture = code{1};
                tc.verifyTrue(isequal(gbd.arch.baseInputs(S), ...
                    rmfield(want, {'z1_range', 'u1_range', 'zs_range', 'zp_range'})), code{1});
            end
            % at another power the study keeps its values: nothing is scaled
            reg = applied('study_t700');
            reg.set('P_TO_kW', 700);
            reg.set('P_MC_kW', 700);
            in = gbd.arch.baseInputs(reg.toStruct());
            for f = tc.OWN
                tc.verifyTrue(isequal(in.(f{1}), want.(f{1})), f{1});
            end
        end

        function testOtherEnginesIgnoreTheStudy(tc)
            % the values only the study may have, changed in the legacy inputs, change
            % nothing for another engine, and none of them comes back in its inputs
            base = exampleInputs();
            changed = base;
            for f = tc.OWN
                changed.(f{1}) = base.(f{1}) * 1.7;
            end
            for id = [tc.ENGINES, {'custom'}]
                S = caseOf(id{1}).toStruct();
                in = gbd.arch.baseInputs(S);
                tc.verifyTrue(isequal(gbd.arch.baseInputs(S, changed), in), id{1});
                tc.verifyNotEqual(in.mission, base.mission, id{1});
                tc.verifyNotEqual(in.thrust_spectrum, base.thrust_spectrum, id{1});
                tc.verifyNotEqual([in.M_1P, in.prop_overhang, in.prop_span, in.span1_extra], ...
                    [base.M_1P, base.prop_overhang, base.prop_span, base.span1_extra], id{1});
                tc.verifyEqual(in.shaft_d0_prop, gbd.arch.layout.propStart(in), id{1});
                tc.verifyTrue(isfield(in, 'origin'), id{1});
            end
            % no library or example value of another engine carries the study's overload,
            % thrust, life or propeller inertia
            for id = tc.ENGINES
                S = applied(id{1}).toStruct();
                tc.verifyNotEqual(S.K_use, base.K_over, id{1});
                tc.verifyNotEqual(S.L10_req_h, base.L10_req, id{1});
                tc.verifyTrue(isnan(S.thrust_N), id{1});
                tc.verifyNotEqual(S.prop_Ip_use, 15 / (76.4 * 2.67^2) * S.prop_mass_kg * S.D_prop_m^2, id{1});
            end
        end

        function testNoDefaultHoldsAStudyValue(tc)
            reg = gbd.params.Registry();
            for id = {'K_transient', 'T_transient_Nm', 'thrust_N', 'prop_Ip_kgm2', 'n_over_pct', 'n_cont_pct', ...
                    'mission_t', 'mission_T', 'mission_F_N', 'mission_V_kmh', 'mission_h_m', 'M_1P_Nm', ...
                    'prop_chord_mm', 'S_wing_m2', 'b_wing_m', 'V_climb_kmh', 'prop_cg_mm', ...
                    'overhang_mm', 'span_prop_mm', 'span_stage_mm', 'gyro_yaw_rads', 'gyro_pitch_rads', 'gyro_nz'}
                tc.verifyTrue(isnan(reg.value(id{1})), id{1});
                tc.verifyEqual(reg.source(id{1}), '', id{1});
            end
            tc.verifyEmpty(reg.value('L10_req_h'));
            % the only values that start filled are rules and choices
            tc.verifyEqual(reg.value('aircraft_category'), 'auto');
            tc.verifyEqual({reg.value('mission_mode'), reg.value('onep_mode')}, {'given', 'given'});
            % the manoeuvre waits for the take-off mass, which has to be entered, and follows it
            used = @() [reg.value('gyro_yaw_use'), reg.value('gyro_pitch_use'), reg.value('gyro_nz_use')];
            tc.verifyEmpty(used());
            reg.set('MTOW_kg', 5000);
            tc.verifyEqual(used(), [2.5 1 2.5]);
            reg.set('MTOW_kg', 20000);
            tc.verifyEqual(used(), [1.5 1 3.2]);
        end

        function testEstimatesFollowTheirInputs(tc)
            % each estimate against its own relation, and again after its inputs change
            reg = caseOf('custom');
            for P = [600 900]
                reg.set('P_TO_kW', P);
                reg.set('P_MC_kW', P);
                for D = [2 2.4]
                    reg.set('D_prop_m', D);
                    S = reg.toStruct();
                    A = pi * D^2 / 4;
                    tc.verifyEqual(S.thrust_use_N, (2 * 1.225 * A * (P * 1e3)^2)^(1/3), 'RelTol', 1e-5);
                    tc.verifyEqual(S.prop_Ip_use, 0.40 * S.prop_mass_kg * D^2 / 12, 'RelTol', 1e-12);
                    tc.verifyEqual(S.K_use, 1.25);
                    o = struct('P_W', P * 1e3, 'D_m', D, 'B', 4, 'chord_m', 0.2, 'n_rpm', S.n_prop_rpm, ...
                        'V_ms', 200 / 3.6, 'rho', densityAt(0), 'a_ms', gbd.phys.isa(0), ...
                        'm_kg', S.MTOW_kg, 'S_m2', 26, 'b_m', 15);
                    [M, d] = gbd.phys.onePMoment(o);
                    o.alpha_deg = d.alpha_deg;                  % the larger of the two ways
                    tc.verifyEqual(S.M_1P_use_Nm, max(M, gbd.phys.onePByActivity(o)), 'RelTol', 1e-9);
                    in = gbd.arch.baseInputs(S);
                    tc.verifyEqual([in.thrust, in.Ip_prop, in.K_over, in.M_1P], ...
                        [S.thrust_use_N, S.prop_Ip_use, S.K_use, S.M_1P_use_Nm]);
                    tc.verifyEqual({in.origin.thrust, in.origin.Ip_prop, in.origin.K_over, in.origin.M_1P}, ...
                        {'bound', 'estimate', 'rule', 'estimate'});
                end
            end
            % the overload factor from the engine's transient limit, over the design torque
            T_TO = reg.value('T_TO_Nm');
            reg.set('T_transient_Nm', 1.4 * T_TO);
            tc.verifyEqual(reg.value('K_use'), 1.4, 'RelTol', 1e-12);
            reg.set('T_lim_Nm', 1.1 * T_TO);
            tc.verifyEqual(reg.value('K_use'), 1.4 / 1.1, 'RelTol', 1e-12);
            reg.set('flat_pct', 10);                            % the limits fall together
            tc.verifyEqual(reg.value('K_use'), 1.4 / 1.1, 'RelTol', 1e-12);
            % the published transient torques reach the sizing
            S = applied('ct7_9').toStruct();
            tc.verifyEqual(S.K_use * S.T_design_Nm, 814, 'RelTol', 1e-9);
            S = applied('pt6a_1971').toStruct();
            tc.verifyEqual(S.K_use * S.T_design_Nm * S.i_total, 2847.2, 'RelTol', 1e-3);
        end

        function testOnePNeedsTheSlowClimb(tc)
            % without the climb no estimate; a step of the mission raises the moment only
            % when it is larger, a standing step has none
            reg = caseOf('custom');
            [M, steps] = gbd.arch.onePOf(reg.toStruct());
            tc.verifyEqual(M, reg.value('M_1P_use_Nm'));
            tc.verifyEqual(steps.V_kmh, 200);
            reg.set('mission_V_kmh', [0 160 400]);
            reg.set('mission_h_m', [0 0 6000]);
            [M, steps] = gbd.arch.onePOf(reg.toStruct());
            tc.verifyEqual([steps.V_kmh; steps.h_m; steps.share], [200 160 400; 0 0 6000; 1 0.8 0.5]);
            tc.verifyEqual(M, max(steps.M_Nm));
            tc.verifyEqual(M, reg.value('M_1P_use_Nm'));
            tc.verifyGreaterThan(M, steps.M_Nm(1));             % 160 km/h is slower
            reg.set('V_climb_kmh', []);
            tc.verifyTrue(isnan(reg.value('M_1P_use_Nm')));
        end

        function testUnknownBladeGivesARangeAndItsLargestValue(tc)
            % without the blade width three blades by their activity factor and two ways: the
            % design takes the largest moment, the pages show the smallest and the largest
            reg = caseOf('custom');
            reg.set('prop_chord_mm', []);
            S = reg.toStruct();
            [M, steps] = gbd.arch.onePOf(S);
            tc.verifyEqual(steps.AF, [90 115 140]);
            tc.verifySize(steps.flight_Nm, [2 3]);
            tc.verifyEqual(steps.range_Nm, [min(steps.flight_Nm(:)) max(steps.flight_Nm(:))]);
            tc.verifyEqual([M, S.M_1P_use_Nm], steps.range_Nm([2 2]));
            tc.verifyLessThan(steps.range_Nm(1), M);
            tc.verifyGreaterThan(diff(steps.flight_Nm, 1, 2), 0);       % a wider blade, a larger moment
            for j = 1:3                                 % each is the moment of a blade that wide
                S.prop_chord_mm = steps.AF(j) * S.D_prop_m * 1e3 / 1560;
                [~, own] = gbd.arch.onePOf(S);
                tc.verifyEqual(own.flight_Nm, steps.flight_Nm(:, j), 'RelTol', 1e-9);
            end
            % the origins and the notice carry the range; a given value has none
            O = gbd.lib.origins(reg.toStruct(), sourcesOf(reg));
            tc.verifyEqual(O(strcmp({O.id}, 'M_1P_Nm')).range, steps.range_Nm);
            J = O(strcmp({O.id}, 'prop_Ip_kgm2'));
            tc.verifyEqual(J.range, [0.75 1] * J.value, 'RelTol', 1e-12);
            reg.set('prop_Ip_kgm2', 7);
            reg.set('M_1P_Nm', 1234);
            O = gbd.lib.origins(reg.toStruct(), sourcesOf(reg));
            tc.verifyEmpty([O(ismember({O.id}, {'M_1P_Nm', 'prop_Ip_kgm2'})).range]);
        end

        function testDesignMomentOfTheShaft(tc)
            % the bending moment the shaft of the engine was built for raises the fatigue load
            % of the propeller shaft, never lowers it, and leaves the bearings alone
            reg = caseOf('custom');
            S = reg.toStruct();
            in = gbd.arch.baseInputs(S);
            tc.verifyFalse(isfield(in, 'M_shaft'));
            for M = [0.5 2] * gbd.arch.layout.propMoments(in)
                reg.set('M_shaft_Nm', M);
                own = gbd.arch.baseInputs(reg.toStruct());
                tc.verifyEqual(own.M_shaft, M);
                tc.verifyEqual(own.M_1P, in.M_1P);
                [a, b] = gbd.arch.layout.propMoments(own);
                in.prop_overhang = own.prop_overhang;      % a thicker shaft has wider bearings
                [Malt, Mlim] = gbd.arch.layout.propMoments(in);
                tc.verifyEqual([a b], [max(Malt, M) Mlim]);
            end
            O = gbd.lib.origins(reg.toStruct(), sourcesOf(reg));
            tc.verifyEqual(O(strcmp({O.id}, 'M_shaft_Nm')).origin, 'user');
            % the T56-A-1 has its own, 100,000 in·lb (SAE 550075)
            in = gbd.arch.baseInputs(applied('t56_a1').toStruct());
            tc.verifyEqual(in.M_shaft, 11298);
            tc.verifyEqual(in.M_shaft, 1e5 * 0.112984829, 'RelTol', 1e-4);
        end

        function testGivenValueWinsOverTheEstimate(tc)
            reg = caseOf('custom');
            given = {'K_transient', 1.3, 'K_use'; 'thrust_N', 9000, 'thrust_use_N'; ...
                'prop_Ip_kgm2', 7, 'prop_Ip_use'; 'M_1P_Nm', 1234, 'M_1P_use_Nm'};
            for j = 1:size(given, 1)
                before = reg.value(given{j, 3});
                reg.set(given{j, 1}, given{j, 2});
                tc.verifyEqual(reg.value(given{j, 3}), given{j, 2}, given{j, 1});
                reg.set(given{j, 1}, []);                       % and the estimate comes back
                tc.verifyEqual(reg.value(given{j, 3}), before, given{j, 1});
                reg.set(given{j, 1}, given{j, 2});
            end
            layout = {'overhang_mm', 180, 'prop_overhang'; 'span_prop_mm', 260, 'prop_span'; ...
                'span_stage_mm', 33, 'span1_extra'};
            for j = 1:size(layout, 1)
                reg.set(layout{j, 1}, layout{j, 2});
            end
            in = gbd.arch.baseInputs(reg.toStruct());
            tc.verifyEqual([in.K_over, in.thrust, in.Ip_prop, in.M_1P], [1.3 9000 7 1234]);
            tc.verifyEqual([in.prop_overhang, in.prop_span, in.span1_extra], [180 260 33]);
            tc.verifyEqual(unique({in.origin.K_over, in.origin.thrust, in.origin.Ip_prop, in.origin.M_1P, ...
                in.origin.prop_overhang, in.origin.prop_span, in.origin.span1_extra, in.origin.prop_cg}), {'given'});
            % left out, the moment is 0 whatever is known of it
            reg.set('onep_mode', 'left_out');
            tc.verifyEqual(reg.value('M_1P_use_Nm'), 0);
            in = gbd.arch.baseInputs(reg.toStruct());
            tc.verifyEqual({in.M_1P, in.origin.M_1P}, {0, 'left_out'});
        end

        function testMissingNamesWhatAndWhere(tc)
            reg = gbd.params.Registry();
            M = reg.missing();
            tc.verifyEqual({M.id}, {'mission_mode', 'M_1P_Nm', 'L10_req_h', 'n_over_pct', 'n_cont_pct', ...
                'prop_cg_mm'});
            tc.verifyEqual([M.blocks], [true true true false false false]);
            tc.verifyEqual({M(1).ways, M(2).ways, M(3).ways}, ...
                {{'enter', 'continuous'}, {'enter', 'estimate', 'left_out'}, {'enter'}});
            for m = M
                for lang = {'tr', 'en'}
                    for part = {'why_', 'where_'}
                        s = m.([part{1} lang{1}]);
                        tc.verifyGreaterThan(numel(s), 40, m.id);
                        tc.verifyEmpty(rawIds(s, lang{1}), s);
                    end
                end
            end
            % a step is incomplete, and a run does not start, while what a run needs is missing
            reg = caseOf('custom');
            tc.assertTrue(all(arrayfun(@(k) reg.stepComplete(k), 1:3)));
            tc.verifyFalse(any([reg.missing().blocks]));
            reg.set('mission_T', []);
            reg.set('prop_chord_mm', []);
            reg.set('S_wing_m2', []);
            tc.verifyFalse(reg.stepComplete(2));
            tc.verifyTrue(reg.stepComplete(1) && reg.stepComplete(3));
            M = reg.missing();
            tc.verifyEqual({M([M.blocks]).id}, {'mission_mode', 'M_1P_Nm'});
            tc.verifyEqual(M(2).lacks, {'S_wing_m2'});          % the blade width is not needed
            res = gbd.run(reg);
            tc.verifyFalse(res.ok);
            tc.verifyEmpty(res.trace);
            for m = M([M.blocks])
                for lang = {'tr', 'en'}
                    text = struct('tr', res.message, 'en', res.message_en).(lang{1});
                    tc.verifySubstring(text, m.(['why_' lang{1}]));
                    tc.verifySubstring(text, m.(['where_' lang{1}]));
                    tc.verifyEmpty(rawIds(text, lang{1}), text);
                end
            end
            % the two choices the user makes in sight open the run again
            reg.set('mission_mode', 'continuous');
            reg.set('onep_mode', 'left_out');
            tc.verifyTrue(reg.stepComplete(2));
            tc.verifyFalse(any([reg.missing().blocks]));
        end

        function testADistanceFromTheBoxIsNotThePropellersOwn(tc)
            % the room the app makes for the accessory gearbox (gbd.agb.again): its origin is said
            % in both languages, the propeller's centre of gravity is still asked for, and another
            % engine clears it; an entered distance holds the centre of gravity
            reg = applied('pt6a_1971');
            reg.set('overhang_mm', 100);
            tc.verifyFalse(ismember('prop_cg_mm', {reg.missing().id}));
            reg.set('overhang_mm', 100, gbd.agb.fromBox());
            tc.verifyTrue(ismember('prop_cg_mm', {reg.missing().id}));
            for lang = {'tr', 'en'}
                R = gbd.lib.ownData(reg, lang{1});
                r = R(strcmp({R.id}, 'overhang_mm'));
                tc.verifyEqual(r.origin, 'agb');
                tc.verifyEqual(gbd.lib.originName(r.origin, lang{1}), gbd.ui.str('src_agb', lang{1}));
                tc.verifyEqual(char(r.source), gbd.ui.str('src_agb', lang{1}));
                tc.verifyTrue(ismember('prop_cg_mm', {R.id}));
            end
            gbd.lib.applyEngine(reg, 'ct7_9');
            tc.verifyTrue(isnan(reg.toStruct().overhang_mm));
        end

        function testContinuousMissionIsOneStep(tc)
            reg = caseOf('custom');
            reg.set('P_MC_kW', 480);
            reg.set('mission_mode', 'continuous');
            S = reg.toStruct();
            m = gbd.arch.missionOf(S);
            tc.verifyEqual({m.t, m.T, m.basis, m.F_basis}, {1, 480 / 600, 'continuous', 'bound'}, 'RelTol', 1e-12);
            tc.verifyEqual(m.F, gbd.phys.discThrust(480e3, S.D_prop_m, S.V_cruise_kmh / 3.6, densityAt(S.h_cruise_m)), ...
                'RelTol', 1e-12);
            in = gbd.arch.baseInputs(S);
            tc.verifyEqual({in.mission, in.thrust_spectrum}, {[1 0.8], [1 m.F]}, 'RelTol', 1e-12);
            % the steps given: the thrust of a step is that of its power, at its airspeed,
            % the most a standing propeller gives while that is not known
            reg.set('mission_mode', 'given');
            S = reg.toStruct();
            m = gbd.arch.missionOf(S);
            tc.verifyEqual([m.t, m.T], [0.1 1; 0.2 0.8; 0.7 0.5]);
            tc.verifyEqual(m.F(1), S.thrust_use_N, 'RelTol', 1e-12);
            tc.verifyEqual(m.F / m.F(1), m.T.^(2/3), 'RelTol', 1e-9);
            reg.set('mission_V_kmh', [0 200 400]);
            flying = gbd.arch.missionOf(reg.toStruct());
            tc.verifyEqual(flying.F(1), m.F(1));
            tc.verifyTrue(all(flying.F(2:3) < m.F(2:3)));
            reg.set('mission_F_N', [9000 7000 4000]);
            m = gbd.arch.missionOf(reg.toStruct());
            tc.verifyEqual({m.F, m.F_basis}, {[9000; 7000; 4000], 'given'});
        end

        function testChangingTheEngineClearsItsData(tc)
            % from the study, as its example enters it, to every other engine and to a
            % custom one: no value of the study stays, whatever input it is in
            study = applied('study_t700');
            defs = gbd.params.definitions();
            inputs = defs(~strcmp({defs.kind}, 'derived') & ~strcmp({defs.id}, 'engine_id'));
            fresh = gbd.params.Registry();
            for id = [tc.ENGINES, {'custom'}]
                reg = copy(study);
                reg.set('engine_id', id{1});
                gbd.lib.applyEngine(reg, id{1});
                for d = inputs
                    what = [id{1} ' ' d.id];
                    tc.verifyFalse(contains(reg.source(d.id), 'study_'), what);
                    if ~startsWith(reg.source(d.id), ['kütüphane: ' id{1} ' ('])
                        tc.verifyTrue(isequaln(reg.value(d.id), fresh.value(d.id)), what);
                        tc.verifyEqual(reg.source(d.id), fresh.source(d.id), what);
                    end
                end
                tc.verifyFalse(reg.stepComplete(1), id{1});
            end
            % what the user entered stays, but for the ratings of an engine from the library;
            % one step of the mission entered keeps the whole of it
            reg = copy(study);
            reg.set('L10_req_h', 7500);
            reg.set('V_cruise_kmh', 480);
            reg.set('mission_t', [0.5 0.5]);
            reg.set('T_lim_Nm', 450);
            gbd.lib.applyEngine(reg, 't56_a1');
            tc.verifyEqual([reg.value('L10_req_h'), reg.value('V_cruise_kmh')], [7500 480]);
            tc.verifyEqual(reg.value('mission_t'), [0.5 0.5]);
            tc.verifyTrue(isnan(reg.value('T_lim_Nm')));
            tc.verifyEqual(reg.value('n_over_pct'), 115.77);
            tc.verifyEqual(reg.value('M_1P_Nm'), 5875);
            % a custom engine keeps the ratings the user entered
            reg = gbd.params.Registry();
            reg.set('P_TO_kW', 700);
            reg.set('n_over_pct', 105);
            gbd.lib.applyEngine(reg, 'custom');
            tc.verifyEqual([reg.value('P_TO_kW'), reg.value('n_over_pct')], [700 105]);
            % and an example after an example leaves nothing either
            reg = copy(study);
            gbd.lib.applyExample(reg, 'pt6a_1971');
            tc.verifyTrue(isequaln(reg.toStruct(), applied('pt6a_1971').toStruct()));
        end

        function testMissionRowsMustAgree(tc)
            reg = caseOf('custom');
            tc.assertEmpty(reg.conflicts());
            bad = {'mission_t', [0.1 0.2 0.6]; 'mission_T', [1 0.8]; 'mission_T', [0 0 0]; ...
                'mission_F_N', [9000 7000]; 'mission_V_kmh', [100 200 300 400]; 'mission_h_m', 0; ...
                'mission_F_N', [1e5 7000 4000]};
            for j = 1:size(bad, 1)
                [id, x] = bad{j, :};
                kept = reg.value(id);
                reg.set(id, x);
                C = reg.conflicts();
                tc.verifyEqual({C.id}, {id}, id);
                tc.verifyFalse(reg.stepComplete(2), id);
                P = reg.explain(id);
                for lang = {'tr', 'en'}
                    text = gbd.ui.readableText(C(1).(['msg_' lang{1}]), lang{1});
                    tc.verifyEmpty(rawIds(text, lang{1}), text);
                    tc.verifyNotEmpty(P.(['why_' lang{1}]), id);
                    tc.verifyNotEmpty(gbd.ui.conflictHtml(reg, C, lang{1}), id);
                end
                reg.set(id, kept);
                tc.verifyEmpty(reg.conflicts(), id);
            end
            % rounded shares pass, and the design takes them with the sum 1
            reg.set('mission_t', [0.333 0.333 0.333]);
            tc.verifyEmpty(reg.conflicts());
            tc.verifyEqual(gbd.arch.missionOf(reg.toStruct()).t, [1; 1; 1] / 3, 'RelTol', 1e-12);
        end

        function testSpansComeFromTheDesign(tc)
            % the layout of an engine that gives none: whole numbers that grow with the
            % shaft, room for the parts, and the bearings at the span carry their load, which
            % they do at no shorter span that has the room (for a bore that is not in the
            % catalogue the next smaller one counts)
            small = gbd.arch.baseInputs(caseOf('custom').toStruct());
            large = gbd.arch.baseInputs(caseOf('t56_a1').toStruct());
            for f = {'prop_overhang', 'prop_span', 'span1_extra'}
                tc.verifyEqual(small.(f{1}), round(small.(f{1})), f{1});
                tc.verifyGreaterThan(large.(f{1}), small.(f{1}), f{1});
            end
            T = gbd.calc.bearing.catalog();
            T = T(T.type == "cyl_roller", :);
            for in = {small, large}
                p = gbd.arch.layout.propShaft(in{1});
                B = 0.22 * (1.6 * p.sh.d_o + 20);
                room = 2.2 * B + 10;
                tc.verifyGreaterThanOrEqual(in{1}.prop_span, room);
                tc.verifyGreaterThanOrEqual(in{1}.prop_overhang, 1.7 * B + 25);
                rows = T(T.d == max(T.d(T.d <= p.sh.d_o)), :);
                carries = @(r) any(rows.C >= r.C_req & rows.C0 >= r.C0_req);
                tc.verifyTrue(carries(p.roller_out) && carries(p.roller_in));
                shorter = in{1};
                shorter.prop_span = shorter.prop_span - 5;
                p = gbd.arch.layout.propShaft(shorter);
                tc.verifyTrue(shorter.prop_span < room || ~carries(p.roller_out));
            end
            % a heavy propeller far out on the shaft of a small engine: the shaft is made
            % stiff enough for its critical speed, 5 mm less would not do
            reg = caseOf('custom');
            reg.set('P_TO_kW', 100);
            reg.set('P_MC_kW', 100);
            reg.set('prop_Ip_kgm2', 0.5);
            reg.set('overhang_mm', 400);
            in = gbd.arch.baseInputs(reg.toStruct());
            p = gbd.arch.layout.propShaft(in);
            tc.verifyTrue(p.ncr_ok);
            tc.verifyEqual(p.sh.d_o, in.shaft_d0_prop);         % set by the critical speed
            tc.verifyLessThan(critical_speed('overhung', p.sh.d_o - 5, 0.6 * (p.sh.d_o - 5), in.prop_span, ...
                in.m_prop, in.prop_overhang, in), 1.2 * in.n_cont_max * in.n_prop);
            % the centre of gravity adds its distance
            reg = caseOf('custom');
            reg.set('prop_cg_mm', 120);
            in = gbd.arch.baseInputs(reg.toStruct());
            tc.verifyGreaterThanOrEqual(in.prop_overhang, small.prop_overhang + 120);
            tc.verifyEqual({small.origin.prop_cg, in.origin.prop_cg}, {'none', 'given'});
        end

        function testUnknownLimitsAreCheckedAtTheRatedSpeed(tc)
            reg = caseOf('custom');
            in = gbd.arch.baseInputs(reg.toStruct());
            tc.verifyEqual([in.overspeed, in.n_cont_max], [1 1]);
            tc.verifyEqual({in.origin.overspeed, in.origin.n_cont_max}, {'none', 'none'});
            reg.set('n_over_pct', 108);
            reg.set('n_cont_pct', 103);
            in = gbd.arch.baseInputs(reg.toStruct());
            tc.verifyEqual([in.overspeed, in.n_cont_max], [1.08 1.03], 'RelTol', 1e-15);
        end

        function testOldRecordOfTheStudyKeepsItsInputs(tc)
            % the inputs an earlier version saved give the inputs it took, at the study's
            % own power and thrust and at others, where that version scaled. Only the face width
            % ratio, which that version held at 0.8 and did not save, is now searched
            want = rmfield(studyInputs(), {'z1_range', 'u1_range', 'zs_range', 'zp_range'});
            want.roller = gbd.arch.baseInputs(gbd.params.derive(gbd.lib.studyCase())).roller;
            [old, src] = earlier(tc, 'study_t700');
            want.propeller = [old.D_prop_m, old.prop_mass_kg, old.prop_blades];
            [S, sources, notes] = gbd.lib.ownValues(old, src);
            tc.verifyEmpty(notes);
            tc.verifyEqual({S.mat_gear, S.mat_housing, sources.mat_gear}, {'P53', 'A357', gbd.ui.str('src_earlier', 'tr')}, ...
                'the materials it was calculated with');
            tc.verifyTrue(isnan(entered(S, sources).face_width_ratio));
            tc.verifyTrue(isequal(gbd.arch.baseInputs(held(S, sources)), want));
            tc.verifyTrue(startsWith(sources.M_1P_Nm, 'kütüphane: study_t700 ('));
            % the same from a script, whose missing values were those of the study
            script = rmfield(old, {'K_transient', 'thrust_N', 'L10_req_h'});
            [S, sources] = gbd.lib.ownValues(script, struct());
            tc.verifyTrue(isequal(gbd.arch.baseInputs(held(S, sources)), want));
            old.n_prop_rpm = 1500;
            old.thrust_N = 10000;
            [S, sources, notes] = gbd.lib.ownValues(old, src);
            tc.verifyEmpty(notes);
            tc.verifyEqual(S.M_1P_Nm, 2000 * 1700 / 1500, 'RelTol', 1e-12);
            tc.verifyEqual(S.mission_F_N, [9000 1500 1000], 'RelTol', 1e-12);
            tc.verifyEqual(sources.M_1P_Nm, gbd.ui.str('src_earlier', 'tr'));
            % a record of this version comes back as it is
            now = applied('ct7_9').toStruct();
            [S, ~, notes] = gbd.lib.ownValues(now, struct());
            tc.verifyTrue(isequaln(S, now));
            tc.verifyEmpty(notes);
        end

        function testOldRecordOfAnotherEngineNamesWhatChanged(tc)
            defs = gbd.params.definitions();
            for id = [tc.ENGINES, {'custom'}]
                [old, src] = earlier(tc, id{1});
                [S, sources, notes] = gbd.lib.ownValues(old, src);
                for f = {'K_transient', 'thrust_N', 'L10_req_h'}
                    tc.verifyFalse(strcmp(sources.(f{1}), 'varsayılan'), [id{1} ' ' f{1}]);
                end
                reg = gbd.params.Registry();
                for f = reshape(fieldnames(S), 1, [])
                    if ~reg.isDerived(f{1})
                        reg.set(f{1}, S.(f{1}), sources.(f{1}));
                    end
                end
                P = reg.toStruct();
                tc.verifyNotEqual(P.K_use, 1.375, id{1});
                % each value that is not the one of that version is named, in words
                changed = {'K_transient', 'L10_req_h', 'mission_t', 'mission_T', 'M_1P_Nm', 'overhang_mm', ...
                    'span_prop_mm', 'span_stage_mm'};
                for f = changed
                    label = defs(strcmp({defs.id}, f{1}));
                    tc.verifyEqual(nnz(startsWith({notes.msg_tr}, [label.label_tr ':'])), 1, [id{1} ' ' f{1}]);
                    tc.verifyEqual(nnz(startsWith({notes.msg_en}, [label.label_en ':'])), 1, [id{1} ' ' f{1}]);
                end
                for n = notes
                    tc.verifyEqual(n.code, 'own_data');
                    tc.verifyEmpty(rawIds(n.msg_tr, 'tr'), n.msg_tr);
                    tc.verifyEmpty(rawIds(n.msg_en, 'en'), n.msg_en);
                end
            end
            % the same limit is no change: 110 % for the PT6A as for the study
            [old, src] = earlier(tc, 'pt6a_1971');
            [S, ~, notes] = gbd.lib.ownValues(old, src);
            tc.verifyEqual(S.n_over_pct, 110);
            tc.verifyFalse(any(startsWith({notes.msg_tr}, 'Kısa süreli devir sınırı')));
            % what a user or a script entered stays
            src.L10_req_h = 'kullanıcı';
            src.K_transient = 'betik';
            [S, ~, notes] = gbd.lib.ownValues(old, src);
            tc.verifyEqual([S.L10_req_h, S.K_transient], [12000 1.375]);
            tc.verifyFalse(any(startsWith({notes.msg_tr}, 'İstenen rulman ömrü')));
        end

        function testEveryQuantitySaysWhereItComesFrom(tc)
            % the origin of each quantity of an engine, from the values and their sources
            of = @(reg) gbd.lib.origins(reg.toStruct(), sourcesOf(reg));
            O = of(applied('study_t700'));
            tc.verifyEqual(unique({O(~strcmp({O.id}, 'prop_cg_mm')).origin}), {'study'});
            want = {
                'pt6a_1971', {'K_transient' 'family'; 'n_over_pct' 'published'; 'mission_t' 'continuous'; ...
                    'thrust_N' 'bound'; 'M_1P_Nm' 'estimate'; 'L10_req_h' 'assumed'; 'overhang_mm' 'design'}
                't56_a1', {'K_transient' 'rule'; 'n_over_pct' 'family'; 'mission_t' 'estimate'; ...
                    'mission_F_N' 'bound'; 'prop_Ip_kgm2' 'published'; 'M_1P_Nm' 'estimate'; 'L10_req_h' 'family'}
                'ct7_9', {'K_transient' 'published'; 'n_cont_pct' 'published'; 'prop_Ip_kgm2' 'estimate'; ...
                    'prop_cg_mm' 'none'; 'span_prop_mm' 'design'}
                'custom', {'mission_t' 'user'; 'M_1P_Nm' 'estimate'; 'K_transient' 'rule'; 'L10_req_h' 'user'}};
            for j = 1:size(want, 1)
                O = of(caseOf(want{j, 1}));
                tc.verifyFalse(any(strcmp({O.origin}, 'study')), want{j, 1});
                for w = want{j, 2}'
                    tc.verifyEqual(O(strcmp({O.id}, w{1})).origin, w{2}, [want{j, 1} ' ' w{1}]);
                end
            end
            S = caseOf('custom').toStruct();
            tc.verifyEqual(O(strcmp({O.id}, 'M_1P_Nm')).value, S.M_1P_use_Nm);
        end

        function testThePageSaysWhatStandsInForMissingData(tc)
            % the input page with an example: an empty field says in a word what the design
            % takes instead and in its tooltip in a sentence; the status of the step names
            % the data the checks do without. The study has everything
            app = GearboxDesigner('Visible', 'off');
            tc.addTeardown(@delete, app);
            applyExample(app, 'ct7_9');
            for lang = {'tr', 'en'}
                L = lang{1};
                setLanguage(app, L);
                T = gbd.ui.str(L);
                want = {'thrust_N', 'bound'; 'prop_Ip_kgm2', 'estimate'; 'overhang_mm', 'design'; ...
                    'prop_cg_mm', 'none'; 'M_1P_Nm', 'estimate'; ...
                    'mission_t', 'continuous'; 'K_transient', 'computed'};
                for w = want'
                    h = app.Fields.(w{1});
                    tc.verifyEqual({h.Value, h.Placeholder}, {'', T.(['owndata_field_' w{2}])}, [L ' ' w{1}]);
                end
                tc.verifySubstring(strjoin(cellstr(app.Fields.thrust_N.Tooltip), newline), T.input_now_thrust_N, L);
                tc.verifyEqual(app.Fields.T_corner_C.Placeholder, T.ui_optional, L);      % no data of the engine
                tc.verifyEqual(app.StepStatus(2).Text, gbd.ui.esc(sprintf(T.owndata_step_lack, ...
                    T.owndata_name_prop_cg_mm)), L);
                tc.verifyEqual(char(app.StepStatus(2).WordWrap), 'on', L);        % two lines in a narrow panel
            end
            applyExample(app, 'study_t700');
            tc.verifyEqual(app.StepStatus(2).Text, gbd.ui.esc(gbd.ui.str('ui_step_ok', 'en')));
        end

        function testSourcesReadInBothLanguages(tc)
            % the source of an engine's own row names its document in the language asked for
            reg = applied('t56_a1');
            D = gbd.lib.engineData('t56_a1');
            d = D(strcmp({D.quantity}, 'M_1P_Nm'));
            tr = gbd.report.sourceText(reg.source('M_1P_Nm'), 'tr');
            en = gbd.report.sourceText(reg.source('M_1P_Nm'), 'en');
            tc.verifySubstring(tr, d.source(1:60));
            tc.verifySubstring(en, d.source_en(1:60));
            tc.verifyTrue(startsWith(en, 'library: '));
        end
    end
end

function rho = densityAt(h)
% The density of the standard atmosphere at h [m], [kg/m³].
[~, ~, rho] = gbd.phys.isa(h);
end

function reg = applied(id)
% A new registry with the example id.
reg = gbd.params.Registry();
gbd.lib.applyExample(reg, id);
end

function s = sourcesOf(reg)
% The source of every value of reg, by id, as a run gives them.
s = struct();
for f = reshape(fieldnames(reg.toStruct()), 1, [])
    s.(f{1}) = reg.source(f{1});
end
end

function reg = caseOf(id)
% An engine with every input a run needs: an example, or a student's own engine with a
% mission and the data of the 1P estimate.
if ~strcmp(id, 'custom')
    reg = applied(id);
    return
end
reg = gbd.params.Registry();
values = {'engine_id', 'custom'; 'P_TO_kW', 600; 'P_MC_kW', 600; 'n_out_rpm', 30000; 'D_prop_m', 2.4; ...
    'M_tip_max', 0.9; 'V_cruise_kmh', 420; 'h_cruise_m', 6000; 'MTOW_kg', 4800; 'S_wing_m2', 26; ...
    'b_wing_m', 15; 'V_climb_kmh', 200; 'axis_layout', 'any'; 'prop_config', 'tractor'; 'n_prop_rpm', 2000; ...
    'prop_mass_kg', 60; 'prop_blades', 4; 'prop_chord_mm', 200; 'mission_t', [0.1 0.2 0.7]; ...
    'mission_T', [1 0.8 0.5]; 'L10_req_h', 6000; 'gear_steel', 'carb_1500'};
for k = 1:size(values, 1)
    reg.set(values{k, 1}, values{k, 2});
end
end

function [S, src] = earlier(tc, id)
% The inputs a project file of the earlier version holds for the example id (or a custom
% engine), with their sources: without the inputs of this version, the overload factor,
% thrust and life at the values every new project started with.
if strcmp(id, 'custom')
    reg = caseOf(id);
else
    reg = applied(id);
end
defs = gbd.params.definitions();
new = {'n_over_pct', 'n_cont_pct', 'T_transient_Nm', 'S_wing_m2', 'b_wing_m', 'V_climb_kmh', 'prop_chord_mm', ...
    'prop_cg_mm', 'mission_mode', 'mission_t', 'mission_T', 'mission_F_N', 'mission_V_kmh', 'mission_h_m', ...
    'onep_mode', 'M_1P_Nm', 'M_shaft_Nm', 'aircraft_category', 'gyro_yaw_rads', 'gyro_pitch_rads', 'gyro_nz', 'overhang_mm', ...
    'span_prop_mm', 'span_stage_mm', 'face_width_ratio', 'planet_rim_m', 'ring_rim_m', 'web_ratio', 'mat_gear', 'mat_ring', 'mat_pin', 'mat_shaft', 'mat_carrier', ...
    'mat_housing', 'mat_race', 'mat_flown'};
[S, src] = deal(struct());
for d = defs(~strcmp({defs.kind}, 'derived') & ~ismember({defs.id}, new))
    [S.(d.id), src.(d.id)] = deal(reg.value(d.id), reg.source(d.id));
    if isequaln(S.(d.id), NaN)                      % as the file gives it back
        S.(d.id) = [];
    end
end
start = struct('K_transient', 1.375, 'thrust_N', 20000, 'L10_req_h', 12000);
for f = fieldnames(start)'
    if ~strcmp(id, 'study_t700')
        [S.(f{1}), src.(f{1})] = deal(start.(f{1}), 'varsayılan');
    end
end
tc.assertFalse(isfield(S, 'mission_mode'));
end

function S = held(values, sources)
% The same with the face width ratio of the earlier version.
S = entered(values, sources);
S.face_width_ratio = 0.8;
end

function S = entered(values, sources)
% The values of a registry with the inputs values and their sources.
reg = gbd.params.Registry();
for f = reshape(fieldnames(values), 1, [])
    if ~reg.isDerived(f{1})
        source = 'betik';
        if isfield(sources, f{1})
            source = sources.(f{1});
        end
        reg.set(f{1}, values.(f{1}), source);
    end
end
S = reg.toStruct();
end
