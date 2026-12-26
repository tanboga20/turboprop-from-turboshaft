classdef AgbRunTest < matlab.unittest.TestCase
    %AGBRUNTEST The accessory gearbox of a finished reducer and its calculation steps
    %   (gbd.agb.run), on the T700 example and on one design of every arrangement (designCase).
    %   Independent checks: the speeds of the published list, power and mass added up here, the
    %   stud force by hand, the bearing loads of a shaft by statics.

    properties
        res                                 % the T700 example
        B                                   % its accessory gearbox
    end

    properties (Constant)
        SHORT = struct('quick', 12, 'careful', 3)       % enough for a train, not for the lightest
    end

    properties (TestParameter)
        turboprop = {'t56_a1', 'pt6a_1971'}
    end

    methods (TestClassSetup)
        function study(tc)
            tc.res = agbStudy();
            tc.B = gbd.agb.run(tc.res, listOf(tc.res), setfield(tc.SHORT, 'takeoff', 'mid')); %#ok<SFLD>
        end
    end

    methods (Test)

        function testStudyAccessoryGearbox(tc)
            % generator 12,023, overspeed governor 8,380, control unit 1,700 and oil pump 6,200
            % rpm within 1 %, driven from the intermediate shaft as the T700 example did
            b = tc.B;
            tc.verifyTrue(b.ok, b.msg_en);
            tc.verifyEmpty([b.msg_tr, b.msg_en]);
            tc.verifyEqual({b.duties.id}, {'generator', 'overspeed_governor', 'prop_control', 'oil_pump'});
            n = arrayfun(@(k) b.W.shafts(find([b.W.shafts.acc] == k, 1)).n, 1:4);
            tc.verifyEqual(n, [12023 8380 1700 6200], 'RelTol', 0.0101);
            tc.verifyEqual(b.takeoff.id, 'mid');
            tc.verifyFalse(any(strcmp({b.checks.state}, 'fail')));
            tc.verifyEqual(sum(strcmp({b.candidates.status}, 'chosen')), 1);
            for s = b.shafts([b.shafts.own])
                tc.verifyGreaterThanOrEqual(s.s.sh.n_f, 1.5);
                tc.verifyGreaterThanOrEqual(min([s.b.brg.life]), 12000);
            end
            for e = b.meshes
                tc.verifyGreaterThanOrEqual(min([e.s.r.S_H / 1.2, e.s.r.S_F1 / 1.5, e.s.r.S_F2 / 1.5, ...
                    e.s.rf.S_H, e.s.rf.S_F1, e.s.rf.S_F2, e.s.rs.S_H, e.s.rs.S_F1, e.s.rs.S_F2]), 1);
            end
        end

        function testTheAppChoosesTheShaft(tc)
            % left to itself it takes the lightest box, or a flatter one at most 5 % heavier
            b = gbd.agb.run(tc.res, listOf(tc.res), tc.SHORT);
            tc.verifyTrue(b.ok, b.msg_en);
            m = [b.candidates.mass_kg];
            tc.verifyLessThanOrEqual(b.mass.total, min(m) * 1.05);
            tc.verifyLessThanOrEqual(b.flat.light_kg, min(m) * 1.01);
            tc.verifyEqual(b.flat.dm_kg, b.mass.total - b.flat.light_kg, 'AbsTol', 1e-12);
            tc.verifyLessThanOrEqual(b.size.reach, b.flat.light_reach + 1e-9);
            % a box about the input shaft: the shaft grows by as much as the engine moves back, and
            % its mass counts
            if strcmp(b.takeoff.id, 'in')
                L = b.depth + 10 - b.takeoff.z;
                tc.verifyEqual(b.mass.longer, L, 'RelTol', 1e-12);
                own = b.shafts([b.shafts.own]);
                m_own = sum(arrayfun(@(s) 7.85e-6 * pi / 4 * (s.s.sh.d_o^2 - s.d_i^2) * b.depth, own));
                d = b.takeoff.d_o;
                tc.verifyEqual(b.mass.shafts, m_own + 7.85e-6 * pi / 4 * (d^2 - (0.6 * d)^2) * L, 'RelTol', 1e-9);
                tc.verifyTrue(any(strcmp({b.findings.code}, 'agb_longer')));
            else
                tc.verifyEqual(b.mass.longer, 0);
            end
        end

        function testTheNextPlansWhenTheLightestDoNotHold(tc)
            % the lightest plans are sized first. A plan that does not hold says why, and the box is
            % one of them, or one of the plans behind them where none of the lightest holds
            in = tc.res.R.in;
            in.brg = gbd.arch.brgRun(tc.res.params);
            opt = setfield(tc.SHORT, 'takeoff', 'mid'); %#ok<SFLD>
            Y = gbd.agb.site(tc.res, opt);
            A = gbd.agb.duties(listOf(tc.res), in);
            S = gbd.agb.search(Y, A, in, opt);
            is = @(T) any(arrayfun(@(q) isequaln(q.plan, tc.B.plan), T));
            holds = false(1, numel(S.trains));
            for k = 1:numel(S.trains)
                [X, why] = gbd.agb.sizeTrain(S.trains(k), Y, Y.takeoffs(S.trains(k).takeoff), A, in);
                holds(k) = ~isempty(X);
                if ~holds(k)
                    tc.verifyNotEmpty(why.code);
                end
            end
            tc.verifyTrue(is([S.trains, S.spares]));
            if ~any(holds)
                tc.verifyFalse(is(S.trains));
            end
            kg = @(T) arrayfun(@(q) q.W.mass_kg, T);
            tc.verifyTrue(all(kg(S.spares) >= min(kg(S.trains))));      % there may be none behind them
        end

        function testSizeOfTheBox(tc)
            % height, width and reach measured on points of the outline, 18 mm of joint flange round
            % it; the length with a wall of 5 mm at both ends
            b = tc.B;
            a = (0:0.25:359.75).' * pi / 180;
            C = b.housing.circles;
            xy = zeros(0, 2);
            for k = 1:size(C, 1)
                xy = [xy; C(k, 1:2) + (C(k, 3) / 2 + 18) * [cos(a), sin(a)]]; %#ok<AGROW>
            end
            e = b.size;
            tc.verifyEqual([e.width, e.height], max(xy) - min(xy), 'AbsTol', 0.01);
            tc.verifyEqual([e.above, e.below], [max(xy(:, 2)), min(xy(:, 2))], 'AbsTol', 0.01);
            tc.verifyEqual(e.length, b.depth + 10, 'AbsTol', 1e-12);
            S = b.W.shafts([b.W.shafts.acc] > 0);
            R = vecnorm(vertcat(S.xy), 2, 2) + [b.duties([S.acc]).D].' / 2;
            tc.verifyEqual(e.reach, max([vecnorm(xy, 2, 2); R]), 'AbsTol', 0.01);
            s = tc.res.R.best;
            half = gbd.cad.partPlan(tc.res).parts;          % the flange of the reducer follows its bolts
            half = half(strcmp({half.id}, 'housing_rear')).params;
            flange = half(strcmp({half.name}, 'flange_w')).value;
            tc.verifyEqual(e.free, s.s1.g.a + s.env.D_z / 2 + flange, 'AbsTol', 1e-9);
            tc.verifyEqual(e.beyond, max(e.reach - e.free, 0));
            % and the sentences about it, with the masses of the reducer, of the box and of both
            for lang = {'tr', 'en'}
                t = gbd.agb.facts(b, lang{1});
                tc.verifyFalse(any(contains(t, {'%s', '%d', 'NaN'})), lang{1});      % a percentage may stand there
                tc.verifySubstring(t{1}, gbd.ui.fmt(round(e.height), lang{1}));
                tc.verifySubstring(t{end}, gbd.ui.fmt(gbd.arch.massOf(s), lang{1}, 'Significant', 3));
                tc.verifySubstring(t{end}, gbd.ui.fmt(b.drawn.total, lang{1}, 'Significant', 3));
                tc.verifySubstring(t{end}, gbd.ui.fmt(b.drawn.both, lang{1}, 'Significant', 3));
            end
        end

        function testReducerResultIsUntouched(tc)
            r = designCase('M1');
            [R, trace] = deal(resultHash(r.R), resultHash(r.trace));
            mass = gbd.arch.massOf(r.R.best);
            r.agb = gbd.agb.run(r, listOf(r), tc.SHORT);
            tc.verifyEqual(resultHash(r.R), R);
            tc.verifyEqual(resultHash(r.trace), trace);
            tc.verifyEqual(gbd.arch.massOf(r.R.best), mass);
        end

        function testCombinedMassOfTheStudy(tc)
            % the mass of the reducer holds no accessory drives: the two masses add up
            m = tc.B.mass;
            tc.verifyEqual(m.reducer, gbd.arch.massOf(tc.res.R.best));      % the mass of the reducer the app shows
            tc.verifyEqual(m.both, m.reducer + m.total, 'AbsTol', 1e-6);
            tc.verifyEqual(m.total, m.gears + m.shafts + m.bearings + m.quills + m.housing + m.pads + m.misc, 'RelTol', 1e-12);
            tc.verifyEqual(m.accessories, 16 + 2.2, 'RelTol', 1e-12);
            tc.verifyEqual(m.n_unknown, 2);
            % the bearings are those of the catalogue, the housing encloses every gear
            T = gbd.calc.bearing.catalog();
            sum_ = 0;
            for s = tc.B.shafts([tc.B.shafts.own])
                for g = s.b.brg
                    sum_ = sum_ + T.mass(T.designation == g.designation);
                end
            end
            tc.verifyEqual(m.bearings, sum_, 'RelTol', 1e-12);
            tips = arrayfun(@(g) pi / 4 * ((g.z + 2) * g.mn)^2, tc.B.W.gears);
            tc.verifyGreaterThan(tc.B.housing.area, max(tips));
        end

        function testPowerBalance(tc)
            % the power taken from the reducer is that of the accessories and the losses; the
            % torque on the take-off is that of the accessories at their speeds
            b = tc.B;
            n = arrayfun(@(k) b.W.shafts(find([b.W.shafts.acc] == k, 1)).n, 1:4);
            P = sum([b.duties.T] .* n) * pi / 30;
            tc.verifyEqual([b.duties.T], [41.8 1.13 1.81 3.69], 'RelTol', 1e-12);
            tc.verifyEqual(b.losses.P_acc, P, 'RelTol', 1e-9);
            tc.verifyEqual(b.losses.P_takeoff, P + sum([b.losses.items.P]), 'RelTol', 1e-9);
            tc.verifyEqual(b.W.shafts(1).T * b.takeoff.n * pi / 30, P, 'RelTol', 1e-9);
            tc.verifyLessThan(b.losses.P, 0.05 * P);
            tc.verifyGreaterThan(min([b.losses.items.P]), 0);
        end

        function testLoadsOfAShaftBalance(tc)
            % the bearings of every shaft carry what its meshes push
            for j = find([tc.B.shafts.own])
                s = tc.B.shafts(j).s;
                push = [0 0];
                for e = tc.B.meshes
                    if any(e.shafts == j)
                        [a, c] = deal(tc.B.W.shafts(e.shafts(1)), tc.B.W.shafts(e.shafts(2)));
                        u = (c.xy - a.xy) / norm(c.xy - a.xy);
                        F = e.F * (a.rot * [-u(2), u(1)] + tand(20) * u);
                        push = push + F * (1 - 2 * (e.shafts(1) == j));
                    end
                end
                tc.verifyEqual(sum(s.lines.R, 1), push, 'AbsTol', 1e-6 * max(1, norm(push)), tc.B.W.shafts(j).name);
            end
        end

        function testVitalAccessoriesHaveNoNeckAboveThem(tc)
            tc.verifyEqual(tc.B.isolation, 'vital');
            w = tc.B.findings(strcmp({tc.B.findings.code}, 'agb_no_main_neck'));
            tc.verifySubstring(w.msg_en, 'Oil pump');
            tc.verifyFalse(contains(w.msg_en, 'Generator'));
            % a box in which nothing is vital may be cut off as a whole: here the governor's train
            % with that mark taken off (the generator alone has no train on this shaft)
            acc = listOf(tc.res);
            [acc([1, 3:end]).active] = deal(false);
            acc(2).vital = false;
            b = gbd.agb.run(tc.res, acc, setfield(tc.SHORT, 'takeoff', 'mid')); %#ok<SFLD>
            tc.verifyTrue(b.found);
            tc.verifyEqual(b.isolation, 'neck');
            tc.verifyFalse(any(strcmp({b.findings.code}, 'agb_no_main_neck')));
        end

        function testBoltsToTheReducerAreACondition(tc)
            % the bolts of the box hold like its gears; a box no bolts hold is no result
            M = tc.B.mount;
            tc.verifyEqual(M.state, 'ok');
            tc.verifyGreaterThanOrEqual([M.S, M.S_boss], [M.S_min, 1]);
            tc.verifyTrue(all(ismember({'mount', 'boss'}, {tc.B.checks.id})));
            % friction holds the box in its place, or two dowel pins do
            carry = strcmp(M.pins.state, 'carry');
            tc.verifyEqual(carry, M.slip.S < M.slip.S_min || M.slip.S_cut < M.slip.S_cut_min);
            tc.verifyEqual(all(ismember({'pins', 'pins_crash'}, {tc.B.checks.id})), carry);
            tc.verifyEqual(all(ismember({'slip', 'cut'}, {tc.B.checks.id})), ~carry);
            tc.verifyEqual(any(strcmp({tc.B.trace.id}, 'agb.pins')), carry);
            acc = listOf(tc.res);
            acc(1).m = 5000;
            b = gbd.agb.run(tc.res, acc, tc.SHORT);
            tc.verifyFalse(b.found);
            tc.verifySubstring(b.msg_en, 'No bolts were found that are strong enough');
            tc.verifySubstring(b.msg_tr, 'dayanıklı cıvata bulunamadı');
        end

        function testBothGovernorsOnOneGearIsSaid(tc)
            w = tc.B.findings(strcmp({tc.B.findings.code}, 'agb_governors'));
            tc.assertNumElements(w, 1);
            tc.verifyEqual(w.severity, 'info');
            tc.verifySubstring(w.msg_en, 'both stop together');
        end

        function testPadStudLoad(tc)
            % 45.194 N·m on six studs on a circle of 127 mm: 2 45194/(6 63.5) = 237.24 N at 1 g;
            % at 20 g 4,744.8 N in a 0.375-24 stud of 56.65 mm2 with 640 MPa: 7.64
            a = struct('pad', gbd.agb.pads('AND20002-XII-K'), 'n', 3690, 'M_over', 45.194, 'm', NaN);
            p = gbd.agb.padLoads(a, 35);
            tc.verifyEqual(p.F_1g, 237.24, 'AbsTol', 0.01);
            tc.verifyEqual(p.F, 20 * p.F_1g, 'RelTol', 1e-12);
            tc.verifyEqual(p.A, 0.0878 * 25.4^2, 'RelTol', 1e-3);
            tc.verifyEqual(p.S, 640 * p.A / p.F, 'RelTol', 1e-12);
            tc.verifyEqual(p.v_seal, pi * 0.035 * 3690 / 60, 'RelTol', 1e-12);
            tc.verifyEqual(p.ok, [true true]);
            % 30 kg pulled straight off at 20 g: 981 N a stud, less than the moment asks
            a.m = 30;
            tc.verifyEqual(gbd.agb.padLoads(a, 35).F, p.F, 'RelTol', 1e-12);
            % nothing known: nothing said to be sufficient
            a.M_over = NaN;
            p = gbd.agb.padLoads(a, 35);
            tc.verifyTrue(isnan(p.S) && ~p.ok(1));
        end

        function testStarterRunsTheTrainBackwards(tc)
            % the starter and the alternator of the T56: the starter is not in the continuous
            % load, its mesh is loaded only while the engine starts, and it bends the shaft that
            % carries the drive gear the other way
            c = agbCase('t56_a1');
            A = c.A(1:2);
            S = gbd.agb.search(c.Y, A, c.in, struct('quick', 8, 'careful', 2, 'takeoff', 'in'));
            tc.assertTrue(S.ok);
            X = gbd.agb.sizeTrain(S.trains(1), c.Y, c.Y.takeoffs(1), A, c.in);
            tc.assertNotEmpty(X);
            s = X.W.shafts;
            on = @(k) find([s.acc] == k, 1);
            e = X.meshes(arrayfun(@(m) m.shafts(2) == on(1), X.meshes));
            d = X.W.gears(e.gear).z * X.W.gears(e.gear).mn;
            passes = any([X.W.gears.parent] == e.gear) || any(X.W.host == on(1));
            if ~passes
                tc.verifyEqual(e.F, 2000 * 406.745 / d, 'RelTol', 1e-9);
            end
            tc.verifyEqual(X.push.T_start, 406.745 * A(1).n / c.t.n, 'RelTol', 1e-9);
            tc.verifyGreaterThan(X.push.M_start, 0);
            tc.verifyEqual(s(1).T, max(406.745 * s(on(1)).n, 169.477 * s(on(2)).n) / c.t.n, 'RelTol', 1e-9);
        end

        function testOneAccessoryWithoutData(tc)
            t = gbd.agb.defaults('study_t700');
            t.T(t.id == "overspeed_governor") = NaN;
            acc = gbd.agb.list(t, tc.res);
            b = gbd.agb.run(tc.res, acc);       % the search of the app, not the short one of the tests
            tc.verifyTrue(b.found, b.msg_en);
            tc.verifyEqual(numel(b.duties), 3);
            w = b.findings(strcmp({b.findings.code}, 'agb_left_out'));
            tc.verifySubstring(w.msg_tr, 'Aşırı devir regülatörü');
        end

        function testNothingToDesign(tc)
            % no reducer, no accessory, more power than the engine has: a reason and a next step
            b = gbd.agb.run([], listOf(tc.res));
            tc.verifyFalse(b.ok || b.found);
            tc.verifySubstring(b.msg_en, 'Calculate the reduction gearbox first.');
            acc = listOf(tc.res);
            [acc.active] = deal(false);
            b = gbd.agb.run(tc.res, acc);
            tc.verifyFalse(b.ok);
            tc.verifySubstring(b.msg_tr, 'Aksesuarlar sayfasında');
            acc = listOf(tc.res);
            acc(1).T = 1000;
            b = gbd.agb.run(tc.res, acc);
            tc.verifyFalse(b.ok);
            tc.verifySubstring(b.msg_en, 'The engine gives 895 kW');
            % no room: every shaft with its reason
            o = tc.SHORT;
            o.R_max_mm = 90;
            b = gbd.agb.run(tc.res, listOf(tc.res), o);
            tc.verifyFalse(b.found);
            tc.verifySubstring(b.msg_en, 'Intermediate shaft: The accessories do not fit inside the largest radius');
            tc.verifyEqual({b.candidates.status}, {'none', 'none'});
        end

        function testEveryEngineAndArchitecture(tc)
            % the four accessories of the example on one design of each other arrangement, and the
            % three of the PT6A on the two whose slow propeller shaft drives the box
            for arch = {'M0', 'M2', 'M3', 'M4', 'M2', 'M4'; ...
                    'study_t700', 'study_t700', 'study_t700', 'study_t700', 'pt6a_1971', 'pt6a_1971'}
                r = designCase(arch{1});
                before = resultHash(r.R);
                b = gbd.agb.run(r, gbd.agb.list(gbd.agb.defaults(arch{2}), r), struct('quick', 8, 'careful', 2));
                tc.verifyEqual(resultHash(r.R), before);
                tc.verifyTrue(b.found, [arch{1} ': ' b.msg_en]);
                tc.verifyTrue(b.ok || ~isempty(b.msg_en), arch{1});
                tc.verifyNumElements(b.candidates, numel(gbd.agb.site(r).takeoffs));
                if strcmp(b.takeoff.side, 'front')
                    % in front of the reducer: the flange moves and the shaft is checked with it
                    tc.verifyGreaterThan(b.coupling.flange_mm, 0);
                elseif any(strcmp(arch{1}, {'M2', 'M4'}))
                    % the slow propeller shaft does not reach the pump: the reason stands there
                    c = b.candidates(strcmp({b.candidates.id}, 'prop'));
                    tc.verifyEqual(c.status, 'none');
                    tc.verifyNotEmpty(c.reason_en);
                end
            end
        end

        function testTheSameInputGivesTheSameBox(tc, turboprop)
            % computers differ in the last digits of a number: inputs that differ by 1e-12 of
            % their value give the same box, and dowel pins hold it where friction does not. The
            % inputs go down, not up: 100 % of the speed and the smallest module of the standard
            % list are limits that an input may reach but not pass. The continuous speed limit
            % stays, as 100 % is the least that can be entered for it
            [a, b] = deal(boxOf(turboprop, 1), boxOf(turboprop, 1 - 1e-12));
            tc.assertTrue(a.found && b.found);
            tc.verifyEqual([b.W.gears.z], [a.W.gears.z]);
            tc.verifyEqual([b.W.shafts.xy], [a.W.shafts.xy], 'AbsTol', 1e-6);
            tc.verifyEqual({b.mount.thread, b.mount.class, b.mount.kind}, {a.mount.thread, a.mount.class, a.mount.kind});
            tc.verifyEqual(b.mount.bolts, a.mount.bolts, 'AbsTol', 1e-6);
            tc.verifyEqual([b.mount.pins.d, b.mount.pins.l], [a.mount.pins.d, a.mount.pins.l]);
            tc.verifyEqual(b.mount.pins.xy, a.mount.pins.xy, 'AbsTol', 1e-6);
            tc.verifyEqual(b.mass.total, a.mass.total, 'AbsTol', 1e-6);
            fails = {a.checks(strcmp({a.checks.state}, 'fail')).id};
            if strcmp(turboprop, 't56_a1')
                tc.verifyEqual(a.mount.pins.state, 'carry');
                tc.verifyEmpty(fails);
            else                                % only the propeller shaft may ask for more
                tc.verifyEmpty(setdiff(fails, {'reducer'}));
            end
        end

        function testTheShaftIsSizedForTheBox(tc)
            % a distance that came from a box brings the moment of the box with it: the propeller
            % shaft holds this moment beside its own loads, and a step says why
            push = [150 600];
            reg = gbd.accept.inputsOf('pt6a_1971');
            r = gbd.run(reg);
            mm = ceil(r.R.in.prop_overhang) + 10;
            a = runWith(reg, mm, gbd.agb.fromBox([0 0]));
            b = runWith(reg, mm, gbd.agb.fromBox(push));
            tc.assertTrue(a.ok && b.ok);
            tc.verifyGreaterThan(used(a, push), 1);         % sized for its own loads alone
            tc.verifyLessThanOrEqual(used(b, push), 1);
            tc.verifyGreaterThan(gbd.arch.massOf(b.R.best), gbd.arch.massOf(a.R.best));
            [tf, held] = gbd.agb.heldByBox(b);
            tc.verifyTrue(tf);
            tc.verifyEqual(held, push);
        end

        function testTheReducerMakesRoomForTheBox(tc)
            % the PT6A from its library inputs: its box stands on the propeller shaft, and that shaft
            % is just strong enough for its own loads. The message names the button. One press sizes
            % the reducer for the box, and then every check of both holds. The distance is the box's:
            % the propeller's own centre of gravity stays unknown and the results say so
            reg = gbd.accept.inputsOf('pt6a_1971');
            a = gbd.run(reg);
            tc.assertTrue(a.ok, a.message_en);
            box = @(res) gbd.agb.run(res, gbd.agb.list(gbd.agb.defaults('pt6a_1971'), res));
            A = box(a);
            tc.assertTrue(A.found, A.msg_en);
            if A.ok                             % the shaft has enough to spare: no button
                tc.verifyEmpty(A.coupling.next_why);
                return
            end
            tc.verifyEqual(A.coupling.next_why, 'overhang', A.msg_en);
            tc.verifySubstring(A.msg_en, sprintf('takes %g mm', A.coupling.overhang.ask));
            tc.verifySubstring(A.msg_en, gbd.ui.str('agbpage_again', 'en'));
            [res, B, W] = gbd.agb.again(a, A, @(mm, source) runWith(reg, mm, source), box);
            tc.verifyTrue(B.ok, B.msg_en);
            tc.verifyTrue(W.found && W.rounds <= 2);
            tc.verifyEqual(W.mm, [A.coupling.overhang.in, res.params.overhang_mm]);
            tc.verifyEqual(W.both(2), gbd.arch.massOf(res.R.best) + B.drawn.total, 'AbsTol', 0.01);
            tc.verifyEmpty({B.checks(strcmp({B.checks.state}, 'fail')).id});
            for e = [reshape(res.trace, 1, []), reshape(B.trace, 1, [])]
                tc.verifyTrue(all([e.checks.pass]), e.id);
            end
            codes = {B.findings.code};
            tc.verifyFalse(any(strcmp(codes, 'agb_flange_given')));
            tc.verifySubstring(strjoin(gbd.agb.facts(B, 'en')), 'calculated again for this box');
            O = gbd.lib.origins(res.params, res.sources);
            tc.verifyEqual({O(ismember({O.id}, {'prop_cg_mm', 'overhang_mm'})).origin}, {'none', 'agb'});
            tc.verifyEqual(res.R.in.origin.prop_cg, 'none');
            fprintf('@@ PT6A rounds %d, mm %g > %g, reducer %.3f > %.3f, box %.3f > %.3f, both %.3f > %.3f\n', ...
                W.rounds, W.mm, W.reducer, W.box, W.both);
        end

        function testGuideOfEveryEntry(tc)
            E = tc.B.trace;
            ids = strcat('agb.', {'accessories', 'takeoff', 'speeds', 'gears', 'necks', 'shafts', ...
                'pads', 'mass', 'mount', 'slip', 'pins', 'reducer', 'select'});
            if ~strcmp(tc.B.mount.pins.state, 'carry')
                ids(strcmp(ids, 'agb.pins')) = [];
            end
            tc.verifyEqual({E.id}, ids);
            verifyGuide(tc, E);
            tc.verifyTrue(all(arrayfun(@(e) all([e.checks.pass]), E)));
        end

        function testEntriesInBothLanguages(tc)
            E = reshape(tc.B.trace, 1, []);
            fig = figure('Visible', 'off');
            closer = onCleanup(@() close(fig));
            ax = axes(fig);
            for k = 1:numel(E)
                e = E(k);
                txt = textOf(gbd.report.entryHtml(e, k, 'en', [], 'lang', 'Steps', {E.id}));
                tc.verifyEmpty(regexp(txt, '[ığşçöüİĞŞÇÖÜ]', 'match', 'once'), e.id);
                for lang = {'tr', 'en'}
                    html = textOf(gbd.report.entryHtml(e, k, lang{1}, [], 'lang', 'Steps', {E.id}));
                    tc.verifyEmpty(notationLeaks(html), [e.id ' ' lang{1}]);
                    tc.verifyFalse(contains(html, {'%s', 'NaN'}), [e.id ' ' lang{1}]);
                end
                lastwarn('');
                h = text(ax, 0, 0.5, ['$' e.formula_tex '$'], 'Interpreter', 'latex');
                drawnow;
                tc.verifyEmpty(drawingWarning(), e.id);
                delete(h);
            end
        end

        function testTextsAreFilled(tc)
            b = tc.B;
            all_ = [{b.checks.text_tr}, {b.checks.text_en}, {b.checks.name_tr}, {b.checks.name_en}, ...
                {b.candidates.reason_tr}, {b.candidates.reason_en}, {b.findings.msg_tr}, {b.findings.msg_en}, ...
                {b.findings.action_tr}, {b.findings.action_en}];
            tc.verifyFalse(any(cellfun(@isempty, all_)));
            tc.verifyFalse(any(contains(all_, {'%s', 'NaN'})));
            for t = all_
                tc.verifyEmpty(notationLeaks(t{1}), t{1});
            end
            for name = {'agb', 'agbstep', 'srcnote_agb'}
                T = readtable(fullfile(fileparts(which('gbd_setup')), 'data', 'strings', [name{1} '.csv']), ...
                    'Delimiter', ';', 'TextType', 'char', 'Encoding', 'UTF-8');
                tc.verifyEqual(cellfun(@(s) count(s, '%s'), T.tr), cellfun(@(s) count(s, '%s'), T.en), name{1});
                tc.verifyTrue(all(startsWith(T.id, [name{1} '_'])));
            end
        end
    end
end

function B = boxOf(engine, k)
% The box of an engine of the library, every input that is no choice and no count times k.
reg = todayMaterials(gbd.accept.inputsOf(engine));
defs = gbd.params.definitions();
for id = setdiff({defs(~strcmp({defs.kind}, 'derived')).id}, {'n_cont_pct'}, 'stable')
    v = reg.value(id{1});
    if isnumeric(v) && isscalar(v) && isfinite(v) && (v ~= round(v) || abs(v) >= 100)
        reg.set(id{1}, v * k);
    end
end
res = gbd.run(reg);
acc = gbd.agb.list(gbd.agb.defaults(engine), res);
for f = {'n_lo', 'n_hi', 'T', 'T_over', 'T_static', 'P', 'M_over', 'D', 'L', 'm'}
    for i = 1:numel(acc)
        acc(i).(f{1}) = acc(i).(f{1}) * k;
    end
end
B = gbd.agb.run(res, acc);
end

function acc = listOf(res)
acc = gbd.agb.list(gbd.agb.defaults('study_t700'), res);
end

function res = runWith(reg, mm, source)
% The design of the inputs reg with the distance mm that the accessory gearbox asks for.
reg.set('overhang_mm', mm, source);
res = gbd.run(reg);
end

function u = used(res, push)
% The share of its strength that the propeller shaft of a design uses with the moment push on it.
P = gbd.arch.parts(res);
s = P.shafts(strcmp({P.shafts.key}, 'prop'));
in = res.R.in;
c = shaft_check(s.d_o, s.d_i, s.T, s.M_alt + push(1), s.F_a, s.T_lim, s.M_lim + push(2), s.F_a_lim, in);
u = 1 / min([c.n_f / in.nf_min, c.n_yield, c.n_ult]);
end
