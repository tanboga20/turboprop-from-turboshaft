classdef PlanetMountTest < matlab.unittest.TestCase
    %PLANETMOUNTTEST How planets sit on their carrier, and what a coupling passes on to them.

    methods (TestClassSetup)
        function setPaths(~)
            run(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'gbd_setup.m'));
        end
    end

    methods (Test)
        function testMomentOfTheTeeth(tc)
            % the full width carries: x = c f/(12 w), with and without a crown; past that a tooth
            % without one follows ISO 6336-1: the load is a triangle over the width a
            [w, c] = deal(200, 15);
            f = [0 1 -2 5];
            for C = [0 4]
                tc.verifyEqual(gbd.calc.housingfea.crownedMoment(f, w, c, C), c * f / (12 * w), 'AbsTol', 1e-9);
            end
            a = sqrt(2 * w / (c * 90));
            tc.verifyEqual(gbd.calc.housingfea.crownedMoment(90, w, c, 0), 1 / 2 - a / 3, 'RelTol', 1e-6);
            % a crowned tooth holds less, and never more than f/(8 C)
            f = 10:10:150;
            x = gbd.calc.housingfea.crownedMoment(f, w, c, 40);
            tc.verifyLessThan(x, gbd.calc.housingfea.crownedMoment(f, w, c, 0) + 1e-12);
            tc.verifyLessThan(x, f / (8 * 40) + 1e-12);
            tc.verifyTrue(all(diff(x) > 0));
        end

        function testAPlanetThatIsFreeLinesUpWithBoth(tc)
            % sun and ring tilt each their own way, the carrier a third: a planet that is free to
            % tilt still finds the axis that suits both, because their lines of action cross
            [J, G] = stage();
            [G.slope] = deal([2e-3 -1e-3], [-1e-3 0]);
            P = struct('k', [0 0], 'M', 0, 'alpha', 20);
            r = gbd.calc.housingfea.tiltThrough(J, G, P);
            tc.verifyTrue(r.ok);
            tc.verifyLessThan(r.f, 0.05);
            rigid = gbd.calc.housingfea.tiltThrough(J, G);
            tc.verifyGreaterThan(rigid.f, 20);
            % friction in the bearing brings a little of it back, a stiff mount all of it
            P.M = 20;
            tc.verifyGreaterThan(gbd.calc.housingfea.tiltThrough(J, G, P).f, 0.5);
            P = struct('k', [1e12 1e12], 'M', 0, 'alpha', 20);
            tc.verifyEqual(gbd.calc.housingfea.tiltThrough(J, G, P).f, rigid.f, 'RelTol', 1e-3);
        end

        function testASunThatTiltsAloneLoadsTheRing(tc)
            % the friction of the splines stays the same: with a sun that gives way the ring alone
            % holds against it
            [J, G] = stage();
            J.mu = 0.02;
            held = gbd.calc.housingfea.tiltThrough(J, G);
            G(1).slope = [NaN NaN];
            loose = gbd.calc.housingfea.tiltThrough(J, G);
            tc.verifyLessThan(loose.f(1), 1e-3);
            tc.verifyGreaterThan(loose.f(2), 1.8 * held.f(2));
        end

        function testCrownLetsTheCarrierTiltMore(tc)
            % while the spline slides; once it sticks the tilt is that of the shaft, crown or not
            [J, G] = stage();
            [J.mu, crowned] = deal(0.05, G);
            [crowned.crown] = deal(12);
            tc.verifyGreaterThan(norm(gbd.calc.housingfea.tiltThrough(J, crowned).tilt), ...
                1.3 * norm(gbd.calc.housingfea.tiltThrough(J, G).tilt));
            J.mu = 0.5;
            r = gbd.calc.housingfea.tiltThrough(J, crowned);
            tc.verifyTrue(r.stuck);
            tc.verifyEqual(norm(r.tilt), norm(J.shaft), 'RelTol', 1e-2);
        end

        function testFlatDiaphragmAgainstTheClosedForm(tc)
            % an even plate between a hub and a rim that stay flat
            [c, a, t] = deal(55, 95, 2.5);
            r = gbd.calc.housingfea.diaphragm(1, c, a, struct('tau', 1e9, 't_min', t));
            D = 206000 * t^3 / (12 * (1 - 0.3^2));
            k = 4 * pi * D / (log(a / c) - (a^2 - c^2) / (a^2 + c^2)) / 1000;
            tc.verifyEqual(r.k, k, 'RelTol', 1e-9);
            % one that thins out is softer than an even one as thick as its hub
            r = gbd.calc.housingfea.diaphragm(7000, c, a, struct('tau', 200, 't_min', 0.5));
            tc.verifyEqual(r.tau, 200, 'RelTol', 0.02);
            tc.verifyLessThan(r.k, 4 * pi * 206000 * r.t(1)^3 / (12 * 0.91) / (log(a / c) - (a^2 - c^2) / (a^2 + c^2)) / 1000);
        end

        function testADiaphragmPassesItsStiffnessOn(tc)
            % one joint: k (s - p) = p K_teeth
            [J, G] = stage();
            J.k = 5000;
            r = gbd.calc.housingfea.tiltThrough(J, G);
            stiff = 4 * 2 / 2 * 20000 * 40^3 / 12 / 1000;
            tc.verifyEqual(norm(r.tilt), norm(J.shaft) * J.k / (J.k + stiff), 'RelTol', 1e-2);
            tc.verifyEqual(r.M, J.k * (norm(J.shaft) - norm(r.tilt)), 'RelTol', 1e-2);
        end

        function testMountsOfADesign(tc)
            res = designCase('M4');
            q = gbd.arch.parts(res).planetary(end);
            t = struct('N', q.N);
            [s, in] = deal(q.ref, q.in);
            a = gbd.calc.housingfea.planetMount('straddle', t, s, in);
            b = gbd.calc.housingfea.planetMount('spherical', t, s, in);
            f = gbd.calc.housingfea.planetMount('flexpin', t, s, in);
            tc.verifyEqual([a.L10, a.d_pin, a.dmass], [s.brg.L10_mission, s.brg.d_pin, 0]);
            % the flexible pin gives way more, though it is as thick as the tilt makes it; it stands in
            % line with its rollers, which are those of the ordinary pin
            tc.verifyLessThan(max(f.k), min(a.k));
            L = s.b * (1 + gbd.cad.rule('carrier_plate_ratio')) + 2 * gbd.cad.rule('planet_side_clearance');
            pin = 12 * 206000 * pi / 64 * a.d_pin^4 * (1 - gbd.cad.rule('pin_bore_ratio')^4) / L / 1000;
            tc.verifyEqual(1 ./ f.k - 1 / f.flex.k, 1 ./ a.k - 1 / pin, 'RelTol', 1e-9);
            tc.verifyLessThan(f.d_pin, 0.7 * a.d_pin);
            % the catalogue bearing: it fits, carries the planet's own centrifugal load, and its
            % life is that of ISO 281 over the mission
            T = gbd.lib.readLibrary(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'data', ...
                'bearings_spherical.csv'), {'d', 'D', 'B', 'C', 'C0', 'n_lim', 'mass'});
            row = T(strcmp(string(T.designation), b.designation), :);
            tc.verifyEqual([b.d_pin, b.D_rw, b.C, b.C0, b.n_lim], [row.d, 0.9 * row.D, row.C, row.C0, row.n_lim], 'RelTol', 1e-12);
            tc.verifyLessThanOrEqual(b.D_rw, s.brg.D_or);
            Fc = sqrt(b.P^2 - s.brg.F_gear^2);
            life = 0;
            for r = in.mission.'
                life = life + r(1) * (hypot(s.brg.F_gear * r(2), Fc) / row.C)^(10 / 3) * 60 * s.n_p_rel / 1e6;
            end
            tc.verifyEqual(b.L10, 1 / life, 'RelTol', 1e-9);
            tc.verifyEqual(b.k, [0 0]);
            tc.verifyTrue(b.ok);
            % the small planets of the study leave no room for one that lives long enough
            q = gbd.arch.parts(designCase('M1')).planetary(end);
            b = gbd.calc.housingfea.planetMount('spherical', struct('N', q.N), q.ref, q.in);
            tc.verifyFalse(b.ok);
            tc.verifyEqual(b.why, {'life'});
        end

        function testAFlexiblePinIsSizedForItsOwnLength(tc)
            % the core is just as thick as its life asks, so its check must see the very length the search ended with;
            % a hair above the endurance limit would already use up the life many times over
            q = gbd.arch.parts(designCase('M1')).planetary(end);
            for width = q.ref.b * (0.9:0.05:1.2)
                s = q.ref;
                s.b = width;
                p = gbd.calc.housingfea.flexPin(struct('N', q.N), s, q.in);
                core = p.checks(strcmp({p.checks.id}, 'core'));
                tc.verifyTrue(core.ok, sprintf('b %.2f mm: damage %.3g', width, core.D));
                tc.verifyGreaterThanOrEqual(p.angle, [1 2] * 1e-3 * (1 - 1e-6));
                tc.verifyEqual(p.l * (p.l - 2 * p.a) * p.P / (2 * q.in.shaft_E * pi / 64 * p.d^4), ...
                    (p.slope(1) - p.slope(2)) / 1000, 'AbsTol', 1e-7);
            end
        end
    end
end

function [J, G] = stage()
% Four planets of 40 mm with 20 N/(mm µm) between sun and ring, and a shaft that tilts by 99 µm.
J = struct('T', 5550, 'mu', 0.25, 'shaft', [0 99 / 40000], 'arm', NaN, 'reach', 0, 'side', [0 0]);
G = struct('w', 95, 'c', 20, 'width', 40, 'n', 4, 'dir', NaN, 'slope', {[0 0], [0 0]}, 'crown', 0);
end
