classdef LadderTest < matlab.unittest.TestCase
    %LADDERTEST The steps that hold the planets upright, and the strength of their parts by hand.
    %   gbd.calc.housingfea.ladder, .flexPin, .pinCore, .plateSlope, .fatigueSum and .discChecks.

    methods (TestClassSetup)
        function addPaths(~)
            root = fileparts(fileparts(mfilename('fullpath')));
            addpath(root);
            gbd_setup();
        end
    end

    methods (Test)
        function testLifeOfAStress(tc)
            % the line from 0.77 su at 1000 turns to the endurance limit of the shafts at 1e6
            in = struct('shaft_su', 1240, 'ka', 0.85, 'ke', 0.753, 'nf_min', 1.5);
            Se = 0.85 * 0.753 * 620;
            D = @(n, a, m, Kf) gbd.calc.housingfea.fatigueSum(in, [n, a, m], Kf);
            tc.verifyEqual(D(1000, 0.77 * 1240 / 1.5, 0, 1), 1, 'RelTol', 1e-12);
            tc.verifyEqual(D(1e6, 1.0001 * Se / 3, 0, 2), 1, 'RelTol', 5e-3);
            tc.verifyEqual(D(1e12, 0.9999 * Se / 1.5, 0, 1), 0);
            tc.verifyEqual(D(5000, sqrt(0.77 * 1240 * Se) / 1.5, 0, 1), 5000 / 10^4.5, 'RelTol', 1e-9);
            % the mean stress as in the check of the shafts, and Miner's sum
            tc.verifyEqual(D(5000, 200, 300, 1), D(5000, 200 / (1 - 450 / 1240), 0, 1), 'RelTol', 1e-9);
            tc.verifyEqual(gbd.calc.housingfea.fatigueSum(in, [5000 400 0; 7000 300 0], 1), D(5000, 400, 0, 1) + D(7000, 300, 0, 1), 'RelTol', 1e-12);
            % notched bars of 4340 with 200 ksi (MIL-HDBK-5J, figure 2.3.1.3.8(l)) bear a stress
            % from nothing to 608 MPa 12 000 times: with the margin of the app the line stays below
            top = 6.895 * (31.2 + 10^((7.52 - log10(12000)) / 1.96));
            allowed = fzero(@(s) D(12000, s / 2, s / 2, 2) - 1, [250 700]);
            tc.verifyLessThan(allowed, top / 1.5);
            tc.verifyGreaterThan(allowed, 0.6 * top / 1.5);
        end

        function testSlopeOfThePlate(tc)
            % a narrow ring against the theory of beams. Between two pins, the angle 2α apart, the bending
            % moment grows as H sin θ from the middle, H = M/(2 sin α), and the twist that costs the least
            % energy is H (cos θ - sin α/α). The boss makes the ring a little stiffer
            [a, w, t, E] = deal(100, 4, 1, 205e3);
            for N = 3:5
                al = pi / N;
                byHand = a / (4 * sin(al)^2) * ((al - sin(2 * al) / 2) / (E * w * t^3 / 12) ...
                    + (al + sin(2 * al) / 2 - 2 * sin(al)^2 / al) / (E / 2.6 * w * t^3 / 3));
                c = gbd.calc.housingfea.plateSlope(N, a, 2, a + [-w w] / 2, [], t, E);
                tc.verifyLessThan(c, byHand);
                tc.verifyGreaterThan(c, 0.93 * byHand);
            end
            % a hold makes it stiffer, a thicker plate with the cube
            free = gbd.calc.housingfea.plateSlope(5, 79, 24, [38 114], [], 14, E);
            held = gbd.calc.housingfea.plateSlope(5, 79, 24, [38 114], 60, 14, E);
            tc.verifyLessThan(held, 0.8 * free);
            tc.verifyEqual(gbd.calc.housingfea.plateSlope(5, 79, 24, [38 114], [], 28, E), free / 8, 'RelTol', 1e-9);
        end

        function testFlexiblePinByHand(tc)
            [t, s, in, plate] = stageOf('M1');
            p = gbd.calc.housingfea.flexPin(t, s, in, plate);
            tc.verifyTrue(p.ok, strjoin(p.why, ', '));
            I = pi / 64 * p.d^4;
            tc.verifyEqual(p.k, in.shaft_E * I / p.l / 1000, 'RelTol', 1e-12);
            % the load stands over the middle of the teeth: the slope of the core takes away those of plate and
            % sleeve, so that the planet stays upright
            tc.verifyEqual(1000 * p.P * (p.a * p.l - p.l^2 / 2) / (in.shaft_E * I), p.slope(3), 'RelTol', 1e-5);     % the search for the length ends at 1e-6 mm
            tc.verifyEqual(p.slope(3), p.slope(2) - p.slope(1), 'AbsTol', 1e-12);
            core = p.checks(strcmp({p.checks.id}, 'core'));
            tc.verifyEqual(core.value, 32 * p.P_max * max(p.a, p.l - p.a) / (pi * p.d^3) ...
                + in.shaft_E * p.d / 2 / p.l * 2e-3, 'RelTol', 1e-9);
            % a thinner core does not live as long, and one that tilts more than it may neither
            [c, angle] = gbd.calc.housingfea.pinCore(p, in, s.n_c, [1e-3 2e-3]);
            tc.verifyTrue(c.ok);
            tc.verifyGreaterThanOrEqual(angle, [1e-3 2e-3] * (1 - 1e-6));
            tc.verifyFalse(gbd.calc.housingfea.pinCore(p, in, s.n_c, [1.02 * angle(1), 0]).ok);
            tc.verifyFalse(gbd.calc.housingfea.pinCore(p, in, s.n_c, [0, 1.02 * angle(2)]).ok);
            q = p;
            q.d = 0.95 * p.d;
            tc.verifyGreaterThan(gbd.calc.housingfea.pinCore(q, in, s.n_c, [1e-3 2e-3]).value, core.value);
            % the seat: the pressure of the load and of the tilt, with 2/π for a press fit that stays closed
            seat = p.checks(strcmp({p.checks.id}, 'seat'));
            byHand = 2 / pi * (p.P * (6 * p.a + 4 * p.s_seat) + 6 * 1000 * p.k * 1e-3) / (p.d_seat * p.s_seat^2);
            tc.verifyEqual(seat.value, byHand, 'RelTol', 1e-6);     % the sizing ends at 1e-6 mm
        end

        function testThePlateOfAFlexiblePinIsOfTheMetalOfTheCarrier(tc)
            [t, s, in, plate] = stageOf('M1');
            in = rmfield(in, intersect(fieldnames(in), {'carrier_E', 'carrier_nu', 'carrier_rho', 'carrier_plate', 'shaft_rho'}));
            in = gbd.mat.put(in, struct('shaft', '4340', 'carrier', '4340'));
            steel = gbd.calc.housingfea.flexPin(t, s, in, plate);
            p = gbd.calc.housingfea.flexPin(t, s, gbd.mat.put(in, struct('carrier', 'TI64')), plate);
            limit = @(p, id) p.checks(strcmp({p.checks.id}, id)).limit;
            tc.verifyEqual(limit(p, 'plate'), gbd.mat.value('TI64', 'Rp02', 20) / 1.5, 'RelTol', 1e-12);
            tc.verifyEqual(limit(steel, 'plate'), in.shaft_sy / 1.5, 'RelTol', 1e-12);
            tc.verifyEqual(limit(p, 'core'), limit(steel, 'core'));          % the pin is steel in both
            % a plate of half the modulus gives way more
            tc.verifyGreaterThan(p.slope(1) * (p.plate_t / steel.plate_t)^3, 1.2 * steel.slope(1));
            % a shaft of titanium makes no titanium pin
            tc.verifyEqual(gbd.calc.housingfea.flexPin(t, s, gbd.mat.put(in, struct('shaft', 'TI64')), plate), steel);
        end

        function testDiscHoldsUpToItsAngle(tc)
            res = designCase('M1');
            K = gbd.cad.partPlan(res, struct('coupling', 'diaphragm')).layout.coupling;
            in = res.R.in;
            tc.verifyTrue(K.ok, strjoin(K.why, ', '));
            ids = @(C) {C(~[C.ok]).id};
            tc.verifyEmpty(ids(gbd.calc.housingfea.discChecks(K, in, in.n_prop, K.angle * [0.99 0.99])));
            tc.verifyEqual(ids(gbd.calc.housingfea.discChecks(K, in, in.n_prop, K.angle * [1.05 1.05])), {'disc'});
            % the torque alone shears the thin discs with T/(2 π r² t)
            tc.verifyEqual(K.tau, 1000 * in.K_over * in.T_prop / (2 * pi * K.r(1)^2 * K.t_disc(1)), 'RelTol', 1e-9);
            % the tube as a shaft
            tube = gbd.calc.housingfea.discChecks(K, in, in.n_prop);
            tube = tube(strcmp({tube.id}, 'tube'));
            tc.verifyEqual(tube.value, sqrt(3) * 16000 * in.K_over * in.T_prop * 2 * K.tube(2) ...
                / (pi * ((2 * K.tube(2))^4 - (2 * K.tube(1))^4)), 'RelTol', 1e-9);
        end

        function testDiscCouplingHasNoSharpEnds(tc)
            % both parts are drawn with the chamfer, so the check of their making has a value
            P = gbd.cad.partPlan(designCase('M1'), struct('coupling', 'diaphragm'));
            e = gbd.cad.rule('shaft_edge_chamfer');
            for id = {'coupling_disc', 'coupling_hub'}
                p = P.parts(strcmp({P.parts.id}, id{1}));
                C = gbd.prod.dfm(p, gbd.prod.heat(p, gbd.prod.grade(gbd.prod.defaultGrade(p))));
                tc.verifyEmpty({C(strcmp({C.state}, 'not_evaluated')).id}, id{1});
                c = C(strcmp({C.id}, 'end_chamfer'));
                tc.verifyEqual({c.value, c.state}, {e, 'pass'}, id{1});
                path = vertcat(p.profile.p);
                R = max(path(:, 1));
                tc.verifyTrue(any(all(abs(path - [R - e, max(path(:, 2))]) < 1e-9, 2)), id{1});
            end
        end

        function testDetailOfTheDesignReachesThePlan(tc)
            % res.detail, unless the options say something else
            res = designCase('M1');
            res.detail = struct('coupling', 'diaphragm', 'mount', 'flexpin', 'crown_um', 9, ...
                'walls', struct('shell', 7, 'front', 9));
            P = gbd.cad.partPlan(res);
            tc.verifyEqual({P.layout.coupling.type, P.layout.mount.kind, P.layout.crown.um}, {'diaphragm', 'flexpin', 9});
            H = gbd.calc.housingfea.designHousing(res);
            tc.verifyEqual([H.wall, H.thick.front], [7 9]);
            Q = gbd.cad.partPlan(res, struct('coupling', 'spline', 'crown', 4));
            tc.verifyEqual({Q.layout.coupling.type, Q.layout.mount.kind, Q.layout.crown.um}, {'coupling', 'flexpin', 4});
            res.detail = struct();
            tc.verifyEqual(gbd.cad.partPlan(res).mass, gbd.cad.partPlan(designCase('M1')).mass);
            tc.verifyError(@() gbd.calc.housingfea.ladder(res, struct('mount', 'ball')), 'gbd:cad:choice');
            tc.verifyEmpty(gbd.calc.housingfea.ladder(designCase('M0')));
        end

        function testOneStepWithSeveralChecks(tc)
            % the longer search saves one step alone, and a mount on flexible pins has several checks
            check = @(id) struct('id', id, 'value', 1, 'limit', 2, 'unit', 'mrad', 'D', NaN, 'ok', true);
            s = struct('step', 3, 'coupling', 'spline', 'mount', 'flexpin', 'SH', 1.2, 'SF', 1.5, 'um', 4, 'teeth', true, ...
                'parts', true, 'ok', true, 'exact', true, 'kg', 0.1, 'why', {{}}, 'width', 10, 'share', 0.2, ...
                'checks', [check('spline'), check('core'), check('pin')]);
            [T, C] = gbd.tools.cad.stepTables(s);
            tc.verifySize(T, [1 14]);
            tc.verifyEqual(C.step, [3; 3; 3]);
            tc.verifyEqual(C.id, {'spline'; 'core'; 'pin'});
            other = s;
            [other.step, other.checks] = deal(4, check('spline'));
            [T, C] = gbd.tools.cad.stepTables([s, other]);
            tc.verifyEqual(T.step, [3; 4]);
            tc.verifyEqual(C.step, [3; 3; 3; 4]);
        end

        function testTiltOfDiscAndPinIsSizedToo(tc)
            % the housing has to be stiff enough for the thin disc and the flexible pin, each for the whole life and
            % at the largest load; a second call gives the same without a new solution
            res = designCase('M1');
            res.detail = struct('coupling', 'diaphragm', 'mount', 'flexpin');
            F = gbd.calc.housingfea.sizingRun(res, [], 4);
            of = @(id) F.g(strcmp({F.g.id}, id));
            for id = {'disc', 'pin'}
                tc.verifyEqual(sort({of(id{1}).load}), {'life', 'limit'});
                tc.verifyGreaterThan([of(id{1}).use], 0);
            end
            res.detail.mount = 'straddle';
            F = gbd.calc.housingfea.sizingRun(res, [], 4);
            tc.verifyFalse(any(strcmp({F.g.id}, 'pin')));
            tc.verifyTrue(any(strcmp({F.g.id}, 'disc')));
        end

        function testPlanetsOnAnOilFilmHaveNoFlexiblePin(tc)
            res = gbd.run(gbd.accept.inputsOf('pt6a_1971'));
            R = gbd.calc.housingfea.ladder(res, struct('coupling', 'spline', 'mount', 'flexpin'));
            tc.verifyEqual({R.steps.mount}, {'straddle'});
            tc.verifyEqual(R.steps.step, 1);
            tc.verifyEqual(R.ways, {'spline', 'straddle'});
        end

        function testNoWayIsLeftForAnExpectation(tc)
            % the longer elements refuse the second way and hope for 88 kg, the elements of the page size it to 60 kg.
            % A finish that is told the best mass so far would leave it, as it did with the M601E: 81 hoped, 64 found
            W = struct('hoped', {72, 88, 90, NaN}, 'may', {true, false, true, false}, 'kg', NaN, 'ok', false, ...
                'never', {false, false, false, true});
            kg = [72, 60, 75, 1];
            [seen, stopAt] = deal([], Inf);
            [A, R] = gbd.calc.housingfea.lightestWay(W, @finish, @(i) 40, @(B) true);
            tc.verifyEqual(A.kg, 60);
            tc.verifyEqual([R.ok], [true true true false]);       % the third holds too, the last one is never sized
            tc.verifyEqual([R.may], [R.ok]);                      % the page lists the second one, too
            tc.verifyEqual([R.kg], [72 60 75 NaN]);
            tc.verifyEqual([R.least], [40 40 40 NaN]);
            tc.verifyEqual(seen, [1 3 2]);
            % the thinnest castings alone are as heavy as the best one: not one solution for it, but a little less counts
            seen = [];
            [~, R] = gbd.calc.housingfea.lightestWay(W, @finish, @(i) 40 + 32 * (i == 2), @(B) true);
            tc.verifyEqual(seen, [1 3]);
            tc.verifyTrue(isnan(R(2).kg) && ~R(2).ok);
            A = gbd.calc.housingfea.lightestWay(W, @finish, @(i) 40 + 31.9 * (i == 2), @(B) true);
            tc.verifyEqual(A.kg, 60);
            % the lightest leaves a place without oil: the next one that holds
            [A, R] = gbd.calc.housingfea.lightestWay(W, @finish, @(i) 40, @(B) B.kg ~= 60);
            tc.verifyEqual(A.kg, 72);
            tc.verifyEqual([R.dry], [false true false false]);
            [A, R] = gbd.calc.housingfea.lightestWay(W, @finish, @(i) 40, @(B) false);
            tc.verifyEqual([A.kg, nnz([R.dry])], [60, 3]);         % every one is dry: the lightest
            % a way left against the dry one is sized against the next one
            seen = [];
            [W(1:3).hoped] = deal(88, 60, 90);
            [W(1:3).may] = deal(true);
            A = gbd.calc.housingfea.lightestWay(W, @finish, @(i) 40 + 25 * (i == 3), @(B) B.kg ~= 60);
            tc.verifyEqual({A.kg, seen}, {72, [2 1 3]});
            % stopped by the reader after the first one, and before it
            [W(1:3).hoped] = deal(72, 88, 90);
            [seen, stopAt] = deal([], 2);
            A = gbd.calc.housingfea.lightestWay(W, @finish, @(i) 40, @(B) true);
            tc.verifyEqual(A.kg, 72);
            [seen, stopAt] = deal([], 1);
            tc.verifyError(@() gbd.calc.housingfea.lightestWay(W, @finish, @(i) 40, @(B) true), 'gbd:stopped');

            function B = finish(i, best)
                seen(end + 1) = i;
                if numel(seen) >= stopAt
                    error('gbd:stopped', 'Stopped.');
                end
                B = struct('ok', i ~= 4, 'kg', kg(i), 'cut', nargin > 1 && W(i).hoped > 1.03 * best);
                if B.cut
                    B.kg = W(i).hoped;
                end
            end
        end

        function testWaysSizedNextToEachOtherAreJudgedTheSame(tc)
            % whichever ends first, the winner and the table are those of one after the other
            W = struct('hoped', {72, 88, 90, NaN}, 'may', {true, false, true, false}, 'kg', NaN, 'ok', false, ...
                'never', {false, false, false, true});
            kg = [72, 60, 75, 1];
            one = @(i) struct('ok', true, 'kg', kg(i));
            [asked, lost] = deal({}, []);
            for least = {[40 40 40], [40 72 40], [40 71.9 40], [40 40 65]}
                for oiled = {@(B) true, @(B) B.kg ~= 60, @(B) false}
                    [A, R] = gbd.calc.housingfea.lightestWay(W, one, @(i) least{1}(i), oiled{1});
                    [B, Q, done] = gbd.calc.housingfea.lightestWay(W, [], @(i) least{1}(i), oiled{1}, @several);
                    tc.verifyEqual(B, A);
                    tc.verifyEqual(Q, R);
                    tc.verifyEqual(cellfun(@isempty, done), isnan([Q.kg]));
                end
            end
            % those that can be lighter than the most promising one is expected to be start with it, the others wait
            asked = {};
            [~, R] = gbd.calc.housingfea.lightestWay(W, [], @(i) 40 + 32 * (i == 2), @(B) true, @several);
            tc.verifyEqual(asked, {[1 3]});
            tc.verifyTrue(isnan(R(2).kg));
            % stopped by the reader: the best of those that are finished, and an error without one
            lost = [2 3];
            tc.verifyEqual(gbd.calc.housingfea.lightestWay(W, [], @(i) 40, @(B) true, @several).kg, 72);
            lost = 3;
            tc.verifyEqual(gbd.calc.housingfea.lightestWay(W, [], @(i) 40, @(B) true, @several).kg, 60);
            lost = 1:3;
            tc.verifyError(@() gbd.calc.housingfea.lightestWay(W, [], @(i) 40, @(B) true, @several), 'gbd:stopped');

            function C = several(list)
                asked{end + 1} = list;
                C = arrayfun(one, list, 'UniformOutput', false);
                C(ismember(list, lost)) = {[]};
            end
        end

        function testDesignSizedAsAWholeHoldsOnThePageToo(tc)
            % the button of cad.mounts: what it finds has to pass the checks of the housing page, which solves
            % the finished design anew
            res = gbd.run(gbd.accept.inputsOf('pt6a_1971'));
            gbd.calc.shared.toolbox('pde', false);                % without it nobody sizes the carriers
            tc.addTeardown(@() gbd.calc.shared.toolbox('pde', []));
            told = containers.Map('KeyType', 'double', 'ValueType', 'double');
            S = gbd.tools.cad.sizedDesign(res, struct('coupling', 'auto', 'mount', 'auto'), @(~, ~, share) noted(told, share));
            tc.verifyFalse(S.held);                               % every limit holds, but the design is not finished
            tc.verifyTrue(gbd.tools.cad.carriersOpen(res, S));
            share = cell2mat(values(told));                       % what the bar of the page shows only grows
            tc.verifyGreaterThan(numel(share), 5);
            tc.verifyGreaterThanOrEqual(diff(share), 0);
            tc.verifyLessThanOrEqual(share, 1);
            tc.verifyEqual(nnz(S.limits.missed), 0);
            % the search keeps a reserve: bearings and liners are chosen again for the temperatures of the sized design
            stress = S.limits(ismember(S.limits.id, {'life', 'limit'}), :);
            tc.verifyNotEmpty(stress);
            tc.verifyGreaterThanOrEqual(stress.after, 1.002 - 1e-5);
            tc.verifyEqual(height(S.ways), 2);                    % the first way holds, the discs are sized all the same
            w = S.ways;
            tc.verifyTrue(all(isfinite(w.kg) | w.least >= S.mass(2) | ~strcmp(w.why, '')));      % or left for a reason
            tc.verifyEqual(S.mass(2), min(w.kg(w.ok == 1 & w.dry == 0)), 'AbsTol', 1e-9);
            tc.verifyLessThanOrEqual(w.least(isfinite(w.kg)), w.kg(isfinite(w.kg)));
            there = S.walls.there == 1;
            tc.verifyGreaterThanOrEqual(S.walls.after(there), gbd.cad.rule('housing_wall'));
            tc.verifyEqual(S.mass(1), gbd.arch.massOf(res.R.best), 'AbsTol', 1e-6);      % one mass on every page
            % the longer search goes on from there, and never ends with a heavier design
            old = S;
            tc.verifyEmpty(S.carriers);                           % their plates stay as the rules have them
            before = rmfield(S, {'carriers', 'further'});         % a project from before these two were saved
            tc.verifyTrue(isequaln(gbd.tools.cad.withDetail(res, before), gbd.tools.cad.withDetail(res, S)));
            S = gbd.tools.cad.sizedDesign(res, before, [], true);
            tc.verifyEqual(S.further, [1, old.mass(2) - S.mass(2)], 'AbsTol', 1e-9);
            tc.verifyGreaterThanOrEqual(S.further(2), 0);
            tc.verifyEqual(nnz(S.limits.missed), 0);
            tc.verifyEqual([S.walls.before, S.walls.kg_before], [old.walls.before, old.walls.kg_before]);
            tc.verifyEqual(S.limits.before(1), old.limits.before(1));
            tc.verifyGreaterThan(height(S.runs), height(old.runs));
            tc.verifyEqual([S.held, S.steps.ok(S.took)], [0 1]);
            res = gbd.tools.cad.withDetail(res, S);
            tc.verifyEqual(gbd.arch.massOf(res.R.best), S.mass(2), 'AbsTol', 1e-6);
            tc.verifyEqual(gbd.arch.massOf(res.R.best), gbd.cad.designMass(res, gbd.cad.partPlan(res)).drawn, 'AbsTol', 1e-6);
            tc.verifyEqual(res.detail.walls.shell, S.walls.after(1));
            % between its ribs there is room for the oil lines: every mesh and bearing gets all its jets
            P = gbd.cad.partPlan(res);
            ribs = P.layout.cast.ribs;
            tc.verifyEqual(ribs.n, S.ribs(2));
            tc.verifyGreaterThanOrEqual(max(P.layout.cast.zones(:, 3)) * sind(180 / ribs.n) - ribs.t, gbd.cad.oil.ribRoom() - 1e-6);
            Y = gbd.cad.oil.system(P, gbd.cad.oil.supply(res));
            tc.verifyEmpty({Y.fed([Y.fed.jets] < [Y.fed.wanted]).part});
            Q = gbd.calc.housingfea.spec();
            sets = gbd.calc.housingfea.designSets(res);
            for k = 1:4                                           % rated load and limit load, the moment in both senses
                out = gbd.calc.housingfea.compute(withSet(Q, sets(k)));
                bad = out.checks(strcmp({out.checks.state}, 'finding'));
                if mod(k, 2) == 0                                 % the limit load asks for strength, tilts count at the rated one
                    bad = bad(ismember({bad.id}, {'yield', 'rupture'}));
                end
                tc.verifyEmpty(bad, strjoin({bad.id}, ', '));
            end
            % and the full check, with the temperatures of the finished design
            A = gbd.audit.run(res, struct('tier', 'final', 'only', {{'housing_yield', 'housing_ultimate', 'housing_fatigue', ...
                'teeth_tilted', 'mesh_tilt', 'coupling_tilt'}}));
            tc.verifyNumElements(A.rows, 6);
            bad = A.rows(ismember({A.rows.state}, {'fail', 'not_evaluated'}));
            tc.verifyEmpty(bad, strjoin({bad.id}, ', '));
        end
    end
end

function stop = noted(told, share)
told(told.Count + 1) = share; %#ok<NASGU> a handle
stop = false;
end

function [t, s, in, plate] = stageOf(code)
% The last planetary stage of a design, and the plate its pins stand in, held by the hub of a splined coupling.
q = gbd.arch.parts(designCase(code)).planetary(end);
[t, s, in] = deal(struct('N', q.N), q.ref, q.in);
plate = gbd.cad.plan.plateOf(designCase(code).R.best.prop.sh.d_o, 1);
end
