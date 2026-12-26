classdef ThermalCalcTest < matlab.unittest.TestCase
    %THERMALCALCTEST The temperature and expansion page (gbd.calc.thermal): its defaults, bad
    %   inputs and languages; its network against that of the design at every operating point,
    %   for every arrangement; the bad corner behind every check; the cold start; what the
    %   advice of a warning does; and the functions it adds to the thermal package: clearance
    %   classes, limits of the oils, flash temperature.

    properties (TestParameter)
        arch = {'M0', 'M1', 'M2', 'M3', 'M4'}
    end

    methods (Test)

        function testTheRoomOfTheTeethAtALargerTorque(tc)
            % by hand: 1.4^0.95 = 1.376644, so the teeth take 1.4*10 + 1.376644*40 = 69.0658 K of the
            % 100 K to the mean scuffing temperature, and 1.4*30 + 55.0658 = 97.0658 K of those to
            % the temperature at which one gear in ten scuffs, 0.807767 of the mean
            S = gbd.therm.overtorque(1.4, 100, [10 30], 40, 200);
            tc.verifyEqual(S, [100 / 69.0658, (161.5534 - 100) / 97.0658], 'RelTol', 1e-5);
            % at the torque itself it is the verdict of gbd.therm.scuff: 1 exactly at the limit
            tc.verifyEqual(gbd.therm.overtorque(1, 100, 60, 40, 200), [1, 0.615534], 'RelTol', 1e-5);
        end

        function testBasics(tc)
            S = gbd.calc.thermal.spec();
            d = gbd.calc.defaults(S);
            [none, far, same, dry] = deal(d.nodes, d.links, d.oilways, d.bearings);
            none(strcmp(none.part, 'sump'), :) = [];
            far.j(4) = 500;
            same.to(2) = same.from(2);
            dry.boss_mm(1) = dry.D_mm(1);
            bad = struct('field', {'Tin_C', 'flow_pct', 'brg_class', 'nodes', 'links', 'oilways', 'bearings'}, ...
                'value', {[], 0, 'C9', none, far, same, dry});
            verifyCalcBasics(tc, S, @gbd.calc.thermal.compute, bad);
        end

        function testEveryArchitecture(tc, arch)
            % the tables of a design give the temperatures of its own network, every check is made
            res = designCase(arch);
            t = tic;
            [out, in, S] = pageOf(res);
            tc.log(matlab.unittest.Verbosity.Terse, sprintf('%s: %.1f s with the tables', arch, toc(t)));
            gbd.calc.validateOut(out, S);
            tc.verifyFalse(any(strcmp({out.checks.state}, 'not_evaluated')), arch);
            D = out.data();
            T = D(1).T;
            M = gbd.calc.thermal.readTables(in);
            tc.verifyTrue(M.ok && isempty(M.faults), arch);
            tc.verifyNumElements(unique(M.label(:, 1)), numel(M.N.id), arch);
            tc.verifyFalse(any(contains(M.label(:), '_')), arch);
            keep = ~strcmp(M.part, 'engine');
            for s = gbd.therm.states(res, struct('range', false, 'only', {{'takeoff', 'continuous', 'cruise', 'idle'}}))
                off = abs(T.([s.state '_mid'])(keep) - s.mid);
                tc.verifyLessThan(max(off), 0.5, [arch ' ' s.state]);
            end
        end

        function testPlainPlanetBearing(tc)
            % planets on plain bearings: the heat of the film, its clearance from the design, no
            % rollers and no clearance class
            [out, in, S] = pageOf(plainCase('M1'));
            gbd.calc.validateOut(out, S);
            tc.verifyGreaterThan(sum(in.nodes.Qfilm_W), 0);
            b = in.bearings(strcmp(in.bearings.type, 'film'), :);
            tc.assertEqual(height(b), 1);
            tc.verifyEqual(b.Slo_um, 1.5 * b.D_mm, 'RelTol', 1e-9);       % 1.5 thousandths of the diameter
            tc.verifyFalse(any(strcmp({out.checks.state}, 'not_evaluated')));
            tc.verifyTrue(any(contains({out.rows.label_en}, 'Plain bearing of the planet')));
        end

        function testHeatsOfTheTable(tc)
            % the five causes add up to the losses of the design, there and at another point
            res = designCase('M1');
            s = gbd.calc.thermal.designSets(res);
            v = s.values;
            Q = v.nodes{:, 4:9};
            Q(:, 2) = hypot(Q(:, 2), Q(:, 3));      % the two loads stand across each other
            Q(:, 3) = [];
            at = @(f_T, f_n, T) gbd.calc.efficiency.designLosses(res, struct('f_T', f_T, 'f_n', f_n, 'T_oil', T));
            D = at(1, 1, v.Tref_C);
            tc.verifyEqual(sum(Q(:)), D.P_loss, 'RelTol', 1e-9);
            kind = @(D, name) sum([D.items(strcmp({D.items.kind}, name)).P]);
            tc.verifyEqual(sum(Q(:, 1)), kind(D, 'mesh'), 'RelTol', 1e-9);
            tc.verifyEqual(sum(Q(:, 4)), kind(D, 'windage'), 'RelTol', 1e-9);
            M = gbd.calc.thermal.readTables(withSet(gbd.calc.thermal.spec(), s));
            op = struct('f_T', 0.4, 'f_n', 0.8, 'flow', 1, 'T_feed', 80, 'T_air', 50, 'T_engine', [], 'T_loss', 90, 'T_ref', v.Tref_C, ...
                'flows', struct('oil', v.thermal_oil));
            [~, info] = gbd.calc.thermal.network(M, op, struct());
            D = at(0.4, 0.8, 90);
            tc.verifyEqual(sum(info.losses.Q(:, 1)), kind(D, 'mesh'), 'RelTol', 1e-9);
            tc.verifyEqual(sum(info.losses.Q(:, 4)), kind(D, 'windage'), 'RelTol', 1e-9);
            tc.verifyEqual(sum(info.losses.Q(:, 2:3), 'all'), kind(D, 'bearing'), 'RelTol', 1e-9);
        end

        function testPassOnlyAtTheWorstCorner(tc)
            % a limit between the middle and the bad corner: not passed, and it says so
            in = gbd.calc.defaults(gbd.calc.thermal.spec());
            in.Tbrg_C = 400;
            out = gbd.calc.thermal.compute(in);
            c = checkOf(out, 'bearing_temp');
            tc.assertEqual(c.state, 'pass');
            high = c.value;
            in.Tbrg_C = high - 1;                   % one degree below the bad corner
            out = gbd.calc.thermal.compute(in);
            c = checkOf(out, 'bearing_temp');
            tc.verifyEqual(c.state, 'finding');
            tc.verifySubstring(c.reason_en, 'not certain');
            tc.verifyEqual(c.value, high, 'RelTol', 1e-9);
            w = out.warnings(strcmp({out.warnings.code}, 'thermal_bearing_temp'));
            tc.verifySubstring(w.msg_en, 'The place to measure in a test:');
            in.Tbrg_C = 80;                         % below the middle too: a plain finding
            c = checkOf(gbd.calc.thermal.compute(in), 'bearing_temp');
            tc.verifyEqual(c.state, 'finding');
            tc.verifyFalse(contains(c.reason_en, 'not certain'));
            tc.verifyLessThan(c.value, high);
        end

        function testUncertainClearanceNamesWhatToMeasure(tc)
            % the same for a clearance: the smallest clearance of a bearing between what the
            % middle and the bad corner take
            S = gbd.calc.thermal.spec();
            in = gbd.calc.defaults(S);
            in.bearings(2:end, :) = [];
            [in.bearings.Slo_um, in.bearings.Shi_um] = deal(500, 600);
            D = gbd.calc.thermal.compute(in).data();
            T = D(2).T;
            k = find(cellfun(@(c) strcmp(c{2}, 'Clearance left in the bearings'), T.kind));
            taken = 500 - [T.mid(k), T.worst(k)];
            tc.assertGreaterThan(taken(2), taken(1) + 1);
            in.bearings.Slo_um = mean(taken);
            out = gbd.calc.thermal.compute(in);
            c = checkOf(out, 'play');
            tc.verifyEqual(c.state, 'finding');
            tc.verifySubstring(c.reason_en, 'This is not certain in this design');
            tc.verifySubstring(c.reason_en, 'The place to measure in a test:');
        end

        function testEveryResultHasItsRange(tc)
            % each clearance and fit stands between its two ends, and its check names both
            [~, in] = pageOf(designCase('M1'));
            out = gbd.calc.thermal.compute(in);
            D = out.data();
            T = D(2).T;
            tc.verifyGreaterThan(height(T), 10);
            tc.verifyLessThanOrEqual(min(T.best, T.worst), T.mid + 1e-9);
            tc.verifyGreaterThanOrEqual(max(T.best, T.worst), T.mid - 1e-9);
            for id = {'play', 'backlash', 'inner_fit', 'outer_fit', 'bearing_temp', 'scuffing'}
                c = checkOf(out, id{1});
                tc.verifySubstring(c.reason_en, 'with the uncertainty of the coefficients', id{1});
            end
        end

        function testColdStartHasItsSmallestPlay(tc)
            % the clearance through the cold start is never larger than in the steady states, and
            % the text says when it is smallest
            [~, in] = pageOf(designCase('M1'));
            in.brg_class = 'C4';
            out = gbd.calc.thermal.compute(in);
            c = checkOf(out, 'play');
            D = out.data();
            T = D(2).T;
            play = cellfun(@(c) strcmp(c{2}, 'Clearance left in the bearings'), T.kind);
            tc.verifyLessThanOrEqual(T.worst(play), T.mid(play) + 1e-9);
            tc.verifyEqual(c.value, min(T.worst(play)), 'AbsTol', 1e-9);
            tc.verifyTrue(contains(c.reason_en, {'This is '}), c.reason_en);
            t = D(3).T;
            tc.verifyEqual(t{1, 1}, 0);
            tc.verifyGreaterThan(t{end, 1}, 40);
        end

        function testEveryBearingHasItsOwnColdStart(tc)
            % cold starts with one coefficient at an end of its range: in none of them is a ring
            % looser, or a clearance smaller, than the page says for the bad corner
            [~, in] = pageOf(designCase('M1'));
            M = gbd.calc.thermal.readTables(in);
            make = @(op, K) gbd.calc.thermal.network(M, op, K);
            op = struct('flows', struct('oil', char(in.thermal_oil)), 'T_ref', in.Tref_C, 'T_feed', in.Tin_C, ...
                'T_air', in.Tair_C, 'T_engine', in.Teng_C, 'flow', in.flow_pct / 100, 'f_T', in.top_pct / 100, 'f_n', 1);
            idle = struct('f_T', in.idleT_pct / 100, 'f_n', in.idlen_pct / 100, ...
                'flow', op.flow * min(1, in.margin * in.idlen_pct / 100));
            x = struct('T_cold', in.Tcold_C, 'T_ok', in.Tok_C, 't_warm', 60 * in.twarm_min, ...
                't_end', 60 * in.twarm_min + 3000, 'range', true, 'K', struct());
            E = gbd.calc.thermal.expansions(M, struct('class', char(in.brg_class), 'liner', in.liner_mm, ...
                'liner_pm', in.liner_pm, 'held', strcmp(char(in.ring_held), 'yes'), 'room', in.room_mm));
            [rings, plays] = deal(E(strcmp({E.kind}, 'inner_fit')), E(strcmp({E.kind}, 'play')));
            C = gbd.therm.coef();
            [hold, needed] = deal(Inf, -Inf);
            for id = {'seat', 'bearing_oil', 'bearing_catch', 'ball_drag', 'thrown_oil'}
                for value = [C.lo(strcmp(C.id, id{1})), C.hi(strcmp(C.id, id{1}))]
                    x.K = struct(id{1}, value);
                    s = gbd.therm.operate('start', make, op, x, idle);
                    f = (s.t > 0 & s.t < s.t_takeoff) * idle.f_n + (s.t >= s.t_takeoff);
                    hold = min([hold, arrayfun(@(e) min(e.at(s.T, f).inner.I(:, 1)), rings)]);
                    needed = max([needed, arrayfun(@(e) max(e.at(s.T, f).needed), plays)]);
                end
            end
            p = gbd.calc.thermal.plays(in);
            tc.verifyLessThanOrEqual(min([p.hold]), hold);
            tc.verifyGreaterThanOrEqual(max([p.needed]), needed);
        end

        function testHowLooseAnOuterRingSits(tc)
            % per operating point, for the loosest and the tightest pair; a wider bore adds itself, a tight one leaves none
            [~, in] = pageOf(designCase('M1'));
            p = gbd.calc.thermal.plays(in);
            on = strcmp({p.type}, 'roller');
            tc.verifyTrue(any(on));
            tc.verifyTrue(all(isnan(vertcat(p(~on).loose)), 'all'));
            was = vertcat(p(on).loose);
            tc.verifySize(was, [sum(on) * numel(p(1).f_T), 2]);
            tc.verifyTrue(all(was(:, 1) > was(:, 2) & was(:, 2) >= 0));
            rows = [p(on).k];
            wide = in;
            wide.bearings.Olo_um(rows) = in.bearings.Olo_um(rows) - 20;
            wide.bearings.Ohi_um(rows) = in.bearings.Ohi_um(rows) - 20;
            q = gbd.calc.thermal.plays(wide);
            more = vertcat(q(on).loose) - was;                  % within 1 %: the liner round the wider bore is a little larger
            tc.verifyEqual(more(was > 0), 20 * ones(nnz(was), 1), 'RelTol', 0.01);
            tc.verifyTrue(all(more >= 0 & more < 20.2, 'all'));
            tight = in;
            tight.bearings.Olo_um(rows) = 60;
            tight.bearings.Ohi_um(rows) = 90;
            q = gbd.calc.thermal.plays(tight);
            tc.verifyEqual(vertcat(q(on).loose), zeros(size(was)));
        end

        function testAluminiumSeatWithoutLinerIsAFinding(tc)
            % a warm aluminium seat lets the outer rings go; a liner holds back part of it, a stop
            % makes the loose ring harmless
            [~, in] = pageOf(designCase('M1'));
            tc.verifyEqual(in.liner_mm, 5);                % the liners of the plan, with their fit
            tc.verifyGreaterThan(in.liner_pm, 1);
            tc.verifyEqual(in.ring_held, 'yes');
            on = strcmp(in.bearings.type, 'roller') | strcmp(in.bearings.type, 'ball');
            tc.verifyTrue(all(in.bearings.wall_mm(on) > 0 & in.bearings.Llo_um(on) > 0));    % each bearing has its own
            % the wall is thinnest round the gap of the free ring, and thicker by it under the roller bearing beside
            tc.verifyEqual(min(in.bearings.wall_mm(on)), in.liner_mm);
            tc.verifyEqual(max(in.bearings.wall_mm), in.liner_mm + gbd.cad.plan.ringGap('qj'));
            own = gbd.calc.thermal.compute(in);
            [in.liner_mm, in.liner_pm] = deal(9, 2.5);     % so the values for all of them change nothing
            tc.verifyEqual(checkOf(gbd.calc.thermal.compute(in), 'liner').value, checkOf(own, 'liner').value, 'AbsTol', 1e-9);
            in.bearings = removevars(in.bearings, {'wall_mm', 'Llo_um', 'Lhi_um'});         % a table saved before
            [in.liner_mm, in.liner_pm, in.ring_held] = deal(0, 1.6, 'no');
            out = gbd.calc.thermal.compute(in);
            c = checkOf(out, 'outer_fit');
            tc.verifyEqual(c.state, 'finding');
            [in.liner_mm, in.liner_pm, in.ring_held] = deal(8, 1.6, 'no');
            lined = gbd.calc.thermal.compute(in);
            tc.verifyLessThan(checkOf(lined, 'outer_fit').value, c.value - 20);
            % the seat of this tight liner stays just below its limit, also in the cold start that heats the
            % bearing most; a slightly tighter one goes a little over it there, and with the middle
            % coefficients stays far below
            tc.verifyEqual(checkOf(lined, 'liner').state, 'pass');
            in.liner_pm = 1.7;
            c = checkOf(gbd.calc.thermal.compute(in), 'liner');
            tc.verifySubstring(c.reason_en, 'not certain');
            tc.verifyLessThan(c.value, 1.15 * c.limit);
            in.liner_mm = 0;
            in.ring_held = 'yes';
            held = gbd.calc.thermal.compute(in);
            tc.verifyEqual(checkOf(held, 'outer_fit').state, 'pass');
            tc.verifySubstring(checkOf(held, 'outer_fit').reason_en, 'A pin or a slot holds the ring');
        end

        function testNoClearanceClassIsNotEvaluated(tc)
            in = gbd.calc.defaults(gbd.calc.thermal.spec());
            in.brg_class = 'unknown';
            out = gbd.calc.thermal.compute(in);
            tc.verifyEqual(checkOf(out, 'play').state, 'not_evaluated');
            tc.verifyNotEqual(out.headline.state, 'pass');
            w = out.warnings(strcmp({out.warnings.code}, 'thermal_play'));
            tc.verifyNumElements(w, 1);
            tc.verifySubstring(w.action_en, 'The clearance of the class');
        end

        function testTheAdviceHelps(tc)
            % the class a warning names is enough, and the oil temperature it names cools the part
            % below its limit
            in = gbd.calc.defaults(gbd.calc.thermal.spec());
            in.brg_class = 'CN';
            out = gbd.calc.thermal.compute(in);
            tc.assertEqual(checkOf(out, 'play').state, 'finding');
            w = out.warnings(strcmp({out.warnings.code}, 'thermal_play'));
            class = regexp(w.action_en, 'class “(C\d)', 'tokens', 'once');
            tc.assertNotEmpty(class, w.action_en);
            in.brg_class = class{1};
            tc.verifyEqual(checkOf(gbd.calc.thermal.compute(in), 'play').state, 'pass');
            in.Tbrg_C = checkOf(out, 'bearing_temp').value - 8;
            out = gbd.calc.thermal.compute(in);
            w = out.warnings(strcmp({out.warnings.code}, 'thermal_bearing_temp'));
            T = regexp(w.action_en, 'at most ([\d.-]+) °C', 'tokens', 'once');
            in.Tin_C = str2double(T{1});
            tc.verifyLessThan(checkOf(gbd.calc.thermal.compute(in), 'bearing_temp').value, in.Tbrg_C + 1);
            % what more oil is said to do, it does
            K = regexp(w.action_en, 'the oil flow cools this place by about ([\d.]+) K', 'tokens', 'once');
            hot = checkOf(gbd.calc.thermal.compute(in), 'bearing_temp').value;
            in.flow_pct = 150;
            cooler = checkOf(gbd.calc.thermal.compute(in), 'bearing_temp').value;
            tc.verifyLessThan(cooler, hot - 0.5 * str2double(K{1}));
            % no advice asks for oil colder than the air that cools it
            in = gbd.calc.defaults(gbd.calc.thermal.spec());
            in.Tbrg_C = 90;
            out = gbd.calc.thermal.compute(in);
            w = out.warnings(strcmp({out.warnings.code}, 'thermal_bearing_temp'));
            tc.verifyEqual(w.field, 'flow_pct');
            tc.verifySubstring(w.action_en, 'colder than the outside air (53 °C)');
        end

        function testUnknownEngineFlangeIsInsulated(tc)
            in = gbd.calc.defaults(gbd.calc.thermal.spec());
            T = @(in) rowValue(gbd.calc.thermal.compute(in), sprintf('T%d', find(strcmp(in.nodes.part, 'case_rear'))));
            tc.verifyEmpty(in.Teng_C);
            cold = T(in);
            in.Teng_C = 250;
            tc.verifyGreaterThan(T(in), cold + 1);
            out = gbd.calc.thermal.compute(in);
            tc.verifyEqual(checkOf(out, 'balance').state, 'pass');
        end

        function testClearanceClasses(tc)
            % read again from the tables of the makers: bore 100 to 120 mm, C3 85 to 125 µm
            % (JTEKT, Table 10-8); four-point bearing 115 to 175 µm along the axis (Schaeffler)
            tc.verifyEqual(gbd.therm.clearance('roller', 110, 'C3'), [85 125]);
            tc.verifyEqual(gbd.therm.clearance('roller', 120, 'CN'), [50 90]);
            tc.verifyEqual(gbd.therm.clearance('roller', 55, 'C5'), [110 140]);      % JTEKT, Table 10-8
            tc.verifyEqual(gbd.therm.clearance('four_point', 55, 'C5'), [NaN NaN]);
            tc.verifyEqual(gbd.therm.clearance('roller', 120.1, 'CN'), [60 105]);
            tc.verifyEqual(gbd.therm.clearance('four_point', 110, 'CN'), [115 175] * tand(35), 'RelTol', 1e-12);
            % the smallest and the largest roller bearing of the catalogue, every class
            of = @(d) cell2mat(cellfun(@(c) gbd.therm.clearance('roller', d, c), {'CN', 'C3', 'C4', 'C5'}, 'UniformOutput', false));
            tc.verifyEqual([of(15); of(200)], [20 45 35 60 50 75 65 90; 90 145 140 195 195 250 275 330]);
            tc.verifyEqual(of(10), NaN(1, 8));                                       % the table begins above 10 mm
            [~, source] = gbd.therm.clearance('roller', 15, 'C5');
            tc.verifySubstring(source{2}, 'JTEKT');
            tc.verifyEqual(gbd.therm.clearance('roller', 5000, 'CN'), [NaN NaN]);
            tc.verifyEqual(gbd.therm.clearance('roller', 110, 'unknown'), [NaN NaN]);
            tc.verifyEqual(gbd.therm.special([105 130]), '105–130 µm');              % made to order
            tc.verifyEqual(gbd.therm.special('105–130 µm'), [105 130]);
            tc.verifyEmpty(gbd.therm.special('C5'));
            tc.verifyEmpty(gbd.therm.special(''));
            tc.verifyEqual(gbd.therm.clearance('roller', 30, '105–130 µm'), [105 130]);
            tc.verifyEqual(gbd.therm.clearance('four_point', 30, '105–130 µm'), [NaN NaN]);
            q = gbd.therm.oilLimits('mil23699');
            tc.verifyEqual([q.T_use, q.T_scuff], [204, (425 - 32) / 1.8], 'AbsTol', 0.1);
        end

        function testFlashTemperature(tc)
            % the flash temperature over the friction, by hand calculation outside the app (points of
            % contact as coordinates, speeds as vectors, 200,000 points on the path)
            p = struct('z1', 25, 'z2', 50, 'mn', 3, 'alpha_n', 20, 'beta', 0, 'b', 30, 'x1', 0, 'x2', 0, 'internal', false, ...
                'da1', [], 'da2', [], 'K', 1, 'relief', false);
            f = gbd.therm.flash(p, 300, 6000, 0.3, 5);
            tc.verifyEqual([f.T / f.mu, f.w], [79.79882705 / 0.08132337, 283.7807393], 'RelTol', 1e-6);
            % the friction by hand: 283.78 N/mm, 2 * 23.562 * sin 20° m/s, radius 8.5505 mm, 5 mPa·s, Ra 0.3
            tc.verifyEqual(f.mu, 0.0378715196, 'RelTol', 1e-6);
            tc.verifyEqual(gbd.therm.flash(p, 300, 6000, 0.3, 5, 1).mu, f.mu / 0.8, 'RelTol', 1e-12);
            fast = [gbd.therm.flash(p, 300, 15000, 0.3, 5), gbd.therm.flash(p, 300, 30000, 0.3, 5)];
            tc.verifyEqual(fast(1).mu, fast(2).mu, 'RelTol', 1e-12, 'the speed counts as 50 m/s at most');
            per = @(varargin) ratio(gbd.therm.flash(varargin{:}, 0.3, 5));
            q = p;
            [q.z1, q.z2, q.mn, q.beta, q.b, q.K] = deal(31, 110, 2, 15, 45, 1.2);
            % overlap ratio 1.85: always several pairs
            tc.verifyEqual(per(q, 388.5, 22000), 196.4549487 / 0.08132337, 'RelTol', 1e-6);
            tc.verifyEqual(gbd.therm.flash(q, 388.5, 22000, 0.3, 5).v_slide, 15.83928, 'RelTol', 1e-4);
            q.relief = true;                        % the load comes on slowly: much cooler
            tc.verifyEqual(per(q, 388.5, 22000), 105.4859932 / 0.08132337, 'RelTol', 1e-3);
            q.b = 22;                               % overlap ratio 0.906: between the two rules
            tc.verifyEqual(per(q, 200, 22000), 82.6789965 / 0.08132337, 'RelTol', 1e-3);
            q.relief = false;
            tc.verifyEqual(per(q, 200, 22000), 149.6358774 / 0.08132337, 'RelTol', 1e-6);
            q = p;
            q.relief = true;                        % spur teeth with relief
            tc.verifyEqual(per(q, 300, 6000), 50.3675125 / 0.08132337, 'RelTol', 1e-3);
            q = p;
            [q.z1, q.z2, q.b, q.internal] = deal(37, 97, 40, true);
            tc.verifyEqual(per(q, 200, 3000), 8.966645501 / 0.08132337, 'RelTol', 1e-6);
            tc.verifyEqual(gbd.therm.flash(p, 0, 6000, 0.3, 5).T, 0);
            tc.verifyEqual([gbd.therm.flash(q, 200, 3000, NaN, 5).T, gbd.therm.flash(q, NaN, 3000, 0.3, 5).T], [NaN, NaN]);
        end

        function testScuffingLimitAgainstAGearTest(tc)
            % the Ryder gears (28 teeth, diametral pitch 8, 22.5°, 6.35 mm wide, tip circle 94.44 mm,
            % 10,000 rpm, oil 74 °C, Ra 0.406 µm: Townsend, Baber and Nagy, NASA, NTRS 19830011879)
            % with the teeth at 90 + 0.0125 F_bt/b X_L °C (ISO/TS 6336-21:2022, (51)).
            % At the least load a MIL-PRF-23699 oil must carry, 102 % of 2,100 lb/in, the contact
            % stands at the lower end of the scatter: an oil that only just meets the specification
            % scuffs where one gear in twenty does. The gearbox oil must carry 145 %: the app adds the
            % difference of the two temperatures to the mean of the first
            p = struct('z1', 28, 'z2', 28, 'mn', 25.4 / 8, 'alpha_n', 22.5, 'beta', 0, 'b', 6.35, 'x1', 0, 'x2', 0, ...
                'internal', false, 'da1', 94.44, 'da2', 94.44, 'K', 1, 'relief', false);
            T = zeros(1, 2);
            for k = 1:2
                load = [1.02 1.45] * 2100;              % on a line of 1 inch [lb/in]
                torque = load(k) * 4.4482216 / 25.4 * 6.35 * 88.9 / 2000;
                T(k) = 90 + 0.0125 * load(k) / cosd(22.5) * 0.8 ...
                    + gbd.therm.flash(p, torque, 10000, 0.406, gbd.calc.shared.oil('mil23699', 74).eta).T;
            end
            mean = gbd.therm.oilLimits('mil23699').T_scuff;
            fprintf('@ Ryder contact %.1f and %.1f\n', T);
            tc.verifyEqual(gbd.therm.scuff(0, T(1), mean).risk(1), 0.05, 'AbsTol', 0.02);
            tc.verifyEqual(mean + diff(T), gbd.therm.oilLimits('dod85734').T_scuff, 'AbsTol', 1);
        end

        function testDrawnCoefficients(tc)
            % the value 95 of 100 calculations stay below: the same one every time, the
            % random numbers of the user untouched, between the middle and the worst
            in = gbd.calc.defaults(gbd.calc.thermal.spec());
            was = rng(7);
            back = onCleanup(@() rng(was));
            before = rng();
            a = gbd.calc.thermal.compute(in);
            tc.verifyEqual(rng(), before);
            b = gbd.calc.thermal.compute(in);
            tc.verifyEqual(a.summary_en, b.summary_en);
            tc.verifyEqual(a.checks, b.checks);
            tc.verifySubstring(a.summary_en, '95');
        end

        function testStory(tc)
            % the report of the page: every formula with its numbers gives the row it leads to
            in = gbd.calc.defaults(gbd.calc.thermal.spec());
            out = gbd.calc.thermal.compute(in);
            verifyCalcStory(tc, 'calc.thermal', in, out);
            % and for a design, whose headline is another clearance
            [out, in] = pageOf(designCase('M1'));
            verifyCalcStory(tc, 'calc.thermal', in, out);
        end

    end
end

function [out, in, S] = pageOf(res)
% The page with the values of a design.
S = gbd.calc.thermal.spec();
in = withSet(S, gbd.calc.thermal.designSets(res));
out = gbd.calc.thermal.compute(in);
end

function q = ratio(f)
% The flash temperature a friction of 1 would give.
q = f.T / f.mu;
end
