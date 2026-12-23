classdef AgbShaftTest < matlab.unittest.TestCase
    %AGBSHAFTTEST Shafts with several gears at any angle and their bearings (gbd.agb).
    %   Expected values: statics by hand, written out in the tests; the gear shaft of the
    %   reduction gearbox (gbd.arch.layout.gearShaft); the basic life of ISO 281,
    %   L10h = (C/P)^3 10^6/(60 n); and the bearing load of the generator of the earlier T700
    %   study (turboprop-from-turboshaft, calc/tests/step26_test_cases.csv, case TC47).

    properties
        in                                  % inputs of the study design
    end

    methods (TestClassSetup)
        function inputs(tc)
            tc.in = gbd.arch.baseInputs(studyRegistry().toStruct());
        end
    end

    methods (Test)

        function testTwoLoadsByHand(tc)
            % R_L = (1000 20 + 500 45)/60 = 708.333 N, R_0 = 1500 - 708.333 = 791.667 N;
            % M(20) = 791.667 0.020 = 15.8333 N·m, M(45) = 708.333 0.015 = 10.6250 N·m
            r = gbd.agb.shaftLoads(60, [force(20, 1000, 0), force(45, 500, 0)]);
            tc.verifyEqual(r.Fr, [791.666666667, 708.333333333], 'AbsTol', 1e-8);
            tc.verifyEqual(r.M_res, [15.8333333333, 10.625], 'AbsTol', 1e-9);
            tc.verifyEqual(r.M_max, 15.8333333333, 'AbsTol', 1e-9);
        end

        function testLoadsAtRightAngles(tc)
            % 1000 N in y at 20 mm and 500 N in z at 45 mm of 60 mm:
            % R_0 = (666.667, 125), R_L = (333.333, 375) N;
            % M(20) = (13.3333, 2.5), M(45) = (5, 5.625) N·m
            r = gbd.agb.shaftLoads(60, [force(20, 1000, 0), force(45, 0, 500)]);
            tc.verifyEqual(r.R, [2000 / 3, 125; 1000 / 3, 375], 'AbsTol', 1e-9);
            tc.verifyEqual(r.Fr, [hypot(2000 / 3, 125), hypot(1000 / 3, 375)], 'AbsTol', 1e-9);
            tc.verifyEqual(r.M, [40 / 3, 5; 2.5, 5.625], 'AbsTol', 1e-9);
        end

        function testAxialForceBendsTheShaft(tc)
            % 300 N towards x = L at a contact point 40 mm out in y, at 25 mm of 100 mm: the
            % couple 12 N·m loads the bearings by -120 and +120 N and steps at the gear
            % from 120 0.025 = 3 N·m to 120 0.075 = 9 N·m on its other side
            f = force(25, 0, 0);
            f.Fa = 300;
            f.r = [40 0];
            r = gbd.agb.shaftLoads(100, f);
            tc.verifyEqual(r.R, [120 0; -120 0], 'AbsTol', 1e-9);
            tc.verifyEqual(r.M_max, 9, 'AbsTol', 1e-9);
            tc.verifyEqual(r.Fa, 300);
        end

        function testReactionsBalance(tc)
            % forces and moments about a point of their own, for loads at any angle
            rng = RandStream('mt19937ar', 'Seed', 0);
            for k = 1:20
                L = 60 + 60 * rand(rng);
                F = repmat(force(1, 0, 0), 1, 3);
                for j = 1:3
                    F(j) = force(L * (0.1 + 0.8 * rand(rng)), 2000 * rand(rng) - 1000, 2000 * rand(rng) - 1000);
                    F(j).Fa = 500 * rand(rng) - 250;
                    F(j).r = 80 * rand(rng, 1, 2) - 40;
                end
                r = gbd.agb.shaftLoads(L, F);
                tc.verifyEqual(sum(r.R, 1), [sum([F.Fy]), sum([F.Fz])], 'AbsTol', 1e-8);
                place = 0.37 * L;
                own = [0 0];
                for f = F
                    own = own + (f.x - place) * [f.Fy, f.Fz] - f.Fa * f.r;
                end
                tc.verifyEqual(-place * r.R(1, :) + (L - place) * r.R(2, :), own, 'AbsTol', 1e-6);
            end
        end

        function testLoadBesideTheBearings(tc)
            tc.verifyError(@() gbd.agb.shaftLoads(60, force(70, 1, 0)), 'gbd:agb:span');
        end

        function testOneLoadIsTheOldShaft(tc)
            % the gear of the study's input shaft: gearShaft takes the axial couple in the
            % plane of the separating force, on the side that adds to it
            s1 = size_stage1(31, 112, tc.in);
            [r, g] = deal(s1.r, s1.g);
            L = s1.b + tc.in.span1_extra;
            m = rgb_mass('pinion', tc.in, g.d1, s1.b);
            old = gbd.arch.layout.gearShaft(struct('x', L / 2, 'F1', r.Ft, 'F2', r.Fr, 'C1', 0, ...
                'C2', r.Fa * g.d1 / 2 / 1000), r.Fa, tc.in.T_PT, tc.in.n_PT, L, struct('x', L / 2, 'm', m), tc.in);
            f = struct('x', L / 2, 'Fy', r.Ft, 'Fz', r.Fr, 'Fa', r.Fa, 'r', [0 -g.d1 / 2]);
            new = gbd.agb.shaft(struct('L', L, 'F', f, 'discs', struct('x', L / 2, 'm', m), 'd_min', 20), ...
                tc.in.T_PT, tc.in.n_PT, tc.in);
            tc.verifyEqual([new.M, max(new.Fr), new.F_a, new.n, new.n_cr], ...
                [old.M, old.R, old.F_a, old.n, old.n_cr], 'RelTol', 1e-12);
            tc.verifyEqual(new.ncr_ok, old.ncr_ok);
            for name = reshape(fieldnames(old.sh), 1, [])
                tc.verifyEqual(double(new.sh.(name{1})), double(old.sh.(name{1})), 'RelTol', 1e-12, name{1});
            end
        end

        function testSmallestDiameterThatHolds(tc)
            in = tc.in;
            found = [];
            for T = [0.5 2 4 7 12 40 150 400]
                l = oneGear(60, 20 * T, 0.2);
                s = gbd.agb.shaft(l, T, 5000, in);
                M = 20 * T * 15 / 1000;     % F L/4
                own = [10 12 15 17 20:5:200];
                for d = own
                    c = shaft_check(d, 0.6 * d, T, M, 0, 1.375 * T, 1.375 * M, 0, in);
                    if c.ok
                        break
                    end
                end
                tc.verifyEqual(s.sh.d_o, d, sprintf('%g N·m', T));
                found(end + 1) = d; %#ok<AGROW>
            end
            tc.verifyLessThan(min(found), 20);
            tc.verifyGreaterThan(max(found), 20);
            l = oneGear(60, 10, 0.2);
            for d = [12.4 15; 17.5 20; 20 20; 20.1 25; 33 35].'
                l.d_min = d(1);
                tc.verifyEqual(gbd.agb.shaft(l, 0.5, 5000, in).sh.d_o, d(2));
            end
            [s, top] = gbd.agb.shaft(oneGear(60, 10, 0.2), 1e6, 5000, in);
            tc.verifyEmpty(s);
            tc.verifyEqual(top.d_o, 200);
            tc.verifyFalse(top.ok);
        end

        function testShaftHoldsWhenTheNeckBreaks(tc)
            % the static loads are those at the highest breaking torque of the neck
            k = gbd.agb.neck(46.89, 209);
            l = oneGear(60, 1500, 0.8);
            l.F_lim = l.F;
            l.F_lim.Fy = 1500 * k.T_hi / 46.89;
            s = gbd.agb.shaft(l, [46.89, k.T_hi], 12000, tc.in);
            tc.verifyEqual([s.T_lim, s.M_lim], [k.T_hi, l.F_lim.Fy * 60 / 4000], 'RelTol', 1e-12);
            [d, D] = deal(s.sh.d_i, s.sh.d_o);
            W = pi / 32 * (D^4 - d^4) / D;
            stress = hypot(s.M_lim * 1e3 / W, sqrt(3) * s.T_lim * 1e3 / (2 * W));
            tc.verifyLessThanOrEqual(1.5 * stress, 1240);
            tc.verifyLessThanOrEqual(stress, 1100);
            tc.verifyEqual(s.Fr0, [1 1] * l.F_lim.Fy / 2, 'RelTol', 1e-12);
        end

        function testCriticalSpeedByHand(tc)
            % two discs: k = 3 E I L/(x^2 (L - x)^2) at each, the shaft's own first mode, and
            % 1/w^2 the sum of theirs
            in = tc.in;
            l = oneGear(80, 200, 0.5);
            l.F(2) = force(60, 100, 0);
            l.discs = struct('x', {40, 60}, 'm', {0.5, 0.3});
            s = gbd.agb.shaft(l, 5, 8000, in);
            [D, d] = deal(s.sh.d_o / 1000, s.sh.d_i / 1000);
            EI = 205e9 * pi / 64 * (D^4 - d^4);
            k = @(x) 3 * EI * 0.08 / (x^2 * (0.08 - x)^2);
            mu = 7850 * pi / 4 * (D^2 - d^2);
            w2 = 0.5 / k(0.04) + 0.3 / k(0.06) + mu * 0.08^4 / (pi^4 * EI);
            tc.verifyEqual(s.n_cr, 30 / pi / sqrt(w2), 'RelTol', 1e-9);
        end

        function testLifeByHand(tc)
            % (14800/696.021)^3 10^6/(60 12023) = 13327.7 h
            R = struct('Fr', [696.021 696.021], 'Fr0', [3000 3000], 'Fa', 0, 'Fa0', 0);
            b = gbd.agb.bearings(R, 12023, 25, tc.in);
            tc.verifyTrue(b.ok);
            ball = b.brg(strcmp({b.brg.type}, 'deep_groove'));
            tc.verifyEqual(ball(1).designation, '6205');
            tc.verifyEqual(ball(1).L10h, 13327.7, 'AbsTol', 0.05);
            tc.verifyEqual(ball(1).s0, 7800 / 3000, 'RelTol', 1e-12);
            tc.verifyEqual(b.mass, sum([b.brg.mass]), 'RelTol', 1e-12);
            tc.verifyEqual(b.L_ref_h, 35000);
        end

        function testAxialLoadByHand(tc)
            % the ball bearing is a 6303: f0 Fa/C0 = 12 300/6550 = 0.550, Y between the rows of
            % the factor table, P = 0.56 500 + Y 300, about 827 N
            R = struct('Fr', [500 900], 'Fr0', [500 900], 'Fa', 300, 'Fa0', 300);
            b = gbd.agb.bearings(R, 6000, 17, tc.in);
            a = b.brg(1);
            tc.verifyTrue(a.locating && ~b.brg(2).locating);
            tc.verifyEqual([a.Fr, a.Fa, b.brg(2).Fr, b.brg(2).Fa], [500 300 900 0]);
            t = gbd.calc.bearing.catalog();
            t = t(t.designation == string(a.designation), :);
            xy = gbd.calc.bearing.factors().xy;
            P = 0.56 * 500 + interp1(xy.f0FaC0, xy.Y, t.f0 * 300 / t.C0) * 300;
            tc.verifyEqual(a.designation, '6303');
            tc.verifyEqual(P, 827, 'AbsTol', 1);
            tc.verifyEqual(a.P, P, 'RelTol', 1e-12);
            tc.verifyEqual(a.L10h, (t.C / P)^3 * 1e6 / (60 * 6000), 'RelTol', 1e-12);
            tc.verifyGreaterThanOrEqual(a.L10h, 12000);
        end

        function testLightShaftGetsBallBearings(tc)
            % 60 N on a roller bearing of 32.5 kN is 0.002 of its rating, 1500 N is 0.046
            light = struct('Fr', [40 60], 'Fr0', [100 150], 'Fa', 0, 'Fa0', 0);
            b = gbd.agb.bearings(light, 8000, 25, tc.in);
            tc.verifyEqual(b.pair, 'ball_ball');
            tc.verifyEqual({b.brg.type}, {'deep_groove', 'deep_groove'});
            heavy = struct('Fr', [400 1500], 'Fr0', [800 3000], 'Fa', 0, 'Fa0', 0);
            b = gbd.agb.bearings(heavy, 4000, 25, tc.in);
            tc.verifyEqual(b.pair, 'roller_ball');
            tc.verifyEqual({b.brg.type}, {'deep_groove', 'cyl_roller'});
            tc.verifyGreaterThanOrEqual(b.brg(2).PC, 0.02);
            % the roller goes to the heavier end, whichever it is
            heavy.Fr = fliplr(heavy.Fr);
            heavy.Fr0 = fliplr(heavy.Fr0);
            b = gbd.agb.bearings(heavy, 4000, 25, tc.in);
            tc.verifyEqual({b.brg.type}, {'cyl_roller', 'deep_groove'});
        end

        function testLightestBearingThatPasses(tc)
            % a search of its own over the catalogue
            T = gbd.calc.bearing.catalog();
            for d = [10 12 15 17 20 25 30]
                for F = [50 200 500 1000]
                    R = struct('Fr', [F F], 'Fr0', [F F], 'Fa', 0, 'Fa0', 0);
                    b = gbd.agb.bearings(R, 5000, d, tc.in);
                    t = T(T.type == "deep_groove" & T.d == d, :);
                    t = t((t.C / F).^3 * 1e6 / (60 * 5000) >= 12000 & t.C0 / F >= 2 & t.n_lim >= 5500, :);
                    tc.verifyEqual(b.ok, ~isempty(t), sprintf('%d mm, %g N', d, F));
                    if b.ok
                        [~, k] = min(t.mass);
                        ball = b.brg([b.brg.locating]);
                        tc.verifyEqual(ball.designation, char(t.designation(k)));
                    end
                end
            end
        end

        function testOlderSelectionsAreUnchanged(tc)
            % the small bores change no choice for a shaft of 20 mm or more: the bearing
            % calculator's list of the bearings that pass and the nearest one, for every bore,
            % type and three loads, and for the bearings of the study design
            T = gbd.calc.bearing.catalog();
            tc.assertTrue(any(T.d < 20));
            old = T(T.d >= 20, :);
            F = gbd.calc.bearing.factors();
            in = tc.in;
            L = struct('n', 6000, 'kos', 1.1, 'L10req', in.L10_req, 's0min', in.s0_min, 'a1', 1, 'ec', NaN, 'nu', 12);
            seen = 0;
            for type = unique(old.type).'
                for d = unique(old.d(old.type == type)).'
                    for load = [200 3000 40000]
                        [L.Fr0, L.Fa0] = deal(load, load / 10);
                        L.spectrum = [1, load, 0];
                        req = struct('type', char(type), 'd', d, 'Dmax', [], 'Bmax', [], 'cleanliness', 'normal');
                        same(tc, L, req, T, old, F);
                        seen = seen + 1;
                    end
                end
            end
            tc.verifyGreaterThan(seen, 150);
            P = gbd.arch.parts(designCase('M1'));
            for b = P.bearings
                L.n = b.n;
                L.spectrum = b.F;
                [L.Fr0, L.Fa0, type] = deal(b.P0, 0, 'cyl_roller');
                if strcmp(b.type, 'QJ')
                    [L.Fr0, L.Fa0, type] = deal(0, b.P0, 'four_point');
                end
                same(tc, L, struct('type', type, 'd', b.d, 'Dmax', [], 'Bmax', [], 'cleanliness', 'normal'), T, old, F);
            end
        end

        function testNoBearingFitsIsAFinding(tc)
            R = struct('Fr', [9000 9000], 'Fr0', [100 100], 'Fa', 0, 'Fa0', 0);
            b = gbd.agb.bearings(R, 8000, 17, tc.in);
            tc.verifyFalse(b.ok);
            tc.verifyEmpty(b.brg);
            tc.verifyTrue(isnan(b.mass));
            tc.verifyEqual({b.findings.code}, {'bearing_life'});
            tc.verifySubstring(b.findings.msg_tr, '6303');
            tc.verifySubstring(b.findings.msg_tr, '12.000 saat');
            tc.verifySubstring(b.findings.msg_en, '12,000 hours');
            R = struct('Fr', [10 10], 'Fr0', [9000 9000], 'Fa', 0, 'Fa0', 0);
            tc.verifyEqual({gbd.agb.bearings(R, 8000, 17, tc.in).findings.code}, {'bearing_static'});
            R.Fr0 = [10 10];
            tc.verifyEqual({gbd.agb.bearings(R, 95000, 20, tc.in).findings.code}, {'bearing_dn'});
            b = gbd.agb.bearings(R, 8000, 22, tc.in);
            tc.verifyEqual({b.findings.code}, {'bearing_bore'});
            tc.verifySubstring(b.findings.action_en, '25 mm');
            b = gbd.agb.bearings(R, 20000, 25, tc.in);   % 22000 rpm, above 18000 of a 6205
            tc.verifyTrue(b.ok);
            tc.verifyEqual({b.findings.code, b.findings.severity}, {'bearing_fast', 'info'});
        end

        function testCageOfAFastBearing(tc)
            % above the catalogue speed the cage decides: the plainest one that stands it is named,
            % and a deep groove ball bearing ends at 2 million mm·rpm whatever the design allows
            R = struct('Fr', [10 10], 'Fr0', [10 10], 'Fa', 0, 'Fa0', 0);
            in = tc.in;
            [in.DN_max, os] = deal(3e6, 1.1);
            for want = {8000, ''; 20000, 'brass'; 50000, 'bronze'; 65000, 'steel'}.'
                b = gbd.agb.bearings(R, want{1}, 25, in);
                tc.assertTrue(b.ok, num2str(want{1}));
                tc.verifyEqual({b.brg.order}, want([2 2]).', num2str(want{1}));
            end
            tc.verifySubstring(b.findings.action_en, 'silver-plated steel');
            b = gbd.agb.bearings(R, 2.02e6 / 25 / os, 25, in);
            tc.verifyEqual({b.findings.code}, {'bearing_dn'});
            tc.verifySubstring(b.findings.msg_en, '2,000,000');
        end

        function testFastEnoughForTheSearch(tc)
            l = oneGear(60, 900, 0.5);
            gbd.agb.bearings(gbd.agb.shaft(l, 30, 6000, tc.in), 6000, 25, tc.in);
            t = tic;
            for k = 1:20
                s = gbd.agb.shaft(l, 30 + k, 6000, tc.in);
                gbd.agb.bearings(s, 6000, s.sh.d_o, tc.in);
            end
            tc.verifyLessThan(toc(t), 1);
        end
    end
end

function f = force(x, Fy, Fz)
f = struct('x', x, 'Fy', Fy, 'Fz', Fz, 'Fa', 0, 'r', [0 0]);
end

function l = oneGear(L, F, m)
l = struct('L', L, 'F', force(L / 2, F, 0), 'discs', struct('x', L / 2, 'm', m));
end

function same(tc, L, req, T, old, F)
% The selection with the whole catalogue T and with the bores from 20 mm on alone.
[a, i] = gbd.calc.bearing.select(L, req, T, F);
[b, j] = gbd.calc.bearing.select(L, req, old, F);
name = sprintf('%s, %g mm', req.type, req.d);
tc.verifyEqual({a([a.pass]).designation}, {b([b.pass]).designation}, name);
tc.verifyEqual(isempty(i), isempty(j), name);
if ~isempty(i)
    tc.verifyEqual(a(i).designation, b(j).designation, name);
end
end
