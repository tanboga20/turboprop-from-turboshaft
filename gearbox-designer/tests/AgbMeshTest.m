classdef AgbMeshTest < matlab.unittest.TestCase
    %AGBMESHTEST The gears of the accessory train, their shear necks and quills (gbd.agb).
    %   Expected values: the earlier T700 study (turboprop-from-turboshaft,
    %   calc/tests/step14_test_cases.csv, case TC14, and step26_test_cases.csv, case TC46),
    %   and hand calculations written out in the tests. The ratings are checked against the
    %   legacy iso6336_lite, the widths against a plain search in steps of 1 mm.

    properties
        in                                  % inputs of the study design
    end

    methods (TestClassSetup)
        function inputs(tc)
            tc.in = gbd.arch.baseInputs(studyRegistry().toStruct());
        end
    end

    methods (Test)

        function testGeneratorGearOfTheEarlierProject(tc)
            load = struct('T', 41.8, 'T_over', 46.89, 'T_static', 187.56, 'n', 22000 * 31 / 57);
            [s, why] = gbd.agb.mesh(57, 110, 2, 15, load, tc.in, struct('x', [0 0], 'b_min', 10));
            tc.verifyEmpty(why);
            tc.verifyEqual(s.b, 10);
            tc.verifyEqual(s.root, 'design');
            tc.verifyEqual([s.r.S_H, s.rf.S_H], [2.4417, 1.99364], 'RelTol', 5e-6);
            % the study takes K_Fbeta at b/h = 10/4.5; gearpair.rate at b/h of at least 3, the
            % bound of ISO 6336-1, which lowers S_F by 1.2 %
            N = @(q) q^2 / (1 + q + q^2);
            k = 1.15^(N(10 / 4.5) - N(3));
            tc.verifyEqual(min(s.r.S_F1, s.r.S_F2), 5.59986 * k, 'RelTol', 5e-6);
            tc.verifyEqual(min(s.rs.S_F1, s.rs.S_F2), 4.11755 * k, 'RelTol', 5e-6);
            tc.verifyEqual(s.T, [46.89, 70.335, 187.56], 'AbsTol', 1e-12);
        end

        function testGovernorGearOfTheEarlierProject(tc)
            u = 28 / 40;
            load = struct('T', 1.13 * u, 'T_over', [], 'T_static', 20.3909 * u, 'n', 11964.9);
            s = gbd.agb.mesh(28, 40, 1.5, 0, load, tc.in, struct('x', [0 0]));
            tc.verifyEqual(s.b, 6);
            tc.verifyEqual(s.rs.S_H, 1.98847, 'RelTol', 5e-6);
        end

        function testTorquesThatAreNotKnown(tc)
            load = struct('T', 10, 'T_over', NaN, 'T_static', [], 'n', 5000);
            s = gbd.agb.mesh(30, 50, 2, 0, load, tc.in);
            tc.verifyEqual(s.T, [10 15 50]);
        end

        function testNarrowestWidth(tc)
            % the halving finds the width of a search in steps of 1 mm, rated by iso6336_lite
            in = tc.in;
            fs = in.f;
            [fs.ZNT, fs.YNT] = deal(in.ZNT_static, in.YNT_static);
            widths = [];
            for T = [5 40 90 150 200 260 400]
                for z = [21 34; 57 110; 80 24].'
                    for beta = [0 15]
                        load = struct('T', T, 'T_over', 1.2 * T, 'T_static', 4 * T, 'n', 6000);
                        [s, why] = gbd.agb.mesh(z(1), z(2), 2.5, beta, load, in, struct('x', [0 0]));
                        d = min(z) * 2.5 / cosd(beta);
                        b = 6;
                        while b <= 0.8 * d && ~carries(b)
                            b = b + 1;
                        end
                        name = sprintf('T %g, z %d/%d, beta %g', T, z, beta);
                        if b > 0.8 * d
                            tc.verifyEmpty(s, name);
                            tc.verifyEqual(why.code, 'strength', name);
                            tc.verifyLessThan(why.value, why.limit, name);
                        else
                            tc.verifyEqual(s.b, b, name);
                            tc.verifyGreaterThanOrEqual(s.margin, 1, name);
                            widths(end + 1) = b; %#ok<AGROW>
                        end
                    end
                end
            end
            tc.verifyGreaterThan(numel(unique(widths)), 5);

            function ok = carries(b)
                g = gear_geometry(z(1), z(2), 2.5, beta, b, false, 20);
                r = iso6336_lite(g, 1.2 * T, 6000, in.f);
                rf = iso6336_lite(g, 1.8 * T, 6000, in.f);
                rs = iso6336_lite(g, 4 * T, 6000, fs);
                % K_Fbeta: gearpair.rate takes b/h of at least 3 (ISO 6336-1)
                k = @(q) in.f.KHb ^ (nf(max(b / 5.625, 3)) - nf(b / 5.625)) * q;
                ok = r.S_H >= in.SH_min && min(r.S_F1, r.S_F2) >= k(in.SF_min) && rf.S_H >= 1 ...
                    && min(rf.S_F1, rf.S_F2) >= k(1) && rs.S_H >= 1 && min(rs.S_F1, rs.S_F2) >= k(1);
            end

            function y = nf(q)
                y = q^2 / (1 + q + q^2);
            end
        end

        function testSlidingIsBalanced(tc)
            % specific sliding at the first and last point of contact, from the distances to
            % the base tangent points; the earlier study rounded its shifts to 0.1 (21/30) and
            % 0.4 (20/73)
            load = struct('T', 2, 'T_over', [], 'T_static', [], 'n', 5000);
            shift = [];
            for z = [21 30; 20 73; 34 79; 17 60; 50 20].'
                s = gbd.agb.mesh(z(1), z(2), 2, 0, load, tc.in);
                g = s.g;
                tc.verifyEqual(s.x1 + s.x2, 0);
                tc.verifyEqual(s.root, 'iso_b');
                line = g.a * sin(g.alpha_t);
                e1 = sqrt(g.da1^2 - g.db1^2) / 2;
                e2 = sqrt(g.da2^2 - g.db2^2) / 2;
                u = z(2) / z(1);
                zeta1 = 1 - e2 / (u * (line - e2));
                zeta2 = 1 - u * e1 / (line - e1);
                tc.verifyEqual(zeta1, zeta2, 'RelTol', 0.05, sprintf('z %d/%d', z));
                shift(end + 1) = s.x1; %#ok<AGROW>
            end
            tc.verifyEqual(shift(1:2), [0.1 0.4], 'AbsTol', 0.06);
            tc.verifyLessThan(shift(5), 0);
        end

        function testShiftStopsAtAThinTip(tc)
            % 12 teeth: the balance would leave the tip thinner than 0.4 mn
            load = struct('T', 2, 'T_over', [], 'T_static', [], 'n', 5000);
            s = gbd.agb.mesh(12, 60, 2, 0, load, tc.in);
            tc.verifyGreaterThanOrEqual(s.g.s_an1, 0.8);
            tc.verifyLessThan(s.g.s_an1, 0.86);
            tc.verifyGreaterThan(s.x1, s.g.x_min1);
        end

        function testShiftMovesToTheThickerTooth(tc)
            % 45/14 teeth 60 mm apart: the balance, x1 0.03, leaves the tip of the 14 teeth
            % 0.35 mn thick; shift goes to the larger gear, although x1 is above zero, until
            % the tip has 0.4 mn: x1 0.11
            load = struct('T', 2, 'T_over', [], 'T_static', [], 'n', 3000);
            s = gbd.agb.mesh(45, 14, 2, 0, load, tc.in, struct('aw', 60));
            tc.assertNotEmpty(s);
            tc.verifyEqual(s.x1, 0.11, 'AbsTol', 1e-9);
            tc.verifyGreaterThanOrEqual([s.g.s_an1, s.g.s_an2], [0.8 0.8]);
            tc.verifyEqual(s.x1 + s.x2, s.g.xsum_aw, 'AbsTol', 1e-9);
        end

        function testShiftOfAGearWithSeveralMates(tc)
            load = struct('T', 5, 'T_over', [], 'T_static', [], 'n', 5000);
            s = gbd.agb.mesh(34, 79, 2, 0, load, tc.in, struct('x', 0.15));
            tc.verifyEqual([s.x1, s.x2], [0.15, -0.15]);
        end

        function testCentreDistance(tc)
            % the shifts add up to what the centre distance asks for: aw from inv(alpha_wt)
            load = struct('T', 5, 'T_over', [], 'T_static', [], 'n', 5000);
            s = gbd.agb.mesh(34, 79, 2, 0, load, tc.in, struct('aw', 113.4));
            inv = @(q) tan(q) - q;
            a_wt = fzero(@(q) inv(q) - inv(deg2rad(20)) - 2 * tand(20) * (s.x1 + s.x2) / 113, [0.2 0.6]);
            tc.verifyEqual(113 * cosd(20) / cos(a_wt), 113.4, 'AbsTol', 1e-9);
            [s, why] = gbd.agb.mesh(34, 79, 2, 0, load, tc.in, struct('aw', 100));
            tc.verifyEmpty(s);
            tc.verifyEqual({why.code, why.quantity}, {'geometry', 'aw'});
        end

        function testIdlerBendsBothWays(tc)
            load = struct('T', 30, 'T_over', [], 'T_static', [], 'n', 5000);
            one = struct('x', [0 0], 'b_min', 20);
            a = gbd.agb.mesh(40, 50, 2, 0, load, tc.in, one);
            one.idler = [false true];
            b = gbd.agb.mesh(40, 50, 2, 0, load, tc.in, one);
            tc.verifyEqual(b.b, a.b);
            tc.verifyEqual([b.r.S_F1, b.r.S_F2], [1, 0.7] .* [a.r.S_F1, a.r.S_F2], 'RelTol', 1e-12);
            one = struct('x', [0 0], 'b_min', 20, 'YM', [0.9375 1]);
            b = gbd.agb.mesh(40, 50, 2, 0, load, tc.in, one);
            tc.verifyEqual([b.r.S_F1, b.r.S_F2], [0.9375, 1] .* [a.r.S_F1, a.r.S_F2], 'RelTol', 1e-12);
        end

        function testNeckOfTheEarlierProject(tc)
            k = gbd.agb.neck(46.89, 5 * 41.8);
            tc.verifyEqual([k.d, k.T_lo, k.T_nom, k.T_hi, k.n_f], ...
                [10.5, 168.9867818, 188.8401232, 208.913393, 1.346507421], 'RelTol', 1e-8);
            tc.verifyEmpty(k.findings);
            tc.verifyEqual(k.T_train, 209);
            k = gbd.agb.neck(1.13, 25);
            tc.verifyEqual([k.d, k.T_lo, k.T_nom, k.T_hi, k.n_f], ...
                [5, 18.13246783, 20.39089982, 22.70022775, 6.147463728], 'RelTol', 1e-8);
        end

        function testNeckStaysBelowThePublishedStaticTorque(tc)
            % starter pad size: four times 169.48 N·m asks for 16.1 mm, whose upper end,
            % pi/16 16.12^3 (1.1 830.8)/1000 = 751.65 N·m, is above 745.7
            k = gbd.agb.neck(169.48, 745.7);
            tc.verifyEqual(k.d, 16.0, 'AbsTol', 1e-12);
            tc.verifyEqual([k.T_lo, k.T_hi], [599.10, 737.75], 'AbsTol', 0.005);
            tc.verifyGreaterThan(pi / 16 * 16.12^3 * 1.1 * 0.67 * 1240 / 1000, 745.7);
            tc.verifyEqual(gbd.agb.neck(169.48, []).d, 16.1, 'AbsTol', 1e-12);
        end

        function testSmallestNeckIsSaid(tc)
            % the governor of the study: five times 1.13 N·m is less than a 5 mm neck holds
            k = gbd.agb.neck(1.13, NaN);
            tc.verifyEqual(k.T_static, 5.65, 'AbsTol', 1e-12);
            tc.verifyEqual({k.findings.code}, {'neck_smallest'});
            tc.verifyEqual(k.findings.severity, 'info');
            tc.verifyEqual(k.T_train, k.T_hi);
        end

        function testConflictingLimitsAreAFinding(tc)
            % a neck below 170 N·m breaks from 137 N·m on, 1.5 times 100 N·m is 150
            k = gbd.agb.neck(100, 170);
            tc.verifyLessThanOrEqual(k.T_hi, 170);
            tc.verifyLessThan(k.T_lo, 150);
            tc.verifyTrue(ismember('neck_conflict', {k.findings.code}));
            tc.verifyTrue(ismember('neck_fatigue', {k.findings.code}));
            w = k.findings(strcmp({k.findings.code}, 'neck_conflict'));
            tc.verifySubstring(w.msg_en, '150');
            tc.verifySubstring(w.msg_tr, '150');
            % the static torque the finding asks for ends the conflict
            again = gbd.agb.neck(100, 1.01 * 150 * k.T_hi / k.T_lo);
            tc.verifyFalse(ismember('neck_conflict', {again.findings.code}));
            % and the one of the fatigue finding ends that one
            w = k.findings(strcmp({k.findings.code}, 'neck_fatigue'));
            asked = str2double(regexp(w.action_en, '[\d.]+', 'match', 'once'));
            again = gbd.agb.neck(100, 1.002 * asked);     % the text rounds the number
            tc.verifyGreaterThanOrEqual(again.n_f, 1);
        end

        function testNeckIsMadeForTheOverload(tc)
            % the generator of the CT7-9: 41.8 N·m without end, 46.89 N·m for minutes. The neck
            % starts at four times the larger one, as in the earlier project (10.5 mm); its
            % fatigue is counted with the torque without end
            c = agbCase('ct7_9');
            a = c.A(strcmp({c.A.kind}, 'generator'));
            tc.verifyEqual([a.T, a.T_max], [41.8044, 46.8887], 'AbsTol', 1e-3);
            tc.verifyEqual(a.q.neck.d, 10.5, 'AbsTol', 1e-12);
            tc.verifyGreaterThan(a.q.neck.n_f, 1.4);
            tc.verifyEqual(a.q.neck.T_static, 5 * a.T, 'RelTol', 1e-12);
        end

        function testStarterAndStarterGenerator(tc)
            % a starter gives its torque only while the engine starts and gets twice its largest
            % torque as static torque; a starter-generator runs on as a generator and gets five
            % times the rated one. The neck of the starter has to break below 600 N·m; its strength
            % scatters so much that it can break from 272 N·m on, at the start: that is said
            c = agbCase('ct7_9');
            a = c.acc(find([c.acc.active], 1));
            [a.kind, a.T, a.T_over, a.T_static, a.pad] = deal('starter', 100, 300, NaN, '');
            s = gbd.agb.duties(a, c.in);
            tc.verifyEqual([s.starter, s.starts], [true, true]);
            tc.verifyEqual([s.T, s.T_max, s.q.neck.T_static], [200, 300, 600], 'AbsTol', 1e-9);
            tc.verifyLessThanOrEqual(s.q.neck.T_hi, 600);
            tc.verifyTrue(ismember('neck_conflict', {s.q.neck.findings.code}));
            [a.kind, a.T, a.T_over] = deal('starter_generator', 60, 180);
            g = gbd.agb.duties(a, c.in);
            tc.verifyEqual([g.starter, g.starts], [false, true]);
            tc.verifyEqual([g.T, g.T_max, g.q.neck.T_static], [120, 180, 600], 'AbsTol', 1e-9);
            tc.verifyGreaterThan(g.q.neck.T_lo, 180);
            tc.verifyFalse(ismember('neck_conflict', {g.q.neck.findings.code}));
            % its gear carries the generator all the time and the start: teeth that bend both ways
            R = struct('host', 0, 'zd', 60, 'm', 2.5, 'at', 1, 'z', 60);
            [~, ~, x] = gbd.agb.planBound(R, c.t, g, c.in);
            tc.verifyEqual([x.Fc, x.Fst], [1600 1600], 'RelTol', 1e-12);
        end

        function testPadOfAnAccessoryWithoutOne(tc)
            % no pad carries 9000 N·m: the size of the accessory stands for it, not 80 mm
            c = agbCase('ct7_9');
            a = c.acc(find([c.acc.active], 1));
            [a.T, a.T_over, a.T_static, a.pad, a.D] = deal(9000, NaN, NaN, '', 150);
            g = gbd.agb.duties(a, c.in);
            tc.verifyEmpty(g.pad);
            tc.verifyEqual(g.D_pad, 150);
        end

        function testNeckBreaksBeforeTheTrain(tc)
            % at the highest breaking torque of the neck nothing behind it has failed: teeth
            % by a static rating of their own, the bar under the spline, the hollow shaft
            cases = {46.89, 209, 12, 2.1167, 57, 110, 2
                169.48, 745.7, 16, 2.1167, 34, 79, 3
                169.477, 497.133, 12, 1.27, 40, 60, 3
                1.13, NaN, 12, 1.27, 28, 40, 1.5
                21.241, 93.212, 12, 1.27, 30, 45, 2};
            fs = tc.in.f;
            [fs.ZNT, fs.YNT] = deal(1.6, 2.5);
            for c = cases.'
                name = sprintf('%g N·m', c{1});
                k = gbd.agb.neck(c{1}, c{2});
                q = gbd.agb.quill(k, struct('spline_z', c{3}, 'spline_m_mm', c{4}));
                load = struct('T', c{1}, 'T_over', [], 'T_static', q.neck.T_train, 'n', 4000);
                s = gbd.agb.mesh(c{5}, c{6}, c{7}, 0, load, tc.in, struct('x', [0 0]));
                tc.assertNotEmpty(s, name);
                T_hi = q.neck.T_hi;
                r = iso6336_lite(gear_geometry(c{5}, c{6}, c{7}, 0, s.b, false, 20), T_hi, 4000, fs);
                tc.verifyGreaterThanOrEqual(min([r.S_H, r.S_F1, r.S_F2]), 1, name);
                % the same bar: the torque goes with the cube of the diameter
                D_ie = c{4} * (c{3} - 1.5);
                tc.verifyGreaterThan(D_ie, (q.neck.d + 0.02) * 1.25^(1 / 3) - 1e-9, name);
                D_ei = c{4} * (c{3} + 1.5);
                tau = 16e3 * T_hi * q.d_hub / (pi * (q.d_hub^4 - D_ei^4));
                tc.verifyLessThanOrEqual(tau, 0.9 * 1100 / sqrt(3) * (1 + 1e-9), name);   % a weak lot
            end
        end

        function testQuillByHand(tc)
            % 12 teeth of m 1.27: D 15.24, D_ie 13.335, h_w 1.27 mm. At 100 N·m
            % F_t = 13123.4 N and p = F_t/(12 1.27 0.75 L) = 1148.15/L: L = 10 mm for 120 MPa
            k = gbd.agb.neck(100, 497.133);
            q = gbd.agb.quill(k, struct('spline_z', 12, 'spline_m_mm', 1.27));
            tc.verifyEqual([q.spline.D, q.spline.D_ie], [15.24, 13.335], 'AbsTol', 1e-12);
            tc.verifyEqual(q.spline.L, 10);
            tc.verifyEqual(q.p, 2e5 / 15.24 / (12 * 1.27 * 0.75 * 10), 'RelTol', 1e-12);
            tc.verifyEqual(q.p_hi, q.p * q.neck.T_hi / 100, 'RelTol', 1e-12);
            tc.verifyEqual(q.tau_hi, q.p_hi * 1.27 / (pi * 1.27 / 2), 'RelTol', 1e-12);
            % the neck may be 13.335/1.25^(1/3) - 0.02 = 12.359 mm at the most
            tc.verifyEqual(q.neck.d, 12.3, 'AbsTol', 1e-12);
            tc.verifyEqual(k.d, 13.5, 'AbsTol', 1e-12);
            tc.verifyTrue(ismember('spline_sets_neck', {q.findings.code}));
            tc.verifyEqual(q.d_body, 13.335, 'AbsTol', 1e-12);
        end

        function testHubHoldsWithAWeakLot(tc)
            % 16 teeth of m 1.25, a neck that breaks at 800 N·m at the most: over D_ei 21.875
            % the shear 16 T d/(pi (d^4 - D_ei^4)) is 0.9 1100/sqrt(3) MPa at 25.293 mm (at
            % 24.977 mm with the nominal yield strength)
            k = gbd.agb.neck(150, 900);
            k.T_hi = 800;
            q = gbd.agb.quill(k, struct('spline_z', 16, 'spline_m_mm', 1.25));
            tc.verifyEqual(q.neck.d, k.d);
            tc.verifyEqual(q.d_hub, 25.2932, 'AbsTol', 5e-4);
        end

        function testQuillConstantsAreThoseOfTheCalculator(tc)
            d = gbd.calc.defaults(gbd.calc.shafthub.spec());
            m = gbd.agb.quillSteel();
            tc.verifyEqual([m.p_all, m.K_phi, m.sy], [d.pall_MPa, d.Kphi, d.Re_MPa]);
            tc.verifyEqual([m.su, m.sy], [tc.in.shaft_su, tc.in.shaft_sy]);
        end

        function testSplineThatIsNotKnown(tc)
            k = gbd.agb.neck(46.89, 209);
            for pad = {[], struct('spline_z', NaN, 'spline_m_mm', NaN)}
                q = gbd.agb.quill(k, pad{1});
                tc.verifyEqual({q.findings.code}, {'spline_unknown'});
                tc.verifyEqual(q.neck, k);
                tc.verifyEqual(q.d_body, 14.7, 'AbsTol', 1e-12);
                tc.verifyTrue(all(isnan([q.p, q.p_hi, q.tau_hi, q.d_hub])));
            end
        end

        function testSplineWeakerThanTheSmallestNeck(tc)
            % 8 teeth of m 0.7: D_ie 4.55 mm, thinner than a 5 mm neck
            q = gbd.agb.quill(gbd.agb.neck(1, 20), struct('spline_z', 8, 'spline_m_mm', 0.7));
            tc.verifyTrue(ismember('spline_weaker', {q.findings.code}));
        end

        function testSecondFlank(tc)
            tc.verifyEqual(gbd.agb.secondFlank(-0.2, 2), 0.9375, 'AbsTol', 1e-12);
            tc.verifyEqual(gbd.agb.secondFlank([0 -1.2], [2 2]), [1, 1 / 1.4], 'AbsTol', 1e-12);
        end

        function testNoWidthSaysWhy(tc)
            % the reading is a safety of its load case at the widest pair, 0.8 30 = 24 mm: the
            % flanks give way first at 60 N·m, the roots at 500 N·m
            g = gear_geometry(20, 30, 1.5, 0, 24, false, 20);
            for c = {60, 'S_H'; 500, 'S_F'}.'
                load = struct('T', c{1}, 'T_over', [], 'T_static', [], 'n', 3000);
                [s, why] = gbd.agb.mesh(20, 30, 1.5, 0, load, tc.in, struct('x', [0 0]));
                tc.verifyEmpty(s);
                tc.verifyEqual({why.code, why.quantity, why.b}, {'strength', c{2}, 24});
                f = tc.in.f;
                if why.load_case == 3
                    [f.ZNT, f.YNT] = deal(1.6, 2.5);
                end
                factors = [1 1.5 5];
                r = iso6336_lite(g, c{1} * factors(why.load_case), 3000, f);
                r.S_F = min(r.S_F1, r.S_F2);
                tc.verifyEqual(why.value, r.(c{2}), 'RelTol', 1e-9);
                tc.verifyLessThan(why.value, why.limit);
                w = gbd.agb.meshFinding(why);
                tc.verifySubstring(w.msg_en, '24 mm');
                tc.verifySubstring(w.msg_tr, '24 mm');
            end
        end

        function testPitchLineSpeed(tc)
            load = struct('T', 50, 'T_over', [], 'T_static', [], 'n', 13820);
            s = gbd.agb.mesh(34, 60, 3, 0, load, tc.in);
            tc.verifyEqual(s.v, 73.81, 'AbsTol', 0.005);
            load.n = 13820 * 1.4;
            [s, why] = gbd.agb.mesh(34, 60, 3, 0, load, tc.in);
            tc.verifyEmpty(s);
            tc.verifyEqual({why.code, why.limit}, {'speed', 100});
            tc.verifySubstring(gbd.agb.meshFinding(why).msg_en, '103 m/s');
            tc.verifyNotEmpty(gbd.agb.mesh(34, 60, 3, 15, load, tc.in));   % helical: 200 m/s
        end

        function testPairsThatCannotRun(tc)
            load = struct('T', 1, 'T_over', [], 'T_static', [], 'n', 1000);
            [~, why] = gbd.agb.mesh(12, 40, 2, 0, load, tc.in, struct('x', [0 0]));
            tc.verifyEqual(why.quantity, 'undercut');
            [~, why] = gbd.agb.mesh(12, 40, 2, 0, load, tc.in, struct('x', [0.9 -0.9]));
            tc.verifyEqual(why.quantity, 'tip');
        end

        function testTextsInBothLanguages(tc)
            % every text of a finding is filled in both languages
            T = readtable(fullfile(fileparts(which('gbd_setup')), 'data', 'strings', 'agbtrain.csv'), ...
                'Delimiter', ';', 'TextType', 'char', 'Encoding', 'UTF-8');
            tc.verifyEqual(cellfun(@(s) count(s, '%s'), T.tr), cellfun(@(s) count(s, '%s'), T.en));
            whys = struct('code', {'speed', 'geometry', 'geometry', 'geometry', 'geometry', 'strength'}, ...
                'quantity', {'v', 'aw', 'eps_alpha', 'undercut', 'tip', 'S_F'}, 'value', 0.91, 'limit', 1, ...
                'load_case', {0 0 0 0 0 2}, 'b', 20);
            for y = whys
                w = gbd.agb.meshFinding(y);
                for t = {w.msg_tr, w.msg_en, w.action_tr, w.action_en}
                    tc.verifyFalse(contains(t{1}, '%') || contains(t{1}, 'NaN') || contains(t{1}, '_'), t{1});
                    tc.verifyTrue(endsWith(t{1}, '.'), t{1});
                end
            end
        end

        function testFastEnoughForTheSearch(tc)
            load = struct('T', 60, 'T_over', [], 'T_static', [], 'n', 5000);
            gbd.agb.mesh(30, 50, 2, 0, load, tc.in);
            t = tic;
            for z = 40:139
                gbd.agb.mesh(30, z, 2, 0, load, tc.in);
            end
            tc.verifyLessThan(toc(t), 1);   % 100 pairs
        end
    end
end
