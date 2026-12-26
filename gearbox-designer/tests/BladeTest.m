classdef BladeTest < matlab.unittest.TestCase
    %BLADETEST The propeller blade (gbd.blade): section data against the tables they come from,
    %   the analysis against three propellers NACA measured, the design against a published
    %   example and against its own analysis, mass and inertia against a published rule.
    %   The limits here are what was found on 26 December 2026, rounded up: no fit was made.

    methods (Test)

        % ------------------------------------------------------------------- section data
        function testSectionsGiveBackTheirTables(tc)
            % NACA TR 628, table II: Clark Y, 12 %: zero lift, slope and greatest lift
            T = gbd.blade.data().clarky;
            for k = 1:height(T)
                a = -10:0.1:40;
                [cl, cd] = gbd.blade.section('clarky', T.tc(k), 0, a, 0, 8e6);
                tc.verifyEqual(max(cl(a < 25)), T.cl_max(k), 'RelTol', 0.02);
                tc.verifyEqual(min(cd), T.cd_min(k), 'RelTol', 0.03);
                tc.verifyEqual(interp1(a, cl, T.alpha0_deg(k)), 0, 'AbsTol', 0.02);
            end
            % at a blade's Reynolds number: the Clark Y wing of the full-scale tunnel, NACA TR
            % 502, table II: greatest lift 1.227 at 8.6 deg, and 8 deg further 1.0 with a drag of
            % 0.22. The app takes the greatest lift from TR 586. Its tunnel gave 10 to 13 % more
            % than the full-scale one (TR 502, PDF p. 12), so this is the scatter of the
            % measurements. From TR 502 comes the way past the top, compared as far past it as
            % the report measured: its precision is 0.03 in the lift (PDF p. 12).
            a = 0:0.1:25;
            [cl, cd] = gbd.blade.section('clarky', 0.117, 0, a, 0, 1.07e6);
            [top, k] = max(cl);
            tc.verifyGreaterThan(top, 1.227 - 0.03);
            tc.verifyLessThan(top, 1.13 * 1.227);
            tc.verifyEqual(cl(k + 80) / top, 1.0 / 1.227, 'AbsTol', hypot(0.03, 0.03 * 1.0 / 1.227) / 1.227);
            tc.verifyEqual(cd(k + 80), 0.22, 'AbsTol', 0.04);
            % the NACA 16 table at a point of its own grid, without a step at 8 deg
            D = gbd.blade.data();
            cl = gbd.blade.section('naca16', 0.09, 0.5, 2, 0.6, 5e6);
            tc.verifyEqual(cl, D.naca16.cl(2, 0.6, 0.09, 0.5), 'AbsTol', 1e-12);
            [cl, ~, out] = gbd.blade.section('naca16', 0.09, 0.5, [7.999 8.001], 0.6, 5e6);
            tc.verifyLessThan(abs(diff(cl)), 1e-3);
            tc.verifyEqual(out(2), true);
        end

        function testSectionsStayFinite(tc)
            [a, M, t] = ndgrid(-90:7:90, 0:0.1:1.2, [0.02 0.06 0.12 0.3 0.6]);
            for f = ["clarky" "naca16"]
                [cl, cd] = gbd.blade.section(char(f), t, 0.4, a, M, 1e6, 0.2);
                tc.verifyTrue(all(isfinite([cl(:); cd(:)])));
                tc.verifyGreaterThan(min(cd(:)), 0);
                tc.verifyLessThan(max(abs(cl(:))), 3);
            end
        end

        % ------------------------------------------------------ analysis against measurement
        function testClarkYPropellerAtTheSamePower(tc)
            % NACA TR 642, fig. 42 a: propeller 5868-9 with 3 blades and a spinner, 15 to 35 deg.
            % The limits come from others: NACA's repeated tests agree within about 1 % (TR 640,
            % PDF p. 7). A strip method like this one lies within 1 % over a large part of the
            % range and up to 7 % off at very high loading (USAAMRDL TR-73-34A, PDF p. 248).
            % So 2 % where the sections are inside their data. More than 7 % may only happen
            % where the page warns, and there the whole blade is past its greatest lift.
            A = compare("5868-9", "spinner");
            f = A(A.normal, :);
            tell('5868-9, spinner', A);
            tell('   trusted points', f);
            tc.verifyGreaterThanOrEqual(height(A), 20);
            bestIsNormal(tc, A);
            tc.verifyLessThan(abs(mean(f.thrust)), 0.01);
            tc.verifyLessThan(abs(f.thrust), 0.02);
            tc.verifyLessThan(max(A.thrust), 0.02);         % never flattering
            far = A(abs(A.thrust) > 0.07, :);
            tc.verifyFalse(any(far.normal));
            tc.verifyGreaterThan(far.out, 0.9);
            tc.verifyLessThan(rms(f.angle), 0.5);
        end

        function testOpenHubCostsThrust(tc)
            % NACA TR 640 and 650: the same blade with 3 and 4 blades, 15 to 45 deg, hub and round
            % shanks in the wind. The calculation has them covered, so it gives more here. How much
            % more NACA measured itself: 1 to 6 points in the best efficiency (TR 642, PDF p. 28,
            % open hub against two spinners), and a repeated test is good to 1 point.
            A = compare("5868-9", "open");
            for nb = [3 4]
                f = A(A.blades == nb & A.normal, :);
                tell(sprintf('5868-9, open hub, %d blades', nb), f);
                bestIsNormal(tc, A(A.blades == nb, :));
                tc.verifyGreaterThan(mean(f.thrust), 0);
                tc.verifyLessThan(rms(f.angle), 0.8);
                for set = unique(A.set)'
                    q = A(A.blades == nb & A.set == set, :);
                    [~, k] = max(q.measured);
                    loss = q.eta(k);
                    name = sprintf('%d blades, %g deg, J %.1f: %.3f', nb, set, q.J(k), loss);
                    tc.verifyGreaterThan(loss, -0.01, name);
                    tc.verifyLessThan(loss, 0.06 + 0.01, name);
                end
            end
        end

        function testHighSpeedPropellerAtTheSamePower(tc)
            % NACA TN 2881, fig. 7: 10-(3)(062)-045 with 2 blades, 1600 rpm, tip Mach 0.77 to 0.95.
            % The limits as for the Clark Y propeller: the measurement is good to 1 % (PDF p. 5),
            % a strip method to 1 % on average and to 7 % in single points.
            A = compare("10-3-062-045", "spinner");
            tell('10-(3)(062)-045', A);
            tell('   trusted points', A(A.normal, :));
            bestIsNormal(tc, A);
            tc.verifyEqual(height(A), 12);
            tc.verifyLessThan(abs(mean(A.thrust(A.normal))), 0.02);
            tc.verifyLessThan(abs(A.thrust), 0.07);
            tc.verifyLessThan(rms(A.angle), 0.8);
        end

        function testNoStationGivesPowerBack(tc)
            % A station with a little negative lift once found a flow that turned it into a motor:
            % the propeller then had an efficiency above 1. Every station takes at least the power
            % that its thrust carries away.
            forms = {'5868-9', 3; '5868-9', 4; '10-3-062-045', 2};
            for k = 1:size(forms, 1)
                B = gbd.blade.form(forms{k, 1}, 3.048, forms{k, 2});
                for J = [0.3 0.7 1.083 1.6 2.4]
                    op = struct('V', J * 1000 / 60 * 3.048, 'rpm', 1000, 'rho', 1.225, 'a', 340.3, ...
                        'mu', 1.79e-5, 'turn', -5:0.5:50);
                    R = gbd.blade.analyse(B, op);
                    lost = R.dQ * 1000 * pi / 30 - R.dT * op.V;
                    tc.verifyGreaterThan(min(lost(:)), -1e-6 * max(abs(R.dQ(:))) * 1000 * pi / 30, ...
                        sprintf('%s, J %.2f', forms{k, 1}, J));
                    tc.verifyLessThan(R.eta(R.T > 0), 1);
                end
            end
        end

        function testStoredComparison(tc)
            % the page shows data/blades/compared.csv: it is what the calculation gives today
            T = gbd.blade.compare();
            f = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'data', 'blades', 'compared.csv');
            S = readtable(f, 'Delimiter', ';', 'TextType', 'string');
            tc.assertEqual(height(S), height(T));
            tc.verifyEqual(S.id, string(T.id));
            tc.verifyEqual(S.normal == 1, T.normal);
            for n = {'J', 'CT', 'CP', 'eta', 'CT_calc', 'eta_calc', 'beta_calc', 'out'}
                tc.verifyEqual(S.(n{1}), T.(n{1}), 'RelTol', 1e-6, 'AbsTol', 1e-9, n{1});
            end
        end

        function testNeverBetterThanTheIdealPropeller(tc)
            B = gbd.blade.form("5868-9", 2.6, 4);
            for V = [0 20 60 120]
                R = gbd.blade.atPower(B, point(V, 0, 700e3, 1700));
                tc.verifyTrue(R.found);
                tc.verifyEqual(R.P, 700e3, 'RelTol', 1e-3);
                tc.verifyLessThan(R.T, gbd.phys.discThrust(700e3, 2.6, V, 1.225));
            end
        end

        function testTooMuchPowerIsSaid(tc)
            R = gbd.blade.atPower(gbd.blade.form("5868-9", 1.2, 2), point(30, 0, 5e6, 1700));
            tc.verifyFalse(R.found);
        end

        % --------------------------------------------------------------------------- design
        function testDesignAgainstLarrabee(tc)
            % NASA 19790015732 (Larrabee, SAE 790585), first example: efficiency 0.8113 at
            % 53.3 N. His sums hold for a light load; there the two ways meet
            in = larrabee(53.3);
            B = gbd.blade.design(in);
            fprintf('Larrabee, example 1: efficiency %.4f, published 0.8113\n', B.point.eta);
            tc.verifyEqual(B.point.eta, 0.8113, 'AbsTol', 0.025);
            tc.verifyEqual(B.point.T, 53.3, 'RelTol', 1e-3);
            for part = [0.1 0.02]
                B = gbd.blade.design(larrabee(53.3 * part));
                his = byHisSums(tc, 0.3175 * part);
                fprintf('   load %.2f of it: %.4f, his sums %.4f\n', part, B.point.eta, his);
                tc.verifyEqual(B.point.eta, his, 'AbsTol', 0.004);
            end
        end

        function testAnalysisGivesBackTheDesignPoint(tc)
            A = gbd.blade.air(7000);
            for f = ["naca16" "clarky"]
                in = struct('P', 650e3, 'rpm', 1700, 'D', 2.67, 'blades', 5, 'V', 140, ...
                    'rho', A.rho, 'a', A.a, 'mu', A.mu, 'cl', 0.45, 'family', char(f));
                B = gbd.blade.design(in);
                R = gbd.blade.atPower(B, in);
                tc.verifyEqual(R.T, B.point.T, 'RelTol', 5e-3);
                tc.verifyEqual(R.eta, B.point.eta, 'AbsTol', 3e-3);
                tc.verifyEqual(R.turn, 0, 'AbsTol', 0.1);
                tc.verifyLessThan(B.point.eta, B.point.etaInduced);
            end
        end

        function testNoOtherChordLoadsBetter(tc)
            % the least induced loss: a blade with more load outside or inside is worse
            A = gbd.blade.air(7000);
            in = struct('P', 650e3, 'rpm', 1700, 'D', 2.67, 'blades', 4, 'V', 140, ...
                'rho', A.rho, 'a', A.a, 'mu', A.mu, 'cl', 0.45, 'family', 'naca16');
            B = gbd.blade.design(in);
            best = gbd.blade.atPower(B, in);
            x = B.r / (B.D / 2);
            for k = [-6 6]
                C = B;
                C.beta = B.beta + k * (x - 0.75);
                R = gbd.blade.atPower(C, in);
                tc.verifyLessThan(R.eta, best.eta);
            end
        end

        function testProposal(tc)
            in = aircraft();
            P = gbd.blade.propose(in);
            T = P.tried(:, 2);
            tc.verifyGreaterThanOrEqual(P.R(1).T, 0.95 * max(T) * (1 - 1e-9));
            tc.verifyEqual(P.design, 'cruise');
            tc.verifyTrue(all([P.R.found]));
            tc.verifyEqual(P.mean, sum([0.05 0.25 0.7] .* P.eta), 'RelTol', 1e-9);
            % no part of the blade is thicker than the measured one of the same diameter, also not
            % where a slow design point asks for a wide blade
            in.design = 'climb';
            S = gbd.blade.propose(in);
            F = gbd.blade.form("5868-9", in.D, in.blades);
            tc.verifyLessThanOrEqual(S.B.tc .* S.B.c, max(interp1(F.r, F.tc .* F.c, S.B.r, ...
                'linear', 'extrap'), 0.05 * S.B.c) + 1e-9);
            tc.verifyLessThan(S.body.shank, 0.04 * in.D);
            % a free choice of the design point is never worse than a set one
            in.design = '';
            Q = gbd.blade.propose(in, true);
            tc.verifyGreaterThanOrEqual(Q.mean, P.mean - 1e-9);
            % the lift coefficient the user gives is kept
            in.cl = 0.42;
            tc.verifyEqual(gbd.blade.propose(in, true).cl, 0.42);
        end

        function testVariants(tc)
            in = aircraft();
            P = gbd.blade.propose(in);
            L = gbd.blade.variants(in, P);
            for v = L
                fprintf('%s: %d blades, %.2f m, cl %.2f, take-off %+.1f %%, efficiency %+.4f, tip Mach %.2f, mass %+.0f %%\n', ...
                    v.id, v.blades, v.D, v.P.cl, 100 * (v.P.R(1).T / P.R(1).T - 1), v.P.mean - P.mean, ...
                    v.P.R(3).tipMach, 100 * (v.P.body.propeller / P.body.propeller - 1));
            end
            tc.verifyEqual({L.id}, {'fewer', 'more', 'smaller', 'larger'});
            tc.verifyEqual([L.blades], [4 6 5 5]);
            tc.verifyGreaterThan(L(4).P.R(1).T, L(3).P.R(1).T);     % a larger disc pulls more
            tc.verifyGreaterThan(L(4).P.R(3).tipMach, P.R(3).tipMach);
            in.blades = 2;
            tc.verifyEqual({gbd.blade.variants(in, P).id}, {'more', 'smaller', 'larger'});
        end

        function testThrustNeededByHand(tc)
            % 5000 kg, lift over drag 12 at 140 m/s and 7000 m, one propeller, span 16 m
            c = struct('m', 5000, 'LD', 12, 'Vc', 140, 'hc', 7000, 'b', 16, 'engines', 1);
            W = 5000 * 9.80665;
            tc.verifyEqual(gbd.blade.needed(c, 140, 7000), W / 12, 'RelTol', 1e-9);
            q = @(V, h) 0.5 * gbd.blade.air(h).rho * V^2;
            i = @(q) W^2 / (q * pi * 16^2 * 0.8);
            D = (W / 12 - i(q(140, 7000))) * q(62, 2000) / q(140, 7000) + i(q(62, 2000));
            tc.verifyEqual(gbd.blade.needed(c, 62, 2000, 5), D + W * 5 / 62, 'RelTol', 1e-9);
            c.engines = 2;
            tc.verifyEqual(gbd.blade.needed(c, 62, 2000), D / 2, 'RelTol', 1e-9);
            c.b = NaN;
            tc.verifyEqual(gbd.blade.needed(c, 140, 7000), W / 24, 'RelTol', 1e-9);
            tc.verifyTrue(isnan(gbd.blade.needed(c, 62, 2000)));
            c.b = 6;                                        % too small a span for this L/D
            tc.verifyTrue(isnan(gbd.blade.needed(c, 140, 7000)));
        end

        % ----------------------------------------------------------------- outline and mass
        function testOutline(tc)
            % the greatest thickness is the one asked for, and area and moments are those of
            % the polygon itself (Green), about its own centre
            for f = ["clarky" "naca16"]
                [x, y, G] = gbd.blade.outline(char(f), 0.12, 0.4);
                p = polyshape(x, y, 'Simplify', false);
                [cx, cy] = centroid(p);
                tc.verifyEqual(G.A, area(p), 'RelTol', 1e-6);
                tc.verifyEqual([G.xc G.yc], [cx cy], 'AbsTol', 1e-6);
                u = linspace(0.02, 0.98, 400);
                h = arrayfun(@(v) thick(p, v), u);
                tc.verifyEqual(max(h), 0.12, 'AbsTol', 1.5e-3);
                tc.verifyEqual(G.I, trapz(u, h.^3 / 12), 'RelTol', 0.25);   % camber adds a little
            end
        end

        function testMassAgainstThePublishedRule(tc)
            % USAAMRDL TR-73-34B: blades of solid aluminium weigh 3.28e-6 AF² D³ lb [ft] (eq. 1,
            % PDF p. 59) and have an inertia of 0.00124 W D² [slug ft²] (PDF p. 67). The blade
            % of this app is wide outside and has no butt in the hub, so it is heavier
            % for its activity factor and its mass sits further out
            in = aircraft();
            P = gbd.blade.propose(in);
            S = P.body;
            rule = 3.28e-6 * S.activity^2 * (in.D / 0.3048)^3 * 0.45359;
            k = S.Ip / (S.massAll * in.D^2);
            fprintf('own blade: activity factor %.0f, %.1f kg, rule %.1f kg, Ip/(m D²) %.4f, rule 0.0399\n', ...
                S.activity, S.mass, rule, k);
            tc.verifyEqual(S.mass, rule, 'RelTol', 0.35);
            tc.verifyGreaterThan(k, 0.0399);
            tc.verifyLessThan(k, 0.37 / 4);                 % a bar of one section from 0.1 R on
        end

        function testForceAndStressByHand(tc)
            % centrifugal force = mass · centre of gravity · speed²; it grows with speed²
            B = gbd.blade.form("5868-9", 2.6, 4);
            op = point(0, 0, [], 1700);
            op.turn = 15;
            R = gbd.blade.analyse(B, op);
            S = gbd.blade.body(B, 'aluminium', 1700, R);
            tc.verifyEqual(S.force, S.mass * S.cg * (1700 * pi / 30)^2, 'RelTol', 1e-9);
            % the bending moment at the root holds the thrust of one blade at its own radius
            f = R.dT(:, 1) / 4;
            t = R.dQ(:, 1) / 4;
            arm = trapz(B.r, f .* (B.r - S.root));
            tan = trapz(B.r, t ./ B.r .* (B.r - S.root));
            tc.verifyEqual(S.moment, hypot(arm, tan), 'RelTol', 0.02);
        end
    end
end

function op = point(V, h, P, rpm)
A = gbd.blade.air(h);
op = struct('V', V, 'rpm', rpm, 'rho', A.rho, 'a', A.a, 'mu', A.mu, 'P', P);
end

function tell(name, A)
fprintf('%s: %d points, thrust %+.1f %%, rms %.1f %%, %+.1f to %+.1f %%, angle rms %.2f deg, efficiency %+.3f\n', name, ...
    height(A), 100 * mean(A.thrust), 100 * rms(A.thrust), 100 * min(A.thrust), 100 * max(A.thrust), ...
    rms(A.angle), mean(A.eta));
end

function bestIsNormal(tc, A)
% no set angle drops out of the trusted points: the best measured point of each is one of them
for set = unique(A.set)'
    q = A(A.set == set, :);
    [~, k] = max(q.measured);
    tc.verifyTrue(logical(q.normal(k)), sprintf('%g deg, J %.2f', set, q.J(k)));
end
end

function T = compare(id, hub)
% the measured points of one blade form at the same power (gbd.blade.compare): the errors
C = gbd.blade.compare(id, hub);
T = table(C.blades, C.beta75_deg, C.J, C.CT_calc ./ C.CT - 1, C.beta_calc - C.beta75_deg, ...
    C.eta_calc - C.eta, C.eta, C.out, C.normal, 'VariableNames', ...
    {'blades', 'set', 'J', 'thrust', 'angle', 'eta', 'measured', 'out', 'normal'});
T = T(~isnan(T.thrust), :);
end

function in = larrabee(T)
x = [0.1:0.02:0.98 0.99 0.995]';
in = struct('T', T, 'rpm', 11.52 * 30 / pi, 'D', 3.81, 'blades', 2, 'V', 5, 'rho', 1.178, 'a', 340, ...
    'mu', 1.8e-5, 'cl', 0.7, 'family', 'clarky', 'x', x, ...
    'dragToLift', interp1([0 0.5 1], [0.02 0.02 0.03], x));
end

function eta = byHisSums(tc, Tc)
% Larrabee's four integrals over the radius for B = 2 and an advance ratio of 0.2278; his
% table has 1.2125, 0.0888, 1.3151 and 0.5626, coarser sums within 1 %
l = 0.2278;
x = [linspace(0.001, 0.98, 400), linspace(0.9802, 0.99999, 200)];
X = x / l;
G = 2 / pi * acos(exp(-sqrt(l^2 + 1) / l * (1 - x))) .* X.^2 ./ (1 + X.^2);
d = interp1([0 0.5 1], [0.02 0.02 0.03], x);
J = [trapz(x, 4 * x .* G .* (1 - d ./ X)), trapz(x, 2 * x .* G .* (1 - d ./ X) ./ (X.^2 + 1)), ...
    trapz(x, 4 * x .* G .* (1 + d .* X)), trapz(x, 2 * x .* G .* (1 + d .* X) .* X.^2 ./ (X.^2 + 1))];
tc.verifyEqual(J, [1.2125 0.0888 1.3151 0.5626], 'RelTol', 0.015);
z = J(1) / (2 * J(2)) * (1 - sqrt(1 - 4 * Tc * J(2) / J(1)^2));
eta = Tc / (J(3) * z + J(4) * z^2);
end

function in = aircraft()
pt = @(id, V, h, P, w) struct('id', id, 'V', V, 'h', h, 'P', P * 1e3, 'rpm', 1700, 'w', w, 'need', NaN);
in = struct('points', [pt('takeoff', 30, 0, 895, 0.05), pt('climb', 62, 2000, 895, 0.25), ...
    pt('cruise', 140, 7000, 650, 0.7)], 'design', 'cruise', 'takeoff', 'takeoff', 'D', 2.67, ...
    'blades', 5, 'family', 'naca16', 'material', 'aluminium', 'cl', NaN);
end

function h = thick(p, u)
[~, y] = boundary(intersect(p, polyshape([u - 1e-4, u + 1e-4, u + 1e-4, u - 1e-4], [-1 -1 1 1])));
h = max(y) - min(y);
end
