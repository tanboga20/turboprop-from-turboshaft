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

    methods (TestClassSetup)
        function study(tc)
            tc.res = designCase('M1');
            tc.B = gbd.agb.run(tc.res, listOf(tc.res), setfield(tc.SHORT, 'takeoff', 'mid')); %#ok<SFLD>
        end
    end

    methods (Test)

        function testStudyAccessoryGearbox(tc)
            % generator 12,023, overspeed governor 8,380, control unit 1,700 and oil pump 6,200
            % rpm within 1 %, driven from the intermediate shaft as the earlier study did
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
                tc.verifyGreaterThanOrEqual(min([s.b.brg.L10h]), 12000);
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
            tc.verifyEqual(e.free, s.s1.g.a + s.env.D_z / 2 + 18, 'AbsTol', 1e-9);
            tc.verifyEqual(e.beyond, max(e.reach - e.free, 0));
            % and the sentences about it, with the old allowance of 6 kg and a tenth of it
            for lang = {'tr', 'en'}
                t = gbd.agb.facts(b, lang{1});
                tc.verifyFalse(any(contains(t, {'%', 'NaN'})), lang{1});
                tc.verifySubstring(t{1}, gbd.ui.fmt(round(e.height), lang{1}));
                tc.verifySubstring(t{end}, gbd.ui.fmt(6.6, lang{1}));
                tc.verifySubstring(t{end}, gbd.ui.fmt(b.mass.both, lang{1}, 'Significant', 3));
            end
        end

        function testReducerResultIsUntouched(tc)
            r = designCase('M1');
            [R, trace] = deal(resultHash(r.R), resultHash(r.trace));
            r.agb = gbd.agb.run(r, listOf(r), tc.SHORT);
            tc.verifyEqual(resultHash(r.R), R);
            tc.verifyEqual(resultHash(r.trace), trace);
            tc.verifyEqual(r.R.best.mass.total, 78.711783, 'AbsTol', 1e-6);
        end

        function testCombinedMassOfTheStudy(tc)
            % 78.711783 kg hold 6 kg for accessory drives and a tenth of it: 72.111783 kg without
            m = tc.B.mass;
            tc.verifyEqual(m.both, 72.111783 + m.total, 'AbsTol', 1e-6);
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
            % a generator alone may be cut off as a whole; beside the engine shaft only a few
            % drive gears reach its speed, so every number of teeth has to be tried
            acc = listOf(tc.res);
            [acc(2:end).active] = deal(false);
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
            b = gbd.agb.run(tc.res, acc, setfield(tc.SHORT, 'takeoff', 'mid')); %#ok<SFLD>
            tc.verifyTrue(b.found);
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
            % the list of the example on one design of each other arrangement: a train, or the
            % reason why not
            for arch = {'M0', 'M2', 'M3', 'M4'}
                r = designCase(arch{1});
                before = resultHash(r.R);
                b = gbd.agb.run(r, gbd.agb.list(gbd.agb.defaults('study_t700'), r), struct('quick', 8, 'careful', 2));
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

        function testGuideOfEveryEntry(tc)
            E = tc.B.trace;
            tc.verifyEqual({E.id}, strcat('agb.', {'accessories', 'takeoff', 'speeds', 'gears', 'necks', 'shafts', ...
                'pads', 'mass', 'mount', 'reducer', 'select'}));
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

function acc = listOf(res)
acc = gbd.agb.list(gbd.agb.defaults('study_t700'), res);
end
