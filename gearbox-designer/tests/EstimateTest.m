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
            % descent taken at half of it; chord 0.1085 D (NASA TN D-1806, PDF p. 37)
            published = [5875 5197 3728];
            P = [2461 1516 945] * 1e3;
            kt = [215 262 239];
            h = 17317 * 0.3048 * [0.5 1 0.5];
            o = struct('D_m', 4.115, 'B', 4, 'n_rpm', 1020.7, 'chord_m', 0.1085 * 4.115, ...
                'm_kg', 51256, 'S_m2', 120.77, 'b_m', 30.175);
            r = zeros(1, 3);
            for k = 1:3
                o.P_W = P(k);
                [~, ~, o.rho] = gbd.phys.isa(h(k));
                o.V_ms = kt(k) * 0.514444 * sqrt(1.225 / o.rho);
                [M, d] = gbd.phys.onePMoment(o);
                tc.verifyTrue(d.inRange);
                r(k) = M / published(k);
            end
            tc.verifyEqual(r, [1.16 1.03 1.50], 'AbsTol', 0.01);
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

        function testInertiaIsAnUpperBound(tc)
            tc.verifyEqual(gbd.phys.propInertiaBound(61.7, 2.362), 28.69, 'AbsTol', 0.01);
            % T56-A-1 design load case; propeller of NASA TN D-659 (237.3 kg·m²) with the
            % mass of the 606; model propeller of NASA TN D-1806 (3.18 lb, 20.25 in,
            % 41.4 lb·in²); propeller of the study
            bound = gbd.phys.propInertiaBound([453.6 429 3.18 76.4], [4.115 4.115 20.25 2.67]);
            tc.verifyEqual([203.4 237.3 41.4 15] ./ bound, [0.32 0.39 0.38 0.33], ...
                'AbsTol', 0.005);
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
            tc.verifyTrue(isnan(gbd.phys.propInertiaBound(NaN, 2)));
            tc.verifyTrue(isnan(gbd.phys.propInertiaBound(60, NaN)));
            tc.verifyTrue(isnan(gbd.phys.propInertiaBound(0, 2)));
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
        function o = small()
            % a propeller of 895 kW on an aircraft of 5000 kg
            o = struct('P_W', 895e3, 'D_m', 2.67, 'B', 5, 'chord_m', 0.20, 'n_rpm', 1700, ...
                'V_ms', 80, 'rho', 1.225, 'm_kg', 5000, 'S_m2', 25, 'b_m', 16);
        end
    end
end
