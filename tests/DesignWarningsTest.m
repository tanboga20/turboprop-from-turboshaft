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
            % by its label with the required ratings the Bearing tool takes for it (C0_req
            % on its ISO 76 basis, 0.58 times the design's) and the nearest catalogue row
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
            % the Bearing tool on the same bearing: the same requirements, and no fit
            [Creq, C0req, out] = toolRequirements(res, 'prop_QJ');
            tc.verifyEqual(Creq, b.ref.C_req, 'RelTol', 1e-12);
            tc.verifyEqual(C0req, 0.58 * b.ref.C0_req, 'RelTol', 1e-12);
            tc.verifyNotEqual(out.headline.state, 'pass');
            % the nearest catalogue row is one row: its designation, C and C0 together
            C = gbd.calc.bearing.catalog();
            rows = C(C.type == "four_point" & C.d == 75, :);
            near = rows(arrayfun(@(d) contains(w.msg_en, [char(d) ':']), rows.designation), :);
            tc.assertEqual(height(near), 1);
            tc.verifyFalse(near.C >= Creq && near.C0 >= C0req);
            f = @(x, l) gbd.ui.fmt(x, l, 'Significant', 6);
            up = @(x, l) gbd.ui.fmt(x, l, 'Significant', 6, 'Round', 'up');
            for l = {'tr', 'en'}
                tc.verifySubstring(w.(['msg_' l{1}]), up(Creq, l{1}));
                tc.verifySubstring(w.(['msg_' l{1}]), up(C0req, l{1}));
                tc.verifySubstring(w.(['msg_' l{1}]), sprintf('%s: C = %s N, C_0 = %s N', ...
                    char(near.designation), f(near.C, l{1}), f(near.C0, l{1})));
                % the direction and the allowed value, never below the required one
                tc.verifySubstring(w.(['action_' l{1}]), up(Creq, l{1}));
                tc.verifySubstring(w.(['action_' l{1}]), up(C0req, l{1}));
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
                [Creq, C0req] = toolRequirements(res, b.key);
                tc.verifySubstring(w.action_tr, up(Creq, 'tr'));
                tc.verifySubstring(w.action_en, up(C0req, 'en'));
                tc.verifySubstring(w.action_en, '110 mm');
            end
            % a bore off the catalogue has no capacity or speed verdict of its own
            msg = [{W(strcmp({W.code}, 'bearing_capacity')).msg_tr}, ...
                {W(strcmp({W.code}, 'bearing_speed')).msg_tr}];
            tc.verifyFalse(any(contains(msg, 'Pervane mili')));
        end

        function testPropellerMomentAboveItsLimit(tc)
            % the 60 kW engine, M1 forced (the review's automatic run selects M1): the
            % propeller's own moment at the outer bearing with the study's fixed 1P moment
            % (2,000 N·m) is 2,020 N·m in fatigue against its own limit moment of 416 N·m;
            % one warning names both and the fixed moment, and gives the largest 1P moment
            % of a consistent load set. On this carrier-driven shaft the propeller's moments
            % are the shaft's
            S = smallPropeller(60, 40000, 2600);
            S.architecture = 'M1';
            res = gbd.run(S);
            tc.assertTrue(res.ok);
            P = gbd.arch.parts(res);
            s = P.shafts(strcmp({P.shafts.key}, 'prop'));
            [Malt, Mlim] = gbd.arch.layout.propMoments(s.in);
            tc.verifyEqual([Malt, Mlim], [s.M_alt, s.M_lim]);
            tc.verifyEqual(Malt, 2020, 'AbsTol', 1);
            tc.verifyEqual(Mlim, 416, 'AbsTol', 1);
            W = gbd.report.designWarnings(res);
            verifyPropMoment(tc, W, s.in, 'Pervane mili', 'Propeller shaft');
        end

        function testPropellerMomentOnAGearCarryingShaft(tc)
            % M0 forced at 1,500 kW, 8,000 -> 2,000 rpm with the same small propeller: the
            % propeller shaft also carries the output gear, whose moment makes the shaft's
            % M_lim (about 4,560 N·m) larger than its M_alt; the propeller's own moments
            % still contradict each other (2,020 N·m against 331 N·m), so it warns with the
            % propeller's own values, not the shaft's
            S = smallPropeller(1500, 8000, 2000);
            S.architecture = 'M0';
            S.m_max_kg = 2000;
            res = gbd.run(S);
            tc.assertTrue(res.ok);
            P = gbd.arch.parts(res);
            s = P.shafts(strcmp({P.shafts.key}, 'prop'));
            tc.assertGreaterThan(s.M_lim, s.M_alt);
            [Malt, Mlim] = gbd.arch.layout.propMoments(s.in);
            tc.verifyEqual(Malt, 2020, 'AbsTol', 1);
            tc.verifyEqual(Mlim, 331, 'AbsTol', 1);
            W = gbd.report.designWarnings(res);
            w = verifyPropMoment(tc, W, s.in, 'Pervane mili', 'Propeller shaft');
            down = @(x, l) gbd.ui.fmt(x, l, 'Significant', 6, 'Round', 'down');
            tc.verifyFalse(contains(w.msg_en, down(s.M_lim, 'en')), 'not the shaft''s M_lim');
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

% ---------------------------------------------------------------- helpers

function S = smallPropeller(P_kW, n_out, n_prop)
% The study with a custom engine of P_kW [kW] at n_out -> n_prop [rpm] and a small
% propeller (8 kg, 0.5 kg·m², 1.5 m, three blades, 1,000 N thrust), cruising at 300 km/h
% and 3,000 m: the review's small engine.
S = gbd.lib.studyCase();
S.engine_id = 'custom';
S.m_max_kg = 1000;
S.P_TO_kW = P_kW;
S.P_MC_kW = P_kW;
S.n_out_rpm = n_out;
S.n_prop_rpm = n_prop;
S.D_prop_m = 1.5;
S.prop_mass_kg = 8;
S.prop_Ip_kgm2 = 0.5;
S.prop_blades = 3;
S.thrust_N = 1000;
S.V_cruise_kmh = 300;
S.h_cruise_m = 3000;
S.prop_config = 'tractor';
end

function w = verifyPropMoment(tc, W, in, tr, en)
% The one prop_moment warning of W: the propeller's own moments of the inputs in with the
% fixed 1P moment, by the shaft's label (tr, en), and the largest consistent 1P moment,
% M_lim less the weight's share of M_alt, rounded down, as the allowed value.
k = find(strcmp({W.code}, 'prop_moment'));
tc.assertNumElements(k, 1);
w = W(k);
tc.verifyEqual({w.severity, w.field}, {'warning', ''});
[Malt, Mlim] = gbd.arch.layout.propMoments(in);
M1P = Mlim - (Malt - in.M_1P);
tc.verifyEqual(in.M_1P, 2000);
f = @(x, l) gbd.ui.fmt(x, l, 'Significant', 6);
down = @(x, l) gbd.ui.fmt(x, l, 'Significant', 6, 'Round', 'down');
for l = {'tr', 'en'}
    m = w.(['msg_' l{1}]);
    tc.verifySubstring(m, f(Malt, l{1}));
    tc.verifySubstring(m, down(Mlim, l{1}));
    tc.verifySubstring(m, f(2000, l{1}));
    tc.verifySubstring(w.(['action_' l{1}]), down(M1P, l{1}));
end
tc.verifyTrue(startsWith(w.msg_tr, tr));
tc.verifyTrue(startsWith(w.msg_en, en));
tc.verifySubstring(w.action_tr, 'en çok');
tc.verifySubstring(w.action_en, 'at most');
end

function [Creq, C0req, out] = toolRequirements(res, key)
% The required ratings C_req and C0_req [N] the Bearing tool gives for the bearing key of
% the design of res, from its input set over the tool's defaults, and the tool's output.
P = gbd.arch.parts(res);
sets = gbd.calc.bearing.designSets(res);
in = gbd.calc.defaults(gbd.calc.bearing.spec());
v = sets(strcmp({P.bearings.key}, key)).values;
for id = reshape(fieldnames(v), 1, [])
    in.(id{1}) = v.(id{1});
end
out = gbd.calc.bearing.compute(in);
Creq = rowValue(out, 'C_req');
C0req = rowValue(out, 'C0_req');
end
