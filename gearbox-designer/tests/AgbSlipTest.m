classdef AgbSlipTest < matlab.unittest.TestCase
    %AGBSLIPTEST What holds the accessory gearbox in its place: friction in flight, the bolts
    %   themselves in a crash (gbd.agb.slip), the way it stands off the reducer where its bolts
    %   need longer bosses (gbd.agb.run), and the seals of its shafts (gbd.agb.seals).
    %   Independent checks: a group of six bolts worked out by hand from the formulas of the
    %   sources, the tilting of a square by statics, the drawn parts of the M2 design.

    methods (Test)
        function testSixBoltsByHand(tc)
            [M, D] = six();
            s = gbd.agb.slip(M, D);
            tc.verifyEqual([s.E_S, s.E_P], [205000 72000], 'steel 4340 and cast A357');
            % clamping: Springer Handbook of Mechanical Engineering (2021), 15.2.3
            tc.verifyEqual(s.F_M, 28822.823362, 'RelTol', 1e-9);
            tc.verifyEqual([s.dS, s.dP], [2.105851791e-6, 9.322072508e-7], 'RelTol', 1e-9);
            tc.verifyEqual(s.F_Z, 0.010 / (s.dS + s.dP), 'RelTol', 1e-12);
            tc.verifyEqual(s.F_0, 28822.823362 / 1.6 - 3291.575267, 'RelTol', 1e-9);
            % across the bolts: 3000 N of the teeth, 20 kg at 3.8 g, a sixth of both on a bolt,
            % and 50 + 150 + 14.906 N·m about the middle of a circle of 100 mm
            W = 20 * 9.80665 * 3.8;
            tc.verifyEqual(s.W, W, 'RelTol', 1e-12);
            tc.verifyEqual(s.M_z, 50 + 150 + W * 0.02, 'RelTol', 1e-12);
            tc.verifyEqual(s.Q, (3000 + W) / 6 + s.M_z * 1000 / 600, 'RelTol', 1e-12);
            % along the bolts: 4000 N at 20 g is 760 N at 3.8 g; 180 N·m tilt six bolts, the
            % outermost one takes a third of the moment over the radius
            tc.verifyEqual([s.F_Am, s.F_AR], [760 600], 'RelTol', 1e-9);
            tc.verifyEqual(s.S, 1.3164129899, 'RelTol', 1e-8);
            tc.verifyEqual(s.S_cut, 8.7852267285, 'RelTol', 1e-8);
        end

        function testAtTheFactorTheBoltSlips(tc)
            % S is the factor on the load at which friction is used up
            [M, D] = six();
            s = gbd.agb.slip(M, D);
            tc.verifyEqual(s.mu * (s.F_0 - s.S * s.F_A), s.S * s.Q, 'RelTol', 1e-12);
        end

        function testWithoutTeethTheWeightRemains(tc)
            [M, D] = six();
            [D.F_R, D.T, D.cg] = deal(0, 0, [0 0]);
            s = gbd.agb.slip(M, D);
            tc.verifyEqual(s.Q, 20 * 9.80665 * 3.8 / 6, 'RelTol', 1e-12);
            tc.verifyEqual([s.M_z, s.F_AR], [0 0], 'AbsTol', 1e-9);
        end

        function testASquareTiltsAboutItsDiagonal(tc)
            % four bolts at the corners of a square of 100 mm: about the diagonal only two hold,
            % M/(100 sqrt(2)) each
            [M, D] = six();
            M.bolts = [50 50; -50 50; -50 -50; 50 -50];
            [M.R, M.grip] = deal(12 * ones(4, 1), [12 12 12 12]);
            s = gbd.agb.slip(M, D);
            tc.verifyEqual(s.F_AR, 3000 * 60 / (100 * sqrt(2)), 'RelTol', 1e-9);
        end

        function testTheWorstBoltCounts(tc)
            % a short bolt loses more of its clamping force by settling than a long one
            [M, D] = six();
            M.grip(:) = 40;
            long = gbd.agb.slip(M, D);
            M.grip(3) = 12;
            mixed = gbd.agb.slip(M, D);
            tc.verifyLessThan(mixed.F_0, long.F_0);
            tc.verifyEqual(mixed.grip, 12);
        end

        function testTwoPinsByHand(tc)
            % two pins 10 x 26 mm, 200 mm apart, half of each in either housing
            [M, D] = six();
            p = gbd.agb.pins(M, D, [100 0; -100 0], 10, 26);
            W = 20 * 9.80665 * 3.8;
            tc.verifyEqual([p.W, p.W_c], [W, 20 * 9.80665 * 20], 'RelTol', 1e-12);
            tc.verifyEqual([p.a, p.e_R, p.e_m], [200 50 20], 'RelTol', 1e-12);
            % half of 3000 N and of the weight on a pin, and 214.906 N·m over 200 mm
            F = (3000 + W) / 2 + (50 + 150 + W * 0.02) / 0.2;
            tc.verifyEqual(p.F, F, 'RelTol', 1e-12);
            tc.verifyEqual(p.F, 2947.1832, 'RelTol', 1e-7);
            tc.verifyEqual(p.tau, F / (pi * 5^2), 'RelTol', 1e-12);
            % 13 mm in each housing without the chamfer of 2 mm of ISO 8734:1997, Table 1
            tc.verifyEqual(p.s, 11, 'RelTol', 1e-12);
            tc.verifyEqual(p.press, 4 * F / (10 * 11), 'RelTol', 1e-12);
            tc.verifyEqual(p.S_press, 303.4 / p.press, 'RelTol', 1e-12, 'MIL-HDBK-5J, 44 ksi');
            tc.verifyEqual(p.S, min(p.S_press, p.S_shear));
            tc.verifyEqual(p.F_c, 20 * 9.80665 * 20 * (0.5 + 20 / 200), 'RelTol', 1e-12);
            tc.verifyEqual(p.S_cp, 448.2 / (4 * p.F_c / (10 * 11)), 'RelTol', 1e-12, 'MIL-HDBK-5J, 65 ksi');
            tc.verifyEqual(p.S_cs, p.S_shear * F / p.F_c, 'RelTol', 1e-12);
            tc.verifyEqual(p.S_c, min(p.S_cp, p.S_cs));
        end

        function testThePressureOfThePinHoldsItsLoad(tc)
            % the pressure along the pin in one housing falls in a straight line from p at the
            % joint; it holds the force and has no moment about the joint (statics)
            [M, D] = six();
            p = gbd.agb.pins(M, D, [100 0; -100 0], 12, 30);
            x = linspace(0, p.s, 2001);
            q = p.press * p.d * (1 - 1.5 * x / p.s);        % N per mm of pin
            tc.verifyEqual(trapz(x, q), p.F, 'RelTol', 1e-6);
            tc.verifyEqual(trapz(x, q .* x), 0, 'AbsTol', 1e-3 * p.F);
        end

        function testTheBoxStandsOffWhereTheBossesAreShort(tc)
            % on the M2 design the box lay flat on the wall of the reducer, with 4 mm for the
            % thread of an M12: no bolt could hold it. It stands off now, the condition is the same
            [res, P] = agbDesign('M2');
            B = res.agb;
            tc.verifyTrue(B.found);
            tc.verifyEqual(B.mount.state, 'ok');
            tc.verifyGreaterThanOrEqual(B.mount.S_boss, 1);
            tc.verifyGreaterThanOrEqual(B.standoff, 0);
            told = any(strcmp({B.findings.code}, 'agb_standoff'));
            tc.verifyEqual(told, B.standoff > 0, 'it is said when and only when it does');
            tc.verifyEqual(P.layout.agb.mount.S_boss, B.mount.S_boss, 'RelTol', 1e-9);
        end

        function testKindOfSealBySpeed(tc)
            % a shaft of 35 mm: 14 m/s at 7639.4 rpm, 101.6 m/s at 55441 rpm
            W = struct('shafts', struct('acc', {1, 2, 3}, 'd', {35, 35, 35}));
            duty = @(id, n) struct('id', id, 'name_tr', id, 'name_en', id, 'n', n);
            B = struct('duties', [duty('slow', 7639), duty('fast', 7640), duty('wild', 55442)], 'W', W, ...
                'takeoff', struct('id', 'mid', 'drive', 'own', 'd_o', 60, 'n', 20000));
            s = gbd.agb.seals(B);
            tc.verifyEqual({s.id}, {'slow', 'fast', 'wild'}, 'nothing of the reducer runs through the box');
            tc.verifyEqual({s.kind}, {'lip', 'face', 'none'});
            tc.verifyEqual([s.v], pi * 0.035 * [7639 7640 55442] / 60, 'RelTol', 1e-12);
            tc.verifyEqual([s.limit], [14 101.6 101.6]);
            B.takeoff.drive = 'shaft';
            s = gbd.agb.seals(B);
            tc.verifyEqual({s(end).id, s(end).kind}, {'drive', 'face'});
            tc.verifyEqual(s(end).v, pi * 0.060 * 20000 / 60, 'RelTol', 1e-12);
        end

        function testSealsOfAChosenBox(tc)
            res = agbDesign('study_t700');
            B = res.agb;
            n = numel(B.duties) + ~strcmp(B.takeoff.drive, 'own');
            tc.verifyNumElements(B.seals, n);
            tc.verifyEqual([B.seals(1:numel(B.duties)).v], [B.pads.v_seal], 'RelTol', 1e-9);
            fast = B.seals(strcmp({B.seals.kind}, 'face'));
            tc.verifyEqual(sum(strcmp({B.findings.code}, 'agb_seal')), numel(fast), 'each of them is named');
            c = B.checks(strcmp({B.checks.id}, 'seal'));
            tc.verifyEqual(c.value, max([B.seals.v]), 'RelTol', 1e-12);
            tc.verifyEqual(c.state, 'pass');
        end
    end
end

function [M, D] = six()
% Six M10 8.8 on a circle of 100 mm, 12 mm clamped in a column of 24 mm; the box has 20 kg, pulls
% 4000 N at a bolt in a crash, and its teeth push with 3000 N at 50 mm from the middle and 60 mm
% from the joint.
a = (0:60:300).' * pi / 180;
M = struct('bolts', 100 * [cos(a), sin(a)], 'R', 12 * ones(6, 1), 'R_boss', 12, 'grip', 12 * ones(1, 6), ...
    'thread', 'M10', 'd', 10, 'hole', 11, 'class', 'x8_8', 'As', 57.98947542534723, 'Rp02', 640, 'F', 4000, ...
    'm_kg', 20, 'arm_mm', 60);
D = struct('F_R', 3000, 'T', 50, 'xy', [50 0], 'a_R', 60, 'cg', [0 20]);
end
