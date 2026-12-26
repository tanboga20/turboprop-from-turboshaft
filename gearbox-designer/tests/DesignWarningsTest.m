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
            new = {'bearing_capacity', 'bearing_life', 'bearing_bore', 'prop_moment', 'shaft_deflection'};
            tc.verifyFalse(any(ismember({W.code}, new)));
        end

        function testNoArrangementStopsUnderALoadNoBearingCarries(tc)
            % the largest thrust an input takes, in every step of the mission too: each arrangement
            % gives a design whose warnings name the bearing, or one sentence that says why there is
            % none. A search for a goal does the same. No calculation stops with an error.
            for code = {'M0', 'M1', 'M2', 'M3', 'M4'}
                S = designCase(code{1}).params;
                S.mission_F_N = 200000 / S.thrust_N * S.mission_F_N;
                S.thrust_N = 200000;
                S.K_transient = 2;
                res = gbd.run(S);
                tc.log(1, sprintf('%s: %d %s', code{1}, res.ok, res.message_en));
                if ~res.ok
                    for text = {res.message, res.message_en}
                        tc.verifyNotEmpty(text{1}, code{1});
                        tc.verifyEmpty(regexp(text{1}, ['tamamlanamad|hatayla|hata:|not be completed|error|' ...
                            'Array ind|Index '], 'once'), [code{1} ': ' text{1}]);
                    end
                    continue
                end
                W = gbd.report.designWarnings(res);
                tc.verifyTrue(any(ismember({W.code}, {'bearing_capacity', 'bearing_life', 'bearing_bore'})), code{1});
                F = gbd.goal.search(res, gbd.goal.spec(res.params, 'goal', 'overhaul'), struct('budget', 5));
                if isempty(F.designs)
                    [tr, en] = gbd.goal.noDesign(F);
                    tc.verifyNotEmpty(tr, code{1});
                    tc.verifyNotEmpty(en, code{1});
                else
                    tc.verifyTrue(isfinite(F.designs(1).value), code{1});
                end
            end
        end

        function testBearingCapacityAtTheThrustMaximum(tc)
            % the study with thrust_N 200,000 N (the range maximum), K_transient 2 and two
            % blades: the teeth of the study, with a heavier propeller shaft, housing and
            % fasteners, as these carry the thrust; the propeller QJ needs
            % C_req and C0_req that no four-point bearing of its bore has, so it is warned
            % by its label with the required ratings the Bearing tool takes for it (C0_req
            % on its ISO 76 basis, 0.58 times the design's) and the nearest catalogue row
            S = gbd.lib.studyCase();
            S.thrust_N = 200000;
            S.mission_F_N = 10 * S.mission_F_N;     % as much more in each step of the mission
            S.K_transient = 2;
            S.prop_blades = 2;
            res = gbd.run(S);
            tc.assertTrue(res.ok);
            [m, study] = deal(res.R.best.mass, tc.Study.R.best.mass);
            for part = {'pinion', 'gear2', 'sun', 'planets', 'ring'}
                tc.verifyEqual(m.(part{1}), study.(part{1}), 'RelTol', 1e-9, part{1});
            end
            for part = {'prop_shaft', 'housing', 'fasteners', 'total'}
                tc.verifyGreaterThan(m.(part{1}), study.(part{1}), part{1});
            end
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
            near = rows(arrayfun(@(d) contains(w.msg_en, [char(d) ' (C']), rows.designation), :);
            tc.assertEqual(height(near), 1);
            tc.verifyFalse(near.C >= Creq && near.C0 >= C0req);
            f = @(x, l) gbd.ui.fmt(x, l, 'Significant', 6);
            up = @(x, l) gbd.ui.fmt(x, l, 'Significant', 6, 'Round', 'up');
            for l = {'tr', 'en'}
                tc.verifySubstring(w.(['msg_' l{1}]), up(Creq, l{1}));
                tc.verifySubstring(w.(['msg_' l{1}]), up(C0req, l{1}));
                tc.verifySubstring(w.(['msg_' l{1}]), sprintf('%s (C = %s N, C_0 = %s N)', ...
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

        function testPlainBearingBeyondItsLimits(tc)
            % a plain design with an allowable pressure above the general limit, and one
            % whose bearing is below the diameters of the film table: warned, with the field;
            % at the defaults neither
            codes = @(res) {gbd.report.designWarnings(res).code};
            new = {'plain_pressure', 'plain_temperature', 'plain_film'};
            tc.verifyFalse(any(ismember(new, codes(plainCase('M4')))));
            tc.verifyFalse(any(ismember(new, codes(tc.Study))));
            res = gbd.run(archCase('M4', 9000, 1500, 'planet_bearing', 'plain', 'p_plain_MPa', 9));
            tc.assertTrue(res.ok);
            W = gbd.report.designWarnings(res);
            w = W(strcmp({W.code}, 'plain_pressure'));
            tc.assertNumElements(w, 1);
            tc.verifyEqual({w.severity, w.field}, {'warning', 'p_plain_MPa'});
            tc.verifySubstring(w.msg_en, 'entered as 9 MPa');
            tc.verifySubstring(w.action_en, 'at most 7 MPa');
            hot = plainCase('M4');                      % its oil leaves above 100 °C
            hot.R.in.T_oil_out_C = 120;
            k = strcmp(hot.R.best.s.brg.plain.checks(:, 1), 'T_ex');
            hot.R.best.s.brg.plain.checks(k, [2 4]) = {107.5, 120};
            W = gbd.report.designWarnings(hot);
            w = W(strcmp({W.code}, 'plain_temperature'));
            tc.assertNumElements(w, 1);
            tc.verifyEqual({w.severity, w.field}, {'warning', 'T_oil_out_C'});
            tc.verifySubstring(w.msg_en, 'up to 107.5 °C');
            tc.verifySubstring(w.msg_en, 'the limit of 120 °C');
            tc.verifySubstring(w.msg_tr, '107,5 °C');
            tc.verifySubstring(w.action_en, 'to 100 °C');
            small = plainCase('M4');
            small.R.best.s.brg.plain.D = 22;
            W = gbd.report.designWarnings(small);
            w = W(strcmp({W.code}, 'plain_film'));
            tc.assertNumElements(w, 1);
            tc.verifyEqual({w.severity, w.field}, {'warning', 'planet_bearing'});
            verifySays(tc, {w.msg_tr, w.msg_en}, {'22 mm', 'ISO 7902-3:2026', 'µm'});
        end

        function testBoreOutsideTheCatalogue(tc)
            % M0 forced at 7,000 kW, 5,600 -> 1,600 rpm, its shafts as thin as their strength
            % allows (OwnSizes false): the propeller bearings (bore 155 mm, with a 1P moment
            % of 16.6 kN·m) are not in the catalogue, which has 150 and 160 mm; each is warned
            % as not in the catalogue and not verified, never as passed, with the required
            % ratings to choose by and the bores its own kind covers. The app itself then makes
            % the shaft thicker, until the catalogue has bearings for it
            S = gbd.lib.studyCase();
            S.engine_id = 'custom';
            S.architecture = 'M0';
            S.P_TO_kW = 7000;
            S.P_MC_kW = 7000;
            S.n_out_rpm = 5600;
            S.n_prop_rpm = 1600;
            S.D_prop_m = 2.67;
            S.M_1P_Nm = 2000 * (7000 / 1600) / (895 / 1700);
            sized = gbd.run(S);
            tc.assertTrue(sized.ok);
            tc.verifyFalse(any(strcmp({gbd.report.designWarnings(sized).code}, 'bearing_bore')));
            res = gbd.run(S, 'OwnSizes', false);
            tc.assertTrue(res.ok);
            W = gbd.report.designWarnings(res);
            P = gbd.arch.parts(res);
            prop = P.bearings(startsWith({P.bearings.key}, 'prop_'));
            tc.assertEqual(unique([prop.d]), 155);
            k = find(strcmp({W.code}, 'bearing_bore'));
            tc.verifyNumElements(k, numel(prop));
            up = @(x, l) gbd.ui.fmt(x, l, 'Significant', 6, 'Round', 'up');
            C = gbd.calc.bearing.catalog();
            types = struct('roller', 'cyl_roller', 'QJ', 'four_point');
            for j = 1:numel(prop)
                w = W(k(j));
                b = prop(j);
                kind = C.d(C.type == string(types.(b.type)));
                tc.assertEmpty(find(kind == b.d, 1), b.key);
                span = sprintf('%d–%d mm', min(kind), max(kind));
                tc.verifyEqual({w.severity, w.field}, {'warning', ''});
                tc.verifyTrue(startsWith(w.msg_tr, [b.label_tr ':']), b.key);
                tc.verifySubstring(w.msg_tr, 'katalogla kontrol edilemedi');
                verifySays(tc, w.msg_en, {'catalogue', 'not', min(kind), max(kind)});
                tc.verifySubstring(w.msg_tr, span);
                [Creq, C0req] = toolRequirements(res, b.key);
                tc.verifySubstring(w.action_tr, up(Creq, 'tr'));
                tc.verifySubstring(w.action_en, up(C0req, 'en'));
                tc.verifySubstring(w.action_en, '155 mm');
            end
            % a bore off the catalogue has no capacity or speed verdict of its own
            msg = [{W(strcmp({W.code}, 'bearing_capacity')).msg_tr}, ...
                {W(strcmp({W.code}, 'bearing_speed')).msg_tr}];
            tc.verifyFalse(any(contains(msg, 'Pervane mili')));
        end

        function testBearingThatTheOilMakesTooShortLived(tc)
            % the propeller QJ of the coaxial design in its thin oil film (kappa 0.33): between
            % its life with the oil and its basic life lies a requirement that the ratings
            % meet, as the design sizes them, but no bearing: the Bearing tool finds none, and
            % the card says why
            res = designCase('M2');
            at = strcmp({gbd.arch.parts(res).bearings.key}, 'prop_QJ');
            sets = gbd.calc.bearing.designSets(res);
            [~, cands] = gbd.calc.bearing.choose(sets(at).values);
            [life, k] = max([cands.life]);
            basic = max([cands.L10h]);
            tc.assertLessThan(1.1 * life, basic);
            tc.verifyFalse(any(strcmp({gbd.report.designWarnings(res).code}, 'bearing_life')));
            res.R.in.L10_req = sqrt(life * basic);
            sets = gbd.calc.bearing.designSets(res);
            tc.verifyEqual(gbd.calc.bearing.choose(sets(at).values).result, 'none');
            W = gbd.report.designWarnings(res);
            W = W(strcmp({W.code}, 'bearing_life'));
            W = W(startsWith({W.msg_en}, sets(at).label_en));
            tc.assertNumElements(W, 1);
            tc.verifyEqual({W.severity, W.field}, {'warning', ''});
            verifySays(tc, {W.msg_tr, W.msg_en}, {cands(k).designation, life, res.R.in.L10_req});
        end

        function testOnePMomentIsTheEnginesOwn(tc)
            % the 1P bending moment of the study is its own 2,000 N·m, bit for bit, at any
            % propeller torque; another engine takes its published moment (the T56 family,
            % 5,875 N·m), an estimate (the PT6A) or, left out by choice, none, never the
            % study's, scaled or not
            base = exampleInputs();
            reg = studyRegistry();
            tc.verifyEqual(gbd.arch.baseInputs(reg.toStruct()).M_1P, base.M_1P);
            reg.set('n_prop_rpm', 1500);
            tc.verifyEqual(gbd.arch.baseInputs(reg.toStruct()).M_1P, base.M_1P);
            for id = {'t56_a1', 'pt6a_1971', 'ct7_9'}
                reg = gbd.params.Registry();
                gbd.lib.applyExample(reg, id{1});
                S = reg.toStruct();
                in = gbd.arch.baseInputs(S);
                want = 5875;
                if ~strcmp(id{1}, 't56_a1')
                    want = gbd.arch.onePOf(S);
                end
                tc.verifyEqual(in.M_1P, want, id{1});
                tc.verifyGreaterThan(in.M_1P, 0, id{1});
                tc.verifyNotEqual(in.M_1P, base.M_1P * in.T_prop / base.T_prop, id{1});
                reg.set('onep_mode', 'left_out');
                tc.verifyEqual(gbd.arch.baseInputs(reg.toStruct()).M_1P, 0, id{1});
            end
        end

        function testSmallPropellerKeepsAConsistentLoadSet(tc)
            % the 60 kW engine, M1 forced (an automatic run selects M1 too): with a
            % 1P moment of its own size (87.7 N·m) the propeller's own moment at the outer
            % bearing is about 107 N·m in fatigue, below its own limit moment of 416 N·m, so
            % no prop_moment warning (2,000 N·m gave 2,020 N·m and the warning). On this
            % carrier-driven shaft the propeller's moments are the shaft's
            S = smallPropeller(60, 40000, 2600);
            S.architecture = 'M1';
            res = gbd.run(S);
            tc.assertTrue(res.ok);
            P = gbd.arch.parts(res);
            s = P.shafts(strcmp({P.shafts.key}, 'prop'));
            [Malt, Mlim] = gbd.arch.layout.propMoments(s.in);
            tc.verifyEqual([Malt, Mlim], [s.M_alt, s.M_lim]);
            tc.verifyEqual(s.in.M_1P, S.M_1P_Nm);
            tc.verifyEqual(Malt, 107.3, 'AbsTol', 0.5);
            tc.verifyEqual(Mlim, 416, 'AbsTol', 1);
            W = gbd.report.designWarnings(res);
            tc.verifyFalse(any(strcmp({W.code}, 'prop_moment')));
        end

        function testPropellerMomentOnAGearCarryingShaft(tc)
            % M0 forced at 1,500 kW, 8,000 -> 2,000 rpm with the same small propeller: the
            % propeller shaft also carries the output gear, whose moment enters the shaft's
            % M_alt and M_lim; the propeller's own moments contradict each other (a 1P
            % moment of 2,849 N·m gives 2,869 N·m against 331 N·m), so it warns with the
            % propeller's own values, not the shaft's
            S = smallPropeller(1500, 8000, 2000);
            S.architecture = 'M0';
            res = gbd.run(S);
            tc.assertTrue(res.ok);
            P = gbd.arch.parts(res);
            s = P.shafts(strcmp({P.shafts.key}, 'prop'));
            [Malt, Mlim] = gbd.arch.layout.propMoments(s.in);
            tc.assertNotEqual([Malt, Mlim], [s.M_alt, s.M_lim]);          % the gear's share counts
            tc.verifyEqual(Malt, 2869, 'AbsTol', 1);
            tc.verifyEqual(Mlim, 331 - s.in.M_gyro + s.in.M_1P, 'AbsTol', 1);   % the design's limit load
            W = gbd.report.designWarnings(res);
            w = verifyPropMoment(tc, W, s.in, 'Pervane mili', 'Propeller shaft');
            down = @(x, l) gbd.ui.fmt(x, l, 'Significant', 6, 'Round', 'down');
            tc.verifyFalse(contains(w.msg_en, down(s.M_lim, 'en')), 'not the shaft''s M_lim');
        end

        function testShaftDeflectionOfTheT56Example(tc)
            % the T56-A-1 example with heavier loads and 200 mm between the bearings of a stage:
            % as thin as its strength allows (OwnSizes false) its input shaft deflects
            % 0.0803 mm in the Shaft tool against the tool's limit of 0.0254 mm; the result
            % card says so with the tool's limit, its source and the tool's own action. The app
            % itself then makes the shaft thicker, and no shaft bends too much
            reg = gbd.params.Registry();
            gbd.lib.applyExample(reg, 't56_a1');
            C = gbd.lib.studyCase();
            for id = {'K_transient', 'n_over_pct', 'n_cont_pct', 'mission_t', 'mission_T', 'L10_req_h', ...
                    'overhang_mm', 'span_prop_mm', 'span_stage_mm'}
                reg.set(id{1}, C.(id{1}));
            end
            reg.set('span_stage_mm', 200);
            reg.set('thrust_N', 38477);
            reg.set('mission_F_N', [0.9 0.15 0.1] * 38477);
            reg.set('M_1P_Nm', 2000 * 2322 * 12.5 / exampleInputs().T_prop);
            reg.set('face_width_ratio', 0.8);       % the numbers below belong to this design
            sized = gbd.run(reg);
            tc.assertTrue(sized.ok);
            tc.verifyFalse(any(strcmp({gbd.report.designWarnings(sized).code}, 'shaft_deflection')));
            res = gbd.run(reg, 'OwnSizes', false);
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
            % the tool writes the deflection with three digits
            tc.verifySubstring(w.msg_tr, '0,0803 mm');
            tc.verifySubstring(w.msg_en, '0.0803 mm');
            tc.verifySubstring(w.action_tr, '“Dış çap” değerini artır');
            tc.verifySubstring(w.action_en, 'Raise “Outer diameter”');
            tc.verifySubstring(w.action_en, '98 mm');
            % the T56's own manoeuvre is not that of CS 23. With the numbers of CS 23 entered
            % the information reaches the user once, without asking to lower MTOW
            tc.verifyFalse(any(strcmp({W.code}, 'cs23_mtow')));
            [res.params.gyro_yaw_rads, res.params.gyro_pitch_rads, res.params.gyro_nz] = deal(2.5, 1, 2.5);
            W = gbd.report.designWarnings(res);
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
% and 3,000 m.
S = gbd.lib.studyCase();
S.engine_id = 'custom';
S.P_TO_kW = P_kW;
S.P_MC_kW = P_kW;
S.n_out_rpm = n_out;
S.n_prop_rpm = n_prop;
S.D_prop_m = 1.5;
S.prop_mass_kg = 8;
S.prop_Ip_kgm2 = 0.5;
S.prop_blades = 3;
S.thrust_N = 1000;
S.mission_F_N = [900 150 100];
S.M_1P_Nm = 2000 * (P_kW / n_prop) / (895 / 1700);     % of the size of its propeller torque
S.V_cruise_kmh = 300;
S.h_cruise_m = 3000;
S.prop_config = 'tractor';
end

function w = verifyPropMoment(tc, W, in, tr, en)
% The one prop_moment warning of W: the propeller's own moments of the inputs in with the
% 1P moment given, by the shaft's label (tr, en), and the largest
% consistent 1P moment, M_lim less the weight's share of M_alt, rounded down, as the
% allowed value.
k = find(strcmp({W.code}, 'prop_moment'));
tc.assertNumElements(k, 1);
w = W(k);
tc.verifyEqual({w.severity, w.field}, {'warning', ''});
Malt = gbd.arch.layout.propMoments(in);
Mlim = in.nz_gyro * in.m_prop * in.g * in.prop_overhang / 1e3 + in.M_gyro;
M1P = Mlim - (Malt - in.M_1P);
f = @(x, l) gbd.ui.fmt(x, l, 'Significant', 6);
down = @(x, l) gbd.ui.fmt(x, l, 'Significant', 6, 'Round', 'down');
for l = {'tr', 'en'}
    m = w.(['msg_' l{1}]);
    tc.verifySubstring(m, f(Malt, l{1}));
    tc.verifySubstring(m, down(Mlim, l{1}));
    tc.verifySubstring(m, f(in.M_1P, l{1}));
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
