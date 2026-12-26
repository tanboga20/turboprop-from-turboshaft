classdef EstimateTest < matlab.unittest.TestCase
    %ESTIMATETEST Thrust, 1P moment and inertia of a propeller estimated from its own data.
    methods (Test)
        function testStaticThrust(tc)
            tc.verifyEqual(gbd.phys.discThrust(895e3, 2.67, 0, 1.225), 22231.8, 'RelTol', 1e-5);
            tc.verifyEqual(gbd.phys.discThrust(559.3e3, 2.362, 0, 1.225), 14975.1, 'RelTol', 1e-5);
        end

        function testThrustInFlight(tc)
            F = gbd.phys.discThrust(895e3, 2.67, 125, 0.66);
            tc.verifyEqual(F, 6782.6, 'RelTol', 1e-5);
            % the thrust put back into P = F V/2 (sqrt(F/(rho V² A/2) + 1) + 1)
            A = pi * 2.67^2 / 4;
            P = F * 125 / 2 * (sqrt(F / (0.66 * 125^2 * A / 2) + 1) + 1);
            tc.verifyEqual(P, 895e3, 'RelTol', 1e-10);
        end

        function testStaticIsTheLimitOfFlight(tc)
            at = @(V) gbd.phys.discThrust(895e3, 2.67, V, 1.225);
            tc.verifyEqual(at(1e-3), at(0), 'RelTol', 1e-4);
            tc.verifyGreaterThan(at(0), at(1e-3));
            V = 0:20:200;
            F = at(V);
            tc.verifySize(F, size(V));
            tc.verifyTrue(all(diff(F) < 0));
            tc.verifyEqual(F(4), at(60));
            tc.verifyEqual(gbd.phys.discThrust(0, 2.67, [0 80], 1.225), [0 0]);
        end

        function testThrustIsAbovePublishedThrusts(tc)
            % SR-7L propeller, 2.743 m: 33 649 N at 4474 kW, Mach 0.2, sea level; 6490 N at
            % 1906 kW, Mach 0.8, 35 000 ft (NASA CR-174790, PDF p. 22)
            a0 = gbd.phys.isa(0);
            [a, ~, rho] = gbd.phys.isa(35000 * 0.3048);
            r = [gbd.phys.discThrust(4474e3, 2.743, 0.2 * a0, 1.225) / 33649, ...
                gbd.phys.discThrust(1906e3, 2.743, 0.8 * a, rho) / 6490];
            tc.verifyEqual(r, [1.34 1.20], 'AbsTol', 0.01);
        end

        function testMomentOfASmallPropeller(tc)
            % computed apart from the app with 4000 steps along the blade
            [M, d] = gbd.phys.onePMoment(tc.small());
            tc.verifyEqual(M, 926.74, 'RelTol', 1e-4);
            tc.verifyEqual(d.Y_N, 723.99, 'RelTol', 1e-4);
            tc.verifyEqual(d.S_side, 0.338127, 'RelTol', 1e-4);
            tc.verifyEqual(d.Vdisc, 88.3572, 'RelTol', 1e-5);
            tc.verifyEqual(d.alpha_deg, 5.45553, 'RelTol', 1e-5);
            tc.verifyTrue(d.inRange);
        end

        function testDerivativesOfAPublishedEvaluation(tc)
            % NASA TN D-659, PDF p. 36, 37 (fig. 4, 5): the same equations evaluated for a
            % windmilling propeller of 13.5 ft with 4 blades of 1.458 ft, moment and force
            % per q A D and q A, read off at V/(n D) = 1.8, 2.6 and 4.2
            J = [1.8 2.6 4.2];
            published = [0.119 0.101 0.080; 0.385 0.465 0.550];
            for k = 1:3
                o = struct('P_W', 0, 'D_m', 4.115, 'B', 4, 'chord_m', 0.4444, ...
                    'n_rpm', 1020, 'V_ms', J(k) * 17 * 4.115, 'rho', 0.771, ...
                    'm_kg', 40000, 'S_m2', 120.8, 'b_m', 30.18);
                [M, d] = gbd.phys.onePMoment(o);
                F = d.alpha_deg * pi / 180 * o.rho * o.V_ms^2 / 2 * pi * o.D_m^2 / 4;
                tc.verifyEqual([M / o.D_m; d.Y_N] / F, published(:, k), 'RelTol', 0.07);
            end
        end

        function testMomentOfTheSr7l(tc)
            % shaft moment 8645 N·m at the excitation factor 4.5 = alpha[°] (V[kt]/348)²,
            % 4474 kW, 1698 rpm, Mach 0.2, sea level; activity factor 227.3 (NASA CR-174786,
            % PDF p. 15; CR-174790, PDF p. 22)
            o = struct('P_W', 4474e3, 'D_m', 2.743, 'B', 8, 'n_rpm', 1698, ...
                'chord_m', 227.3 / 1562.5 * 2.743, 'V_ms', 0.2 * gbd.phys.isa(0), ...
                'rho', 1.225, 'S_m2', 100, 'b_m', sqrt(1000), 'm_kg', NaN);
            alpha_q = 4.5 * 409 * 47.88 * pi / 180;          % 409 °·lb/ft² per unit [Pa]
            o.m_kg = alpha_q * o.S_m2 * 2 * pi / 1.2 / 9.81;
            M = gbd.phys.onePMoment(o);
            tc.verifyEqual(M / 8645, 1.04, 'AbsTol', 0.01);
        end

        function testMomentOfTheT56Family(tc)
            % prop shaft moment of the T56/501-D22A gearbox (NASA TM-87014, PDF p. 20) in
            % climb, cruise and descent, on the Electra at 113 000 lb: 215, 262 and 239 kt
            % indicated, cruise at 17 317 ft (NASA TM SX-523, PDF p. 7, 13, 27), climb and
            % descent taken at half of it; chord 0.1085 D (NASA TN D-1806, PDF p. 37). The
            % second way, by the activity factor, lies higher
            published = [5875 5197 3728];
            P = [2461 1516 945] * 1e3;
            kt = [215 262 239];
            h = 17317 * 0.3048 * [0.5 1 0.5];
            o = struct('D_m', 4.115, 'B', 4, 'n_rpm', 1020.7, 'chord_m', 0.1085 * 4.115, ...
                'm_kg', 51256, 'S_m2', 120.77, 'b_m', 30.175);
            r = zeros(2, 3);
            for k = 1:3
                o.P_W = P(k);
                [o.a_ms, ~, o.rho] = gbd.phys.isa(h(k));
                o.V_ms = kt(k) * 0.514444 * sqrt(1.225 / o.rho);
                [M, d] = gbd.phys.onePMoment(o);
                tc.verifyTrue(d.inRange);
                o.alpha_deg = d.alpha_deg;
                r(:, k) = [M; gbd.phys.onePByActivity(o)] / published(k);
            end
            tc.verifyEqual(r, [1.16 1.03 1.50; 1.35 1.41 2.00], 'AbsTol', 0.01);
        end

        function testMomentAgainstTheWindTunnel(tc)
            % yawing moment coefficient M/(rho n² D⁵) at 15°, read off the charts.
            % NASA TN D-318, propeller 1 (fig. 4 to 7, PDF p. 24-39): 3 blades, 12 ft,
            % chord 1.175 ft; NACA TN 3228 (fig. 8, PDF p. 29-32): 4 blades, 5.33 ft,
            % chord 0.071 D. J' = V cos(15°)/(n D).
            %        B  c/D       J'   C_P    C_M
            runs = [ 3  1.175/12  0.4  0.262  0.0060
                     3  1.175/12  0.8  0.222  0.0083
                     3  1.175/12  1.2  0.143  0.0108
                     3  1.175/12  1.4  0.198  0.0142
                     4  0.071     1.0  0.165  0.012
                     4  0.071     1.6  0.250  0.030
                     4  0.071     2.0  0.440  0.040];
            D = 3;                                 % any size: the coefficients have none
            n = 15;
            rho = 1.225;
            for k = 1:size(runs, 1)
                V = runs(k, 3) * n * D / cosd(15);
                o = struct('P_W', runs(k, 4) * rho * n^3 * D^5, 'D_m', D, 'B', runs(k, 1), ...
                    'chord_m', runs(k, 2) * D, 'n_rpm', 60 * n, 'V_ms', V, 'rho', rho, ...
                    'S_m2', 100, 'b_m', sqrt(1000));
                o.m_kg = sind(15) * rho * V^2 / 2 * o.S_m2 * 2 * pi / 1.2 / 9.81;
                r = gbd.phys.onePMoment(o) / (rho * n^2 * D^5) / runs(k, 5);
                tc.verifyGreaterThan(r, 1, mat2str(runs(k, :)));
                tc.verifyLessThan(r, 1.8, mat2str(runs(k, :)));
            end
        end

        function testMomentFollowsItsInputs(tc)
            o = tc.small();
            M = gbd.phys.onePMoment(o);
            heavy = setfield(o, 'm_kg', 2 * o.m_kg); %#ok<SFLD>
            [M2, d2] = gbd.phys.onePMoment(heavy);
            tc.verifyEqual(M2, 2 * M, 'RelTol', 1e-12);
            tc.verifyEqual(d2.alpha_deg, 10.9111, 'RelTol', 1e-5);
            % the same blade area on two blades: twice the mean of the pulsating moment
            two = setfield(setfield(o, 'B', 2), 'chord_m', 0.5); %#ok<SFLD>
            tc.verifyEqual(gbd.phys.onePMoment(two), 2 * M, 'RelTol', 1e-12);
            idle = setfield(o, 'P_W', 0); %#ok<SFLD>
            [M0, d0] = gbd.phys.onePMoment(idle);
            tc.verifyGreaterThan(M0, 0);
            tc.verifyLessThan(M0, M);
            tc.verifyEqual(d0.Vdisc, o.V_ms);
        end

        function testBeyondTheTheoryIsFlagged(tc)
            o = tc.small();
            o.V_ms = 40;                             % the wing needs more than 15°
            [M, d] = gbd.phys.onePMoment(o);
            tc.verifyGreaterThan(d.alpha_deg, 15);
            tc.verifyFalse(d.inRange);
            tc.verifyTrue(isfinite(M));
            o = tc.small();
            o.chord_m = 0.07;                        % blades too narrow for the power
            [M, d] = gbd.phys.onePMoment(o);
            tc.verifyLessThan(d.alpha_deg, 15);
            tc.verifyFalse(d.inRange);
            tc.verifyTrue(isfinite(M));
        end

        function testLargestMomentOfAWingMountedPropeller(tc)
            % the maker's own flow field with the upwash of the wing, body and nacelle: SR-7L
            % on an aircraft of 22 993 kg and 44.9 m², take-off climb at Mach 0.2, the largest
            % moment of its eight conditions, 347 and 142 m·kgf (NASA CR-174993, PDF p.
            % 115-117; the aspect ratio is not given, 10 taken)
            o = struct('P_W', 594.8e3 * 2.743^2, 'D_m', 2.743, 'B', 8, ...
                'chord_m', 227.3 / 1562.5 * 2.743, 'n_rpm', 244 / (pi * 2.743) * 60, ...
                'V_ms', 0.2 * gbd.phys.isa(0), 'rho', 1.225, 'm_kg', 22993, ...
                'S_m2', 44.9, 'b_m', sqrt(449));
            r = gbd.phys.onePMoment(o) / (9.81 * hypot(347, 142));
            tc.verifyEqual(r, 1.52, 'AbsTol', 0.02);
        end

        function testInertiaLiesJustAbovePublishedPropellers(tc)
            % 0.40 m D²/12, with 0.30 as the lower end
            [J, range] = gbd.phys.propInertia(61.7, 2.362);
            tc.verifyEqual(J, 11.475, 'AbsTol', 0.001);
            tc.verifyEqual(range, [0.75 1] * J, 'RelTol', 1e-12);
            % T56-A-1 design load case; propeller of NASA TN D-659 (237.3 kg·m²) with the
            % lowest and the highest mass of a propeller of its size; model propeller of
            % NASA TN D-1806 (3.18 lb, 20.25 in, 41.4 lb·in²)
            rod = gbd.phys.propInertia([453.6 429 478 3.18], [4.115 4.115 4.115 20.25]) / 0.40;
            share = [203.4 237.3 237.3 41.4] ./ rod;
            tc.verifyEqual(share, [0.32 0.39 0.35 0.38], 'AbsTol', 0.005);
            tc.verifyTrue(all(share > 0.30 & share < 0.40));
        end

        function testLimitLoadIsNeverBelowTheFlight(tc)
            % a slow propeller has a small gyroscopic moment and a large 1P moment: the limit
            % load of the shaft and of its bearings then takes the 1P moment, in the shaft a
            % carrier drives, in the one a gear drives and in the span between the bearings
            in = designCase('M1').R.in;
            tc.assertGreaterThan(in.M_gyro, in.M_1P);
            tc.verifyEqual(gbd.arch.layout.limitMoment(in), in.M_gyro);
            slow = in;
            [slow.M_gyro, slow.M_1P] = deal(in.M_1P, in.M_gyro);
            tc.verifyEqual(gbd.arch.layout.limitMoment(slow), in.M_gyro);
            slow.M_gyro = NaN;
            tc.verifyEqual(gbd.arch.layout.limitMoment(slow), NaN);
            slow.M_gyro = in.M_1P;
            none = struct('F1', 0, 'F2', 0, 'C1', 0, 'C2', 0);
            W = in.m_prop * in.g;
            [a, L] = deal(in.prop_overhang, in.prop_span);
            for p = {gbd.arch.layout.propShaft(slow), gbd.arch.layout.gearPropShaft(none, 0, 1e-12, slow)}
                tc.verifyEqual(p{1}.R_out_lim, in.nz_gyro * W * (1 + a / L) + in.M_gyro * 1e3 / L, 'RelTol', 1e-12);
                tc.verifyGreaterThan([p{1}.R_out_lim, p{1}.R_in_lim, p{1}.M_lim], [p{1}.R_out_1, p{1}.R_in_1, p{1}.M_alt]);
                tc.verifyEqual(p{1}.roller_out.C0_req, in.s0_min * p{1}.R_out_lim, 'RelTol', 1e-12);
            end
            short = in;
            short.M_1P = in.M_gyro;
            tc.verifyEqual(gbd.arch.layout.propSpan(slow), gbd.arch.layout.propSpan(short));
        end

        function testLargePropellerTakesBothMomentsAtLimitLoad(tc)
            % EASA CS-23, Amendment 4: CS 23.371(a), PDF p. 36, asks for the gyroscopic and the
            % aerodynamic loads together, and AMC 23.371(a), PDF p. 178, lets those of the
            % asymmetric flow be discounted up to a propeller of 2.74 m. So the two moments are
            % added above that diameter, and at it the larger one counts
            S = gbd.lib.studyCase();
            of = @(D) gbd.arch.baseInputs(archCase('M1', S.n_out_rpm, S.n_prop_rpm, 'D_prop_m', D));
            in = of(2.74);
            tc.verifyFalse(isfield(in, 'D_prop'));
            [M, rule] = gbd.arch.layout.limitMoment(in);
            tc.verifyEqual({M, rule}, {in.M_gyro, 'gyro'});
            in = of(2.75);
            tc.verifyEqual(in.D_prop, 2.75);
            [M, rule] = gbd.arch.layout.limitMoment(in);
            tc.verifyEqual({M, rule}, {in.M_gyro + in.M_1P, 'sum'});
            % the shaft, its bearings, the span between them and the layout of M1 take it
            W = in.m_prop * in.g;
            [a, L] = deal(in.prop_overhang, in.prop_span);
            p = gbd.arch.layout.propShaft(in);
            tc.verifyEqual(p.M_lim, in.nz_gyro * W * a / 1e3 + M, 'RelTol', 1e-12);
            tc.verifyEqual(p.R_out_lim, in.nz_gyro * W * (1 + a / L) + M * 1e3 / L, 'RelTol', 1e-12);
            alone = rmfield(in, 'D_prop');
            alone.M_gyro = M;
            tc.verifyEqual(gbd.arch.layout.propSpan(in), gbd.arch.layout.propSpan(alone));
            b = designCase('M1').R.best;
            x = gbd.arch.m1.layout(b.t, b.s1, b.s2, in);
            tc.verifyEqual(x.prop.M_lim, p.M_lim, 'RelTol', 1e-12);
            % the words and formulas of the steps
            words = @(s) gbd.arch.entries.limitMoment(s, in);
            tc.verifyEqual(words('n_z·m_p·g·a_p/1000 + M_gyro'), 'n_z·m_p·g·a_p/1000 + M_gyro + M_1P');
            tc.verifyEqual(words('1000·M_gyro/L_p'), '1000·(M_gyro + M_1P)/L_p');
            tc.verifyEqual(words('{1000} + M_{gyro}'), '{1000} + M_{gyro} + M_{1P}');
            tc.verifyEqual(gbd.arch.entries.limitMoment('M = M_gyro', rmfield(in, 'D_prop')), 'M = M_gyro');
        end

        function testManoeuvreFollowsTheCategoryOfTheAircraft(tc)
            % the rates and the load factor: CS 23.371(a)(2) up to 8,618 kg and without a mass,
            % above it those of NASA CR-180883, PDF p. 34, table 6; the choice stands above the
            % mass, and a value entered above both
            of = @(varargin) gbd.lib.gyroCase(struct(varargin{:}));
            is = @(C, c, x) tc.verifyEqual({C.category, [C.yaw, C.pitch, C.nz]}, {c, x});
            is(of(), 'cs23', [2.5 1 2.5]);
            is(of('MTOW_kg', NaN, 'aircraft_category', 'auto'), 'cs23', [2.5 1 2.5]);
            is(of('MTOW_kg', 8618), 'cs23', [2.5 1 2.5]);
            is(of('MTOW_kg', 8619), 'cs25', [1.5 1 3.2]);
            is(of('MTOW_kg', 5000, 'aircraft_category', 'cs25'), 'cs25', [1.5 1 3.2]);
            is(of('MTOW_kg', 9000, 'aircraft_category', 'cs23'), 'cs23', [2.5 1 2.5]);
            is(of('MTOW_kg', 9000, 'gyro_yaw_rads', 0, 'gyro_pitch_rads', NaN, 'gyro_nz', 4), 'cs25', [0 1 4]);
            % CS 23 for a heavier aircraft is warned of, chosen or entered; CS 25 is not
            beyond = @(varargin) gbd.lib.beyondCs23(struct('MTOW_kg', 9000, varargin{:}));
            tc.verifyTrue(beyond('aircraft_category', 'cs23'));
            tc.verifyTrue(beyond('gyro_yaw_rads', 2.5, 'gyro_pitch_rads', 1, 'gyro_nz', 2.5));
            tc.verifyFalse(beyond());
            tc.verifyFalse(beyond('aircraft_category', 'cs23', 'gyro_yaw_rads', 1));
            % the library engines: the study's own case, the rules, and the published case of
            % the T56 family, which is more severe than the rule
            want = {'study_t700', 'cs23', [2.5 1 2.5]; 'pt6a_1971', 'cs23', [2.5 1 2.5]
                    'ct7_9', 'cs25', [1.5 1 3.2]; 't56_a1', 'cs25', [0 2 6]};
            for w = want'
                reg = gbd.params.Registry();
                gbd.lib.applyExample(reg, w{1});
                S = reg.toStruct();
                is(gbd.lib.gyroCase(S), w{2}, w{3});
                tc.verifyEqual([S.gyro_yaw_use, S.gyro_pitch_use, S.gyro_nz_use], w{3}, w{1});
                tc.verifyEqual(S.M_gyro_Nm, S.prop_Ip_use * S.n_prop_rpm * pi / 30 * hypot(w{3}(1), w{3}(2)), ...
                    'RelTol', 1e-12, w{1});
                in = gbd.arch.baseInputs(S);
                tc.verifyEqual(in.nz_gyro, w{3}(3), w{1});
                tc.verifyEqual(isfield(in, 'category'), strcmp(w{2}, 'cs25'), w{1});
            end
            tc.verifyGreaterThan(hypot(0, 2), hypot(1.5, 1));
            % for CS 25 the 1P moment counts at every diameter
            S.D_prop_m = 2.5;
            [M, rule] = gbd.arch.layout.limitMoment(gbd.arch.baseInputs(S));
            tc.verifyEqual({M, rule}, {S.M_gyro_Nm + S.M_1P_use_Nm, 'sum'});
        end

        function testStepSaysWhichRuleOfTheLimitLoadApplies(tc)
            % the step of the shafts, in both languages: the larger moment and which one it
            % is, or for a propeller above 2.74 m both, with its diameter
            % (turned slower than the study's, for the Mach number of its tip)
            wide = gbd.run(archCase('M1', 20900, 1384, 'D_prop_m', 2.75));
            tc.assertTrue(wide.ok);
            for c = {designCase('M1'), 'burada jiroskopik moment kullanıldı', 'here the gyroscopic moment is used'
                     designCase('M2'), 'burada 1P momenti kullanıldı', 'here the 1P moment is used'
                     wide, 'çapı 2,75 m''dir, yani 2,74 m''den büyüktür', 'is 2.75 m, above 2.74 m'}'
                e = entryOf(c{1}.trace, 'layout.shafts');
                tc.verifySubstring(strjoin(e.guide_tr.assumptions, ' '), c{2});
                tc.verifySubstring(strjoin(e.guide_en.assumptions, ' '), c{3});
                tc.verifySubstring(e.reference_tr, 'AMC 23.371(a)');
                tc.verifySubstring(e.reference_en, 'AMC 23.371(a)');
            end
            verifyGuide(tc, c{1}.trace);
            tc.verifySubstring(e.formula_tex, '{1000} + M_{gyro} + M_{1P}');
            b = entryOf(c{1}.trace, 'layout.bearings');
            tc.verifySubstring(strjoin(b.guide_en.design, ' '), '1000·(M_gyro + M_1P)/L_p');
        end

        function testDesignsHoldTheFlightAtLimitLoad(tc)
            % the designs of the five architectures; the one of M2 turns its propeller at 625 rpm
            % and has a 1P moment above the gyroscopic one
            for code = {'M0', 'M1', 'M2', 'M3', 'M4'}
                R = designCase(code{1}).R;
                p = R.best.prop;
                tc.verifyGreaterThan([p.R_out_lim, p.R_in_lim], [p.R_out_1, p.R_in_1], code{1});
                tc.verifyGreaterThanOrEqual([p.roller_out.C0_req, p.roller_in.C0_req], ...
                    R.in.s0_min * [p.R_out_1, p.R_in_1], code{1});
            end
            % the step of the shafts shows the moment it takes, drawn and in words
            in = designCase('M2').R.in;
            tc.assertGreaterThan(in.M_1P, in.M_gyro);
            e = entryOf(designCase('M2').trace, 'layout.shafts');
            tc.verifySubstring(e.formula_tex, '{1000} + M_{1P}');
            tc.verifyFalse(contains(e.formula_tex, 'M_{gyro}'));
            e = entryOf(designCase('M4').trace, 'layout.shafts');
            tc.verifySubstring(e.formula_tex, '{1000} + M_{gyro}');
        end

        function testShaftOfM1TakesTheLoadsLegacyDoesNotKnow(tc)
            % the legacy layout without them, to the last bit; with the design moment of the
            % shaft its fatigue load; the masses of the legacy layout are left out
            R = designCase('M1').R;
            [b, in] = deal(R.best, R.in);
            L = gbd.arch.m1.layout(b.t, b.s1, b.s2, in);
            tc.verifyEqual(L, rmfield(rgb_layout(b.t, b.s1, b.s2, setfield(in, 'm_accessory', 0)), 'mass'));
            slow = in;
            slow.M_1P = 1.5 * in.M_gyro;
            x = gbd.arch.m1.layout(b.t, b.s1, b.s2, slow);
            tc.verifyEqual(x.prop.M_lim, gbd.arch.layout.propShaft(slow).M_lim, 'RelTol', 1e-12);
            tc.verifyEqual(x.prop.R_out_lim, gbd.arch.layout.propShaft(slow).R_out_lim, 'RelTol', 1e-12);
            own = in;
            own.M_shaft = 3 * L.prop.M_alt;
            x = gbd.arch.m1.layout(b.t, b.s1, b.s2, own);
            tc.verifyEqual(x.prop.M_alt, own.M_shaft);
            tc.verifyGreaterThan(x.prop.sh.d_o, L.prop.sh.d_o);
            tc.verifyEqual([x.prop.R_out_1, x.prop.R_out_lim], [L.prop.R_out_1, L.prop.R_out_lim], 'RelTol', 1e-12);
            tc.verifyGreaterThan(gbd.arch.layout.drawnMass('M1', x, in).shafts, ...
                gbd.arch.layout.drawnMass('M1', L, in).shafts);
            % and the whole run takes it: a moment below the shaft's own fatigue load changes
            % nothing but the way of the search, a larger one gives a thicker shaft
            S = gbd.lib.studyCase();
            S.M_shaft_Nm = 1;
            same = gbd.run(S).R;
            tc.verifyEqual([sum(same.n_sets), sum(same.n_designs)], [sum(R.n_sets), sum(R.n_designs)]);
            tc.verifyEqual(same.best, R.best);
            S.M_shaft_Nm = own.M_shaft;
            thick = gbd.run(S).R.best.prop;
            tc.verifyEqual(thick.M_alt, own.M_shaft);
            tc.verifyGreaterThan(thick.sh.d_o, b.prop.sh.d_o);
        end

        function testMomentByTheActivityFactor(tc)
            % by hand in the units of USAAMRDL TR-73-34B: 10 ft, 3 blades, activity factor
            % 100, 500 hp, 1800 rpm, 150 ft/s, sea level, 5°: q 26.74 lb/ft², tip 942.5 ft/s,
            % φ 12.81°, Mach 0.606, a_0 7.899, σ 0.0874, a 4.440, C_L 0.635, β 21.01°,
            % M = 2925 in·lb
            o = tc.byActivity();
            [M, d] = gbd.phys.onePByActivity(o);
            tc.verifyEqual(M, 330.5, 'RelTol', 1e-3);
            tc.verifyEqual([d.C_L d.beta_deg d.AF d.Mach], [0.6354 21.008 100 0.6060], 'RelTol', 1e-3);
            % the moment follows the angle of the flow; two blades pulsate to twice the mean
            o.alpha_deg = 10;
            tc.verifyEqual(gbd.phys.onePByActivity(o), 2 * M, 'RelTol', 1e-12);
            o = tc.byActivity();
            o.B = 2;
            two = gbd.phys.onePByActivity(o);
            o.B = 2 + 1e-9;
            tc.verifyEqual(two, 2 * gbd.phys.onePByActivity(o), 'RelTol', 1e-6);
            % no value for a missing input or beyond the speed of sound
            for id = fieldnames(tc.byActivity())'
                for bad = [NaN -1]
                    o = tc.byActivity();
                    o.(id{1}) = bad;
                    [M, d] = gbd.phys.onePByActivity(o);
                    tc.verifyTrue(isnan(M) && isnan(d.C_L), id{1});
                end
            end
            o = tc.byActivity();
            o.n_rpm = 4000;
            [M, d] = gbd.phys.onePByActivity(o);
            tc.verifyTrue(isnan(M));
            tc.verifyGreaterThan(d.Mach, 1);
            % nor where the blades would need more lift than they can give
            o = tc.byActivity();
            o.V_ms = 5;
            [M, d] = gbd.phys.onePByActivity(o);
            tc.verifyTrue(isnan(M));
            tc.verifyGreaterThan(d.beta_deg, 90);
        end

        function testMissingInputGivesNaN(tc)
            thrust = {895e3, 2.67, 125, 0.66};
            for k = 1:4
                in = thrust;
                in{k} = NaN;
                tc.verifyTrue(isnan(gbd.phys.discThrust(in{:})));
                in{k} = -1;
                tc.verifyTrue(isnan(gbd.phys.discThrust(in{:})));
            end
            tc.verifyTrue(isnan(gbd.phys.discThrust(895e3, 0, 125, 0.66)));
            for bad = [NaN 2; 60 NaN; 0 2]'
                [J, range] = gbd.phys.propInertia(bad(1), bad(2));
                tc.verifyTrue(all(isnan([J range])));
            end
            for id = fieldnames(tc.small())'
                for bad = [NaN -1]
                    o = tc.small();
                    o.(id{1}) = bad;
                    [M, d] = gbd.phys.onePMoment(o);
                    tc.verifyTrue(isnan(M), id{1});
                    tc.verifyTrue(all(isnan([d.alpha_deg d.S_side d.Y_N d.Vdisc])), id{1});
                    tc.verifyFalse(d.inRange, id{1});
                end
            end
            o = tc.small();
            o.V_ms = 0;                              % the wing carries nothing
            tc.verifyTrue(isnan(gbd.phys.onePMoment(o)));
        end
    end

    methods (Static)
        function o = byActivity()
            % the propeller of the hand calculation of gbd.phys.onePByActivity
            o = struct('P_W', 500 * 745.69987, 'n_rpm', 1800, 'D_m', 10 * 0.3048, 'B', 3, ...
                'chord_m', 100 / 1560 * 10 * 0.3048, 'V_ms', 150 * 0.3048, 'rho', 1.225, 'a_ms', 340.294, ...
                'alpha_deg', 5);
        end

        function o = small()
            % a propeller of 895 kW on an aircraft of 5000 kg
            o = struct('P_W', 895e3, 'D_m', 2.67, 'B', 5, 'chord_m', 0.20, 'n_rpm', 1700, ...
                'V_ms', 80, 'rho', 1.225, 'm_kg', 5000, 'S_m2', 25, 'b_m', 16);
        end
    end
end
