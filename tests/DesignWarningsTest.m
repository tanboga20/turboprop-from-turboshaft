classdef DesignWarningsTest < matlab.unittest.TestCase
%DESIGNWARNINGSTEST The design warnings of a found design that the app's own tools find:
%   main bearings no catalogue bearing of their bore can supply, a bore the catalogue does
%   not hold, a 1P moment above the propeller's own limit moment and a shaft that fails
%   the Shaft tool's deflection limit (gbd.report.designWarnings). Each case is a run of
%   gbd.run inside the legal input ranges; the warnings leave the design found and its
%   numbers as they are. The study (designCase('M1')) raises none of them.

    properties
        Study       % the study's result
    end

    methods (TestClassSetup)
        function runTheStudy(tc)
            tc.Study = designCase('M1');
        end
    end

    methods (Test)
        function testStudyRaisesNone(tc)
            % the study's bearings, propeller moments and shafts pass: none of the new
            % warnings
            W = gbd.report.designWarnings(tc.Study);
            new = {'bearing_capacity', 'bearing_bore', 'prop_moment', 'shaft_deflection'};
            tc.verifyFalse(any(ismember({W.code}, new)));
        end

        function testBearingCapacityAtTheThrustMaximum(tc)
            % the study with thrust_N 200,000 N (the range maximum), K_transient 2 and two
            % blades: the same design, found, of the study's mass; the propeller QJ needs
            % C_req and C0_req that no four-point bearing of its bore has, so it is warned
            % by its label with the required ratings and the largest ones of the catalogue
            S = gbd.lib.studyCase();
            S.thrust_N = 200000;
            S.K_transient = 2;
            S.prop_blades = 2;
            S.m_max_kg = 1000;
            res = gbd.run(S);
            tc.assertTrue(res.ok);
            tc.verifyEqual(res.R.best.mass.total, tc.Study.R.best.mass.total);
            W = gbd.report.designWarnings(res);
            k = find(strcmp({W.code}, 'bearing_capacity'));
            tc.assertNotEmpty(k);
            P = gbd.arch.parts(res);
            b = P.bearings(strcmp({P.bearings.key}, 'prop_QJ'));
            msg = {W(k).msg_tr};
            tc.verifyTrue(any(startsWith(msg, b.label_tr)), 'the propeller QJ, by its label');
            j = k(startsWith(msg, b.label_tr));
            w = W(j);
            tc.verifyEqual({w.severity, w.field}, {'warning', ''});
            % the trace's numbers: C_req 691 kN and C0_req 400 kN at a 75 mm bore
            tc.verifyEqual(b.d, 75);
            tc.verifyEqual(b.ref.C_req, 691e3, 'RelTol', 2e-3);
            tc.verifyEqual(b.ref.C0_req, 400e3, 'RelTol', 2e-3);
            C = gbd.calc.bearing.catalog();
            rows = C(C.type == "four_point" & C.d == 75, :);
            f = @(x, l) gbd.ui.fmt(x, l, 'Significant', 6);
            up = @(x, l) gbd.ui.fmt(x, l, 'Significant', 6, 'Round', 'up');
            for l = {'tr', 'en'}
                tc.verifySubstring(w.(['msg_' l{1}]), up(b.ref.C_req, l{1}));
                tc.verifySubstring(w.(['msg_' l{1}]), up(b.ref.C0_req, l{1}));
                tc.verifySubstring(w.(['msg_' l{1}]), f(max(rows.C), l{1}));
                tc.verifySubstring(w.(['msg_' l{1}]), f(max(rows.C0), l{1}));
                % the direction and the allowed value, never below the required one
                tc.verifySubstring(w.(['action_' l{1}]), up(b.ref.C_req, l{1}));
                tc.verifySubstring(w.(['action_' l{1}]), up(b.ref.C0_req, l{1}));
                tc.verifySubstring(w.(['action_' l{1}]), gbd.ui.str('tool_calc_bearing_title', l{1}));
            end
            tc.verifySubstring(w.action_tr, 'en az');
            tc.verifySubstring(w.action_en, 'at least');
            tc.verifyEmpty(rawIds(w.msg_tr, 'tr'));
            tc.verifyEmpty(rawIds(w.msg_en, 'en'));
        end

        function testBoreOutsideTheCatalogue(tc)
            % M0 forced at 3,000 kW, 5,600 -> 1,600 rpm: a found design whose propeller
            % bearings (bore 110 mm) the catalogue (30-100 mm) does not hold; each is
            % warned as not in the catalogue and not verified, never as passed, with the
            % required ratings to choose by
            S = gbd.lib.studyCase();
            S.engine_id = 'custom';
            S.m_max_kg = 1000;
            S.architecture = 'M0';
            S.P_TO_kW = 3000;
            S.P_MC_kW = 3000;
            S.n_out_rpm = 5600;
            S.n_prop_rpm = 1600;
            S.D_prop_m = 2.67;
            res = gbd.run(S);
            tc.assertTrue(res.ok);
            W = gbd.report.designWarnings(res);
            P = gbd.arch.parts(res);
            prop = P.bearings(startsWith({P.bearings.key}, 'prop_'));
            tc.assertEqual(unique([prop.d]), 110);
            k = find(strcmp({W.code}, 'bearing_bore'));
            tc.verifyNumElements(k, numel(prop));
            up = @(x, l) gbd.ui.fmt(x, l, 'Significant', 6, 'Round', 'up');
            for j = 1:numel(prop)
                w = W(k(j));
                b = prop(j);
                tc.verifyEqual({w.severity, w.field}, {'warning', ''});
                tc.verifyTrue(startsWith(w.msg_tr, [b.label_tr ':']), b.key);
                tc.verifySubstring(w.msg_tr, 'katalogda yok, doğrulanmadı');
                tc.verifySubstring(w.msg_en, 'not in the catalogue, not verified');
                tc.verifySubstring(w.msg_tr, '30–100 mm');
                tc.verifySubstring(w.msg_en, '30–100 mm');
                tc.verifySubstring(w.action_tr, up(b.ref.C_req, 'tr'));
                tc.verifySubstring(w.action_en, up(b.ref.C0_req, 'en'));
                tc.verifySubstring(w.action_en, '110 mm');
            end
            % a bore off the catalogue has no capacity or speed verdict of its own
            msg = [{W(strcmp({W.code}, 'bearing_capacity')).msg_tr}, ...
                {W(strcmp({W.code}, 'bearing_speed')).msg_tr}];
            tc.verifyFalse(any(contains(msg, 'Pervane mili')));
        end

        function testPropellerMomentAboveItsLimit(tc)
            % the 60 kW engine: the propeller shaft's fatigue moment with the study's
            % fixed 1P moment (2,000 N·m) is 2,020 N·m against the propeller's own limit
            % moment of 416 N·m; one warning names both values and the fixed moment, and
            % says which way and how far
            % (the automatic run of the review selects M1; this run forces it)
            S = gbd.lib.studyCase();
            S.engine_id = 'custom';
            S.m_max_kg = 1000;
            S.P_TO_kW = 60;
            S.P_MC_kW = 60;
            S.n_out_rpm = 40000;
            S.n_prop_rpm = 2600;
            S.D_prop_m = 1.5;
            S.prop_mass_kg = 8;
            S.prop_Ip_kgm2 = 0.5;
            S.prop_blades = 3;
            S.thrust_N = 1000;
            S.V_cruise_kmh = 300;
            S.h_cruise_m = 3000;
            S.prop_config = 'tractor';
            res = gbd.run(S);
            tc.assertEqual(res.arch, 'M1');
            tc.assertTrue(res.ok);
            P = gbd.arch.parts(res);
            s = P.shafts(strcmp({P.shafts.key}, 'prop'));
            tc.verifyEqual(s.M_alt, 2020, 'AbsTol', 1);
            tc.verifyEqual(s.M_lim, 416, 'AbsTol', 1);
            W = gbd.report.designWarnings(res);
            k = find(strcmp({W.code}, 'prop_moment'));
            tc.assertNumElements(k, 1);
            w = W(k);
            tc.verifyEqual({w.severity, w.field}, {'warning', ''});
            f = @(x, l) gbd.ui.fmt(x, l, 'Significant', 6);
            down = @(x, l) gbd.ui.fmt(x, l, 'Significant', 6, 'Round', 'down');
            for l = {'tr', 'en'}
                m = w.(['msg_' l{1}]);
                tc.verifySubstring(m, f(s.M_alt, l{1}));
                tc.verifySubstring(m, down(s.M_lim, l{1}));
                tc.verifySubstring(m, f(2000, l{1}));
                % the allowed value is never above the limit moment
                tc.verifySubstring(w.(['action_' l{1}]), down(s.M_lim, l{1}));
            end
            tc.verifyTrue(startsWith(w.msg_tr, 'Pervane mili'));
            tc.verifyTrue(startsWith(w.msg_en, 'Propeller shaft'));
            tc.verifySubstring(w.action_tr, 'en çok');
            tc.verifySubstring(w.action_en, 'at most');
        end

        function testShaftDeflectionOfTheT56Example(tc)
            % the validated T56-A-1 example: its input shaft deflects 0.02558 mm in the
            % Shaft tool against the tool's limit of 0.0254 mm; the result card says so
            % with the tool's limit, its source and the tool's own action
            reg = gbd.params.Registry();
            gbd.lib.applyExample(reg, 't56_a1');
            res = gbd.run(reg);
            tc.assertTrue(res.ok);
            W = gbd.report.designWarnings(res);
            k = find(strcmp({W.code}, 'shaft_deflection'));
            tc.assertNotEmpty(k);
            sets = gbd.calc.shaft.designSets(res);
            w = W(k(1));
            tc.verifyTrue(startsWith(w.msg_tr, sets(1).label_tr), 'the input shaft by its label');
            tc.verifyEqual({w.severity, w.field}, {'warning', ''});
            ylim = gbd.calc.defaults(gbd.calc.shaft.spec()).ylim_mm;
            for l = {'tr', 'en'}
                m = w.(['msg_' l{1}]);
                tc.verifySubstring(m, gbd.ui.fmt(ylim, l{1}));
                tc.verifySubstring(m, gbd.ui.str('shaft_src_ylim_mm', l{1}));
                tc.verifySubstring(w.(['action_' l{1}]), gbd.ui.str('tool_calc_shaft_title', l{1}));
            end
            tc.verifySubstring(w.msg_tr, '0,02558');
            tc.verifySubstring(w.msg_en, '0.02558');
            tc.verifySubstring(w.action_tr, 'artırın');
            tc.verifySubstring(w.action_en, 'increase');
            % the propeller bearings of this example (bore 105 mm) are off the catalogue
            tc.verifyTrue(any(strcmp({W.code}, 'bearing_bore')));
            % the CS 23 information reaches the user once, without asking to lower MTOW
            c = find(strcmp({W.code}, 'cs23_mtow'));
            tc.assertNumElements(c, 1);
            tc.verifyFalse(contains(W(c).action_tr, 'indirin'));
            tc.verifyFalse(contains(W(c).action_en, 'Decrease'));
        end
    end
end
