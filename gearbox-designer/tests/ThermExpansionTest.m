classdef ThermExpansionTest < matlab.unittest.TestCase
    %THERMEXPANSIONTEST What temperatures do to backlash, bearing clearance, fits and the length
    %   of a shaft (gbd.therm.backlash, play, seat, float) and the words for it
    %   (gbd.therm.verdict): against hand calculations, the worked examples of a bearing maker
    %   and the results of the T700 example, for steel and aluminium seats, liners, loose
    %   rings, unknown inputs, and the meshes and bearings of every architecture.

    properties (TestParameter)
        arch = {'M0', 'M1', 'M2', 'M3', 'M4'}
    end

    methods (Test)

        % ---- backlash
        function testFirstStageOfTheExample(tc)
            % z 31/110, m 2, beta 15°, a 145.974 mm; by hand for 118 and 144.9 °C:
            % 145.974 (21.5e-6 98 - 11.9e-6 124.9) = 0.090607 mm, times 0.684045. The four
            % changes and the limits at 20 °C come from a separate calculation
            T = struct('frame', [118; -40; 50; 97], 'gear1', [144.9; -40; 65; 117.7], ...
                'gear2', [144.9; -40; 65; 117.7]);
            b = gbd.therm.backlash(firstStage(), T, tolerances([-70 30 -90 40], 10, [12 14]));
            tc.verifyEqual(b.aw, 145.974, 'AbsTol', 1e-3);
            tc.verifyEqual(b.dj, [0.0619777239; -0.05751534133; 0.01093387869; 0.04921452178], 'RelTol', 2e-5);
            tc.verifyEqual(b.j20, [0.1346177226 0.2318623995], 'RelTol', 2e-5);
            tc.verifyEqual(b.j_min, b.j20(1) + b.dj, 'AbsTol', 1e-15);
            tc.verifyEqual(b.j_max - b.j_min, repmat(diff(b.j20), 4, 1), 'AbsTol', 1e-12);
            tc.verifyEqual(b.terms.frame(1), 0.684045 * 145.974 * 21.5e-6 * 98, 'RelTol', 1e-5);
            % without tolerances the change is known and the backlash is not
            open = gbd.therm.backlash(firstStage(), T, []);
            tc.verifyEqual(open.dj, b.dj);
            tc.verifyTrue(all(isnan([open.j_min; open.j_max; open.j20(:)])));
            % one gear hotter than the other: only its own radius grows
            one = gbd.therm.backlash(firstStage(), struct('frame', 20, 'gear1', 20, 'gear2', 120), []);
            tc.verifyEqual(one.dj, -0.684045 * 145.974 * 110 / 141 * 11.9e-6 * 100, 'RelTol', 1e-5);
        end

        function testPlanetaryStageOfTheExample(tc)
            % z 45/37/119, m 2, a 82 mm, steel carrier and ring; the ring is squeezed by its
            % seat in the housing by the interference left. Values of a separate
            % calculation, cold soak and maximum continuous power
            steel = mat(12.3e-6, 205e3, 0.29);
            cast = mat(21.5e-6, 72e3, 0.33);
            s = gbd.therm.seat([243 259], 275, [207 262], ...
                struct('inner', [-40; 135.8], 'outer', [-40; 120]), struct('inner', steel, 'outer', cast));
            tc.verifyEqual(s.I(:, 1) / 2, [174.984; 9.52703], 'RelTol', 1e-5);
            tc.verifyEqual(s.hoop_outer(:, 2), [83.77141385; 15.31877409], 'RelTol', 1e-6);
            tc.verifyEqual(s.dD_in(:, 1) / 2000, [-0.04290922998; -0.002336199431], 'RelTol', 1e-6);

            ring = struct('z1', 37, 'z2', 119, 'mn', 2, 'alpha_n', 20, 'beta', 0, 'x1', 0, 'x2', 0, ...
                'internal', true, 'alpha_frame', 12.3e-6, 'alpha1', 11.9e-6, 'alpha2', 12.3e-6, ...
                'dD_ring', s.dD_in(:, 1));
            T = struct('frame', [-40; 140], 'gear1', [-40; 149], 'gear2', [-40; 135.8]);
            b = gbd.therm.backlash(ring, T, tolerances([-40 25 -20 40], 0, [16 20]));
            tc.verifyEqual(b.j_min, [0.01410976234; 0.03676982164], 'RelTol', 1e-5);
            sun = ring;
            [sun.z1, sun.z2, sun.internal, sun.alpha2, sun.dD_ring] = deal(37, 45, false, 11.9e-6, []);
            T.gear2 = [-40; 149];
            b = gbd.therm.backlash(sun, T, tolerances([-40 25 -40 25], 0, [16 17]));
            tc.verifyEqual(b.j_min, [0.06254255365; 0.0605737489], 'RelTol', 1e-5);
        end

        function testOneMaterialOneTemperatureKeepsTheBacklash(tc)
            for internal = [false true]
                m = firstStage();
                [m.internal, m.alpha_frame] = deal(internal, m.alpha1);
                b = gbd.therm.backlash(m, struct('frame', 150, 'gear1', 150, 'gear2', 150), []);
                tc.verifyEqual(b.dj, 0, 'AbsTol', 1e-12);
            end
        end

        % ---- bearings
        function testRingTemperatureTerm(tc)
            % d 120, D 180: raceways 135 and 165, rollers 15 mm. With the rollers as hot as the
            % inner ring the relation of JTEKT is that of NSK, alpha dT De = 15.469 µm
            p = gbd.therm.play(roller([60 90]), struct('inner', 87.5, 'outer', 80), struct());
            tc.verifyEqual([p.Di p.De p.Dw], [135 165 15], 'AbsTol', 1e-12);
            tc.verifyEqual(p.terms.ring + p.terms.roller, 15.469, 'AbsTol', 1e-3);
            tc.verifyEqual([p.c_min p.c_max], [60 90] - 12.5e-3 * 7.5 * 165, 'AbsTol', 1e-9);
            tc.verifyEmpty(p.inner);
            tc.verifyEmpty(p.outer);
        end

        function testRollerTerm(tc)
            % rollers 20 K hotter than both rings: 2 12.5e-6 15 20 = 7.5 µm
            p = gbd.therm.play(roller([60 90]), struct('inner', 80, 'outer', 80, 'roller', 100), struct());
            tc.verifyEqual(p.terms.roller, 7.5, 'AbsTol', 1e-9);
            tc.verifyEqual(p.c_min, 52.5, 'AbsTol', 1e-9);
        end

        function testLooseRingsTiltTheirShaft(tc)
            % a loose ring lies against its bore where the force presses it, half the gap off the middle
            u = gbd.therm.lying([0 0 300; 2000 -500 -400; 7 7 7], [80 60 50]);
            tc.verifyEqual(u, [0 0 0.015; 0.04 -0.03 -0.02], 'AbsTol', 1e-15);
            % forces opposite to each other: both gaps tilt the shaft; forces side by side: only their difference
            tilt = @(F) 1000 * norm(diff(gbd.therm.lying(F, [80 60]), 1, 2)) / 140;
            tc.verifyEqual(tilt([0 0; 1 -1]), 0.5, 'RelTol', 1e-12);
            tc.verifyEqual(tilt([0 0; 1 1]), 1 / 14, 'RelTol', 1e-12);
            % without a gap or without a force nothing moves
            tc.verifyEqual(gbd.therm.lying([1 0; 1 0], [0 80]), zeros(2));
            tc.verifyEqual(gbd.therm.lying(zeros(2, 0), zeros(1, 0)), zeros(2, 0));
        end

        function testExamplesOfABearingMaker(tc)
            % NSK, Technical Report E728h. 4.3: 6220 on a hollow shaft 100/65, k = 0.87, 30 µm:
            % the raceway takes 73 %, 22 µm. 4.4: 6207 in a steel housing of 95 mm, h = 0.9,
            % 18 µm: 71 %, 13 µm. (Percentages read from a graph, results rounded.)
            steel = mat(12.5e-6, 208e3, 0.3);
            both = struct('inner', steel, 'outer', steel);
            cold = struct('inner', 20, 'outer', 20);
            s = gbd.therm.seat([65 100], 100 / 0.87, [30 30], cold, both);
            tc.verifyEqual(s.dD_out(1) / 30, 0.73, 'AbsTol', 0.01);
            tc.verifyEqual(s.dD_out(1), 22, 'AbsTol', 0.5);
            s = gbd.therm.seat([0.9 * 72, 72], 95, [18 18], cold, both);
            tc.verifyEqual(-s.dD_in(1) / 18, 0.71, 'AbsTol', 0.01);
            tc.verifyEqual(-s.dD_in(1), 13, 'AbsTol', 0.5);
            % 4.2 and 4.5: 6310, 14 µm of mean interference of which 75 % reach the raceway, a
            % mean clearance of 14 µm before mounting: 3.5 µm are left, from +14 to -7. With 5 °C
            % between the rings 6 µm less: +8 to -13
            brg = struct('type', 'ball', 'd', 50, 'D', 110, 'S0', [14 14]);
            fit = struct('inner', [14 14], 'share', 0.75);
            p = gbd.therm.play(brg, struct('inner', 20, 'outer', 20), fit);
            tc.verifyEqual(p.c_min, 3.5, 'AbsTol', 1e-9);
            brg.S0 = [-7 14] + 10.5;
            p = gbd.therm.play(brg, struct('inner', 65, 'outer', 60), fit);
            tc.verifyEqual(p.De, 98, 'AbsTol', 1e-12);
            tc.verifyEqual(p.terms.ring + p.terms.roller, 6, 'AbsTol', 0.5);
            tc.verifyEqual([p.c_min p.c_max], [-13 8], 'AbsTol', 0.5);
            % 12.6: a ring of 110 mm must grow by 105 µm to go on its shaft: heat it by 77 °C
            s = gbd.therm.seat([0 110], 130, [105 105], struct('inner', 20, 'outer', 97), both);
            tc.verifyEqual(s.I(1), 0, 'AbsTol', 1);
        end

        function testUniformSteelKeepsItsPlay(tc)
            % shaft, bearing, liner and housing of one steel at one temperature
            steel = mat(12.5e-6, 208e3, 0.3);
            for liner = {[], struct('D', 186, 'fit', [50 70], 'mat', steel)}
                fit = struct('inner', [10 30], 'bore', 80, 'outer', [-20 15], 'D_out', 216, 'housing', steel, ...
                    'liner', liner{1});
                T = struct('inner', [20; -40; 140], 'outer', [20; -40; 140]);
                p = gbd.therm.play(roller([60 90]), T, fit);
                tc.verifyEqual(p.c_min, repmat(p.c_min(1), 3, 1), 'AbsTol', 1e-9);
                tc.verifyEqual(p.c_max, repmat(p.c_max(1), 3, 1), 'AbsTol', 1e-9);
                tc.verifyLessThan(p.c_min(1), 60);
            end
        end

        % ---- seats
        function testAluminiumSeat(tc)
            % 120 mm, 9e-6 1/K between housing and ring: 60 K colder 64.8 µm tighter, 100 K
            % hotter 108 µm looser
            mats = struct('inner', mat(12.5e-6, 208e3, 0.3), 'outer', mat(21.5e-6, 72e3, 0.33));
            s = gbd.therm.seat([100 120], 160, [0 0], struct('inner', [-40; 120], 'outer', [-40; 120]), mats);
            tc.verifyEqual(s.change, [64.8; -108], 'AbsTol', 1e-9);
            tc.verifyEqual(s.gap, [0; 108], 'AbsTol', 1e-9);
            tc.verifyEqual(s.p(2, :), [0 0]);
            tc.verifyEqual(s.dD_in(2, :), [0 0]);
            tc.verifyGreaterThan(s.p(1, 1), 0);
            tc.verifyEqual(s.eq_outer(1), s.eq_per_um * 64.8, 'RelTol', 1e-12);
            % a solid part is pressed alike everywhere; a joint without a fit known stays unknown
            s = gbd.therm.seat(120, 160, [NaN 10], struct('inner', 20, 'outer', 20), mats);
            tc.verifyEqual(s.hoop_inner(2), -s.p(2));
            tc.verifyTrue(all(isnan([s.I(1), s.p(1), s.gap])));
            tc.verifyError(@() gbd.therm.seat([130 120], 160, [0 0], struct('inner', 20, 'outer', 20), mats), ...
                'gbd:therm:seat');
        end

        function testLinerOfTheExample(tc)
            % the liner of the NU1024 in its boss, values of a separate calculation: pressure in
            % the cold soak and hot, and the smallest clearance of the bearing. That calculation takes
            % 0.8 of the interference on the shaft (24 to 54 µm) and the rollers half way
            % between the rings, and joins the outer ring and the liner to one cylinder
            % (raceway 156 mm); the ring starts here without clearance or pressure
            [brg, fit, T] = earlierBearing();
            p = gbd.therm.play(brg, T, fit);
            tc.verifyEqual(p.boss.p(2, 1), 11.45784122, 'RelTol', 1e-6);
            % cold, that study presses the liner alone. Here the ring holds against it from the
            % moment it touches: 667 µm on the liner alone, 14.603 MPa, and the 102.67 µm of the
            % cold on one cylinder from the raceway to the liner's outside, 4.424 MPa
            s = gbd.therm.seat([180 186], 216, fit.liner.fit, struct('inner', -40, 'outer', -40), ...
                struct('inner', fit.liner.mat, 'outer', fit.housing));
            tc.verifyEqual(s.p(1), 16.85116257, 'RelTol', 1e-6);
            tc.verifyEqual(p.boss.p(1, 1), 14.603267 + 4.424448, 'RelTol', 1e-6);
            tc.verifyEqual(p.c_min(1), 34.09411876, 'RelTol', 1e-5);
            % hot, the boss lets the liner open. The study has the ring follow it, to 79.3 µm;
            % a ring that is not held stays as it is: 100 - 43.2 - 9.225
            tc.verifyEqual(p.c_min(2), 100 - 0.8 * 54 - 9.225, 'AbsTol', 1e-6);
            % a ring that stays tight does follow, by the amount of the study
            fit.outer = [150 150];
            T = struct('inner', [20; 137], 'roller', [20; 134.5], 'outer', [20; 132], 'liner', [20; 132], ...
                'housing', [20; 120]);
            p = gbd.therm.play(brg, T, fit);
            tc.verifyGreaterThan(p.outer.I(2, 1), 0);
            tc.verifyEqual(100 - 43.2 + diff(p.c_min), 79.34678019, 'RelTol', 1e-5);
        end

        function testLooseRingDoesNotFollow(tc)
            % an aluminium seat without a liner: hot, the ring is loose and the clearance is
            % that of the bearing alone; cold, the seat squeezes it
            fit = struct('outer', [-20 15], 'D_out', 216, 'housing', mat(21.5e-6, 72e3, 0.33));
            t = [-40; 0; 20; 60; 120; 150];
            T = struct('inner', t, 'outer', t);
            p = gbd.therm.play(roller([60 90]), T, fit);
            loose = p.outer.gap > 0;
            tc.verifyEqual(loose.', logical([0 0 1 1 1 1]));
            tc.verifyEqual(p.c_max(loose), repmat(90, 4, 1), 'AbsTol', 1e-9);
            tc.verifyEqual(p.c_min(5:6), [60; 60], 'AbsTol', 1e-9);
            tc.verifyLessThan(p.c_min(1), 20);
            tc.verifyTrue(all(diff(p.c_min) >= -1e-9));
            tc.verifyEqual(p.outer.gap(6), 20 + 180 * 9e-3 * 130, 'AbsTol', 1e-9);
            % by hand in a liner: at 150 °C 222.5 of its 667 µm in the housing are lost, so the
            % pressure falls by 4.870 MPa and the bore, finished under pressure, opens by 134.7 µm.
            % The ring outgrows the liner by 4.7 µm: 20 + 134.7 - 4.7 are open, not 230.6
            fit.liner = struct('D', 186, 'fit', [667 727], 'mat', mat(12.3e-6, 205e3, 0.29));
            q = gbd.therm.play(roller([60 90]), T, fit);
            tc.verifyEqual(q.outer.gap(6), 20 + 134.74 - 4.68, 'AbsTol', 0.2);
            tc.verifyGreaterThan(q.boss.I(6, 1), 0);
            % a liner of 12 mm in place of 3 mm holds back most of it
            fit.liner.D = 204;
            q = gbd.therm.play(roller([60 90]), T, fit);
            tc.verifyEqual(q.outer.gap(6), 48.6, 'AbsTol', 1);
        end

        function testThreeRingsAgainstFiniteElements(tc)
            % ring, liner and housing solved outside the app by 400 linear elements per part along
            % the radius, plane stress: what the raceway loses for three fits of the ring, from
            % the cold to where the liner has come off the housing
            fit = struct('D_out', 216, 'housing', mat(21.5e-6, 72e3, 0.33), ...
                'liner', struct('D', 186, 'fit', [120 120], 'mat', mat(12.3e-6, 205e3, 0.29)));
            T = struct('inner', [-40; 80; 137; 200], 'outer', [-40; 80; 137; 200], ...
                'liner', [-40; 75; 132; 200], 'housing', [-40; 60; 120; 200]);
            FE = [-10      40       250
                  24.1984  48.3824  149.9552
                  0        15.7469  117.3197
                  0        0        86.2215
                  0        0        49.6729];
            for k = 1:3
                fit.outer = FE(1, k) * [1 1];
                p = gbd.therm.play(roller([60 90]), T, fit);
                tc.verifyEqual(p.terms.outer_fit(:, 1), FE(2:5, k), 'AbsTol', 2e-3, sprintf('%d µm', FE(1, k)));
            end
        end

        function testJointsOpenAndCloseWithoutAJump(tc)
            % ring, liner and housing over a wide range of temperature: the clearance changes
            % steadily through every opening of a joint, also where the liner comes loose
            t = (-60:0.5:220).';
            fit = struct('outer', [-10 40], 'D_out', 216, 'housing', mat(21.5e-6, 72e3, 0.33), ...
                'liner', struct('D', 186, 'fit', [120 180], 'mat', mat(12.3e-6, 205e3, 0.29)));
            p = gbd.therm.play(roller([60 90]), struct('inner', t, 'outer', t), fit);
            tc.verifyLessThan(max(abs(diff(p.c_min))), 0.6);
            tc.verifyLessThan(max(abs(diff(p.c_max))), 0.6);
            tc.verifyLessThan(p.boss.I(end, 1), 0);
            tc.verifyTrue(all(p.c_max >= p.c_min));
            % a liner in a housing of its own steel that nothing presses is a plain steel housing
            steel = mat(12.5e-6, 208e3, 0.3);
            T = struct('inner', 60, 'outer', 80, 'liner', 80, 'housing', 80);
            thick = struct('outer', [30 40], 'D_out', 216, 'housing', steel);
            whole = gbd.therm.play(roller([60 90]), T, thick);
            thick.liner = struct('D', 186, 'fit', [500 500], 'mat', steel);
            joined = gbd.therm.play(roller([60 90]), T, thick);
            tc.verifyEqual(joined.c_min, whole.c_min, 'RelTol', 1e-9);
        end

        function testLinerCarriesTheRingToo(tc)
            % the ring presses the liner outwards, so that the housing carries both. Reference:
            % the thick-walled cylinders of ring, liner and housing solved as two equations in
            % another program. The liner alone, at 20 °C, would press with 2.627 MPa
            [brg, fit] = earlierBearing();
            [fit.outer, fit.liner.fit] = deal([40 40], [120 120]);
            T = struct('inner', 20, 'outer', [20; 100], 'liner', [20; 95], 'housing', [20; 80]);
            p = gbd.therm.play(brg, T, fit);
            tc.verifyEqual(p.boss.p, [1 1] .* [4.02721837; 1.46902849], 'RelTol', 1e-6);
            tc.verifyEqual(p.terms.outer_fit, [1 1] .* [14.60427352; 3.52931898], 'RelTol', 1e-6);
            tc.verifyEqual(p.boss.eq_outer(1), 4.02721837 * 2 / (1 - (93 / 108)^2), 'RelTol', 1e-6);
            alone = gbd.therm.seat([180 186], 216, [120 120], struct('inner', 20, 'outer', 20), ...
                struct('inner', fit.liner.mat, 'outer', fit.housing));
            tc.verifyEqual(alone.p(1), 2.62727436, 'RelTol', 1e-6);
            % one more µm of the liner, at 20 °C, does what the two numbers say
            more = fit;
            more.liner.fit = [121 121];
            q = gbd.therm.play(brg, T, more);
            tc.verifyEqual(q.boss.eq_outer(:, 1) - p.boss.eq_outer(:, 1), p.boss.eq_per_um * [1; 1], 'RelTol', 1e-6);
            tc.verifyEqual(q.boss.I(:, 1) - p.boss.I(:, 1), p.boss.per_um, 'RelTol', 1e-6);
            % a ring with clearance leaves the liner as it is alone
            fit.outer = [-60 -60];
            p = gbd.therm.play(brg, struct('inner', 20, 'outer', 20), fit);
            tc.verifyEqual(p.boss.p, alone.p, 'RelTol', 1e-12);
            tc.verifyEqual(p.boss.eq_outer, alone.eq_outer, 'RelTol', 1e-12);
        end

        function testUnknownTemperatureGivesNoNumber(tc)
            % a housing or a liner of unknown temperature leaves no clearance and no fit known
            [brg, fit, T] = earlierBearing();
            for f = {'housing', 'liner'}
                t = T;
                t.(f{1}) = nan(2, 1);
                p = gbd.therm.play(brg, t, fit);
                tc.verifyTrue(all(isnan([p.c_min; p.c_max; p.outer.gap; p.outer.I(:); p.boss.p(:); p.boss.gap])), f{1});
                for kind = {'play', 'outer_fit'}
                    v = gbd.therm.verdict(kind{1}, p, name(), 60);
                    tc.verifyEqual(v.state, 'not_evaluated', kind{1});
                end
            end
        end

        % ---- rotation
        function testRotationWidensRingAndShaft(tc)
            % a ring 50/60 on a hollow shaft 30/50, both of steel, at 20,900 rpm: the equation of
            % equilibrium of a turning disc solved by finite differences in another program
            steel = turning();
            ring = gbd.therm.spin(50, 60, steel, 20900);
            shaft = gbd.therm.spin(30, 50, steel, [20900; 0]);
            tc.verifyEqual([ring.bore, ring.out, ring.hoop], [7.77496, 7.37224, 32.03283], 'RelTol', 1e-5);
            tc.verifyEqual([shaft.bore, shaft.out, shaft.hoop], [3.03925, 2.69243, 20.86953; 0 0 0], 'RelTol', 1e-5);
            % a solid disc: at the centre half the stress of one with a tiny hole
            pin = gbd.therm.spin(1e-6, 50, steel, 20900);
            tc.verifyEqual(gbd.therm.spin(0, 50, steel, 20900).hoop, pin.hoop / 2, 'RelTol', 1e-9);
            % the fit loses the difference, the clearance what the raceway gains, and what is
            % left of the fit still presses
            brg = struct('type', 'roller', 'd', 50, 'D', 90, 'Di', 60, 'De', 80, 'Dw', 10, 'S0', [40 60], 'E', 206000);
            fit = struct('inner', [10 20], 'bore', 30, 'shaft', steel);
            T = struct('inner', 20, 'outer', 20, 'n', [0; 20900]);
            p = gbd.therm.play(brg, T, fit);
            tc.verifyEqual(p.inner.I(2, :) - p.inner.I(1, :), -5.08253 * [1 1], 'RelTol', 1e-5);
            tc.verifyEqual(p.terms.turn, [0; 7.37224], 'RelTol', 1e-5);
            still = gbd.therm.seat([30 50], 60, [10 20] - 5.08253, struct('inner', 20, 'outer', 20), ...
                struct('inner', steel, 'outer', steel));
            tc.verifyEqual(p.terms.inner_fit(2, 2), still.dD_out(1), 'RelTol', 1e-5);
            tc.verifyEqual(p.inner.eq_outer(2, :), still.eq_outer + 32.03283, 'RelTol', 1e-5);
            % rollers that run on the shaft itself: its outside is the raceway
            p = gbd.therm.play(brg, T, struct('bore', 30, 'shaft', steel));
            tc.verifyEqual(p.terms.turn, [0; gbd.therm.spin(30, 60, steel, 20900).out], 'RelTol', 1e-12);
        end

        function testRotationInWords(tc)
            % a ring that only the rotation loosens: the words name it, the remedy just holds
            brg = struct('type', 'roller', 'd', 50, 'D', 90, 'Di', 60, 'De', 80, 'Dw', 10, 'S0', [40 60], 'E', 206000);
            T = struct('inner', 20, 'outer', 20, 'n', 20900);
            fit = struct('inner', [2 12], 'bore', 30, 'shaft', turning());
            v = told(tc, 'inner_fit', gbd.therm.play(brg, T, fit), 'finding');
            tc.verifySubstring(v.msg_en, 'rotation');
            tc.verifySubstring(v.msg_tr, 'Dönüş');
            fit.inner = [5.2 12];
            told(tc, 'inner_fit', gbd.therm.play(brg, T, fit), 'pass');
            told(tc, 'play', gbd.therm.play(brg, T, fit), 'pass');
        end

        function testPageCountsTheRotation(tc)
            % the bearings of the page: the speed of the table loosens the inner ring, a blank
            % speed does not
            M = gbd.calc.thermal.readTables(gbd.calc.defaults(gbd.calc.thermal.spec()));
            x = struct('class', 'CN', 'liner', 0, 'liner_pm', 0, 'held', true, 'room', 1);
            T = 20 * ones(2, numel(M.N.id));
            E = gbd.calc.thermal.expansions(M, x);
            e = E(find(strcmp({E.kind}, 'inner_fit'), 1));
            b = M.bearings(e.k);
            r = e.at(T, [0; 1]);
            tc.verifyGreaterThan(b.n_rpm, 0);
            tc.verifyLessThan(r.inner.I(2, 1), r.inner.I(1, 1));
            tc.verifyEqual(r.inner.I(1, 1), b.Ilo_um, 'AbsTol', 1e-9);
            M.bearings(e.k).n_rpm = NaN;
            E = gbd.calc.thermal.expansions(M, x);
            r = E(find(strcmp({E.kind}, 'inner_fit'), 1)).at(T, [0; 1]);
            tc.verifyEqual(r.inner.I(2, 1), b.Ilo_um, 'AbsTol', 1e-9);
        end

        % ---- shaft
        function testFloat(tc)
            % 300 mm of steel at 140 °C in aluminium at 120 °C: 0.4428 - 0.645 mm
            s = struct('L', 300, 'alpha_shaft', 12.3e-6, 'alpha_housing', 21.5e-6, 'room', 0.5);
            f = gbd.therm.float(s, struct('shaft', [140; -40], 'housing', [120; -40]));
            tc.verifyEqual(f.travel, [0.4428 - 0.645; 300 * 9.2e-6 * 60], 'AbsTol', 1e-9);
            tc.verifyEqual(f.margin, 0.5 - abs(f.travel), 'AbsTol', 1e-12);
            % the same shaft in three pieces, the middle one hotter
            s.L = [100 100 100];
            f = gbd.therm.float(s, struct('shaft', [140 170 140], 'housing', 120));
            tc.verifyEqual(f.shaft, 0.4428 + 0.0369, 'AbsTol', 1e-9);
            s = rmfield(s, 'room');
            f = gbd.therm.float(s, struct('shaft', 140, 'housing', 120));
            tc.verifyTrue(isnan(f.margin));
            tc.verifyError(@() gbd.therm.float(s, struct('shaft', [1 2], 'housing', 1)), 'gbd:therm:temperature');
        end

        function testTemperaturesOfOneLength(tc)
            tc.verifyError(@() gbd.therm.backlash(firstStage(), struct('frame', [20; 30], ...
                'gear1', [20; 30; 40], 'gear2', 20), []), 'gbd:therm:temperature');
            tc.verifyError(@() gbd.therm.backlash(firstStage(), struct('frame', 20, 'gear1', 20), []), ...
                'gbd:therm:temperature');
            tc.verifyError(@() gbd.therm.play(struct('type', 'needle', 'd', 1, 'D', 2), ...
                struct('inner', 20, 'outer', 20), struct()), 'gbd:therm:play');
        end

        function testElasticConstants(tc)
            for id = {'carb_steel', 'nitr_steel', 'bearing_steel', 'a357'}
                m = gbd.therm.elastic(id{1});
                tc.verifyEqual(gbd.cad.material(id{1}).id, m.id);
                tc.verifyGreaterThan([m.E m.nu], [5e4 0.2]);
                tc.verifyTrue(hasOpenSource(m.source_en, m.source_url, m.read_date), id{1});
                tc.verifyNotEmpty(m.source_tr);
                tc.verifyNotEmpty(m.source_en);
            end
            tc.verifyEqual(gbd.therm.elastic('a357').limit, 240 / 1.25);
            tc.verifyTrue(isnan(gbd.therm.elastic('carb_steel').limit));
            tc.verifyError(@() gbd.therm.elastic('cheese'), 'gbd:therm:material');
        end

        % ---- the words
        function testBacklashInWords(tc)
            T = struct('frame', [20; -40; -40], 'gear1', [20; -40; 0], 'gear2', [20; -40; 0]);
            tol = tolerances([-70 30 -90 40], 10, [12 14]);
            b = gbd.therm.backlash(firstStage(), T, tol);
            v = told(tc, 'backlash', b, 'pass');
            tc.verifyEqual(v.value, min(b.j_min));
            tc.verifyEqual(v.at, 3);
            tc.verifySubstring(v.relation_en, 'rw2 α2 ΔT2)');
            % teeth too thick for hot gears in a cold housing: the advice opens the backlash
            tol.Es1 = -20;
            tol.Es2 = -20;
            b = gbd.therm.backlash(firstStage(), T, tol);
            tc.assertLessThan(min(b.j_min), 0);
            v = told(tc, 'backlash', b, 'finding');
            tc.verifySubstring(v.msg_tr, 'sıkışıyor');
            tc.verifySubstring(v.msg_en, 'The temperature reduces this backlash');
            tol.Es1 = tol.Es1 - 1000 * numberIn(v.action_en);
            better = gbd.therm.backlash(firstStage(), T, tol);
            tc.verifyGreaterThanOrEqual(min(better.j_min), 0);
            tc.verifyLessThan(min(better.j_min), 0.001);
            % also for a limit above zero
            v = gbd.therm.verdict('backlash', better, name(), 0.02);
            tc.verifyEqual(v.state, 'finding');
            tol.Es2 = tol.Es2 - 1000 * numberIn(v.action_en);
            better = gbd.therm.backlash(firstStage(), T, tol);
            tc.verifyGreaterThanOrEqual(min(better.j_min), 0.02 - 1e-9);
            % jammed by its own tolerances: the temperature is not blamed
            tol.Es1 = 40;
            tol.Es2 = 40;
            v = told(tc, 'backlash', gbd.therm.backlash(firstStage(), struct('frame', 20, 'gear1', 20, ...
                'gear2', 20), tol), 'finding');
            tc.verifySubstring(v.msg_tr, 'sıcaklık değil');
            told(tc, 'backlash', gbd.therm.backlash(firstStage(), T, []), 'not_evaluated');
            T.gear1(2) = NaN;               % one temperature is not known: nothing is passed
            told(tc, 'backlash', gbd.therm.backlash(firstStage(), T, tol), 'not_evaluated');
        end

        function testBearingInWords(tc)
            [brg, fit, T] = earlierBearing();
            told(tc, 'play', gbd.therm.play(brg, T, fit), 'pass');
            brg.S0 = [30 60];
            p = gbd.therm.play(brg, T, fit);
            v = told(tc, 'play', p, 'finding');
            tc.verifyEqual(v.at, 1);
            tc.verifySubstring(v.msg_tr, 'İç bileziğin mile sıkı geçmesi');
            % a bearing of the class asked for keeps its clearance
            brg.S0 = numberIn(v.action_en) + [0.1 30];
            told(tc, 'play', gbd.therm.play(brg, T, fit), 'pass');
            % without its class the page says how large it must be
            brg.S0 = [];
            q = gbd.therm.play(brg, T, fit);
            tc.verifyEqual(q.needed, p.needed);
            v = told(tc, 'play', q, 'not_evaluated');
            tc.verifyGreaterThanOrEqual(numberIn(v.action_en), max(p.needed));
            tc.verifyEqual(numberIn(v.action_en), max(p.needed), 'RelTol', 0.01);
            fit.inner = [NaN 54];
            told(tc, 'play', gbd.therm.play(brg, T, fit), 'not_evaluated');
        end

        function testRingsInWords(tc)
            [brg, fit, T] = earlierBearing();
            % the inner ring: tight; then loose on a light fit when it is hotter than the shaft
            told(tc, 'inner_fit', gbd.therm.play(brg, T, fit), 'pass');
            fit.inner = [2 20];
            T.shaft = T.inner - [0; 10];
            v = told(tc, 'inner_fit', gbd.therm.play(brg, T, fit), 'finding');
            tc.verifySubstring(v.msg_en, 'The temperature reduces this interference');
            fit.inner = fit.inner + numberIn(v.action_en) + 0.01;
            told(tc, 'inner_fit', gbd.therm.play(brg, T, fit), 'pass');
            fit.inner = [NaN NaN];
            told(tc, 'inner_fit', gbd.therm.play(brg, T, fit), 'not_evaluated');

            % the outer ring straight in the aluminium: the answer is a liner
            bare = struct('outer', [-28 6], 'D_out', 216, 'housing', fit.housing);
            p = gbd.therm.play(brg, T, bare);
            v = told(tc, 'outer_fit', p, 'finding', 60);
            tc.verifySubstring(v.action_tr, 'çelik gömlek');
            tc.verifyEqual(v.value, p.outer.gap(2), 'AbsTol', 1e-9);
            told(tc, 'outer_fit', p, 'not_evaluated');
            told(tc, 'outer_fit', p, 'pass', 1000);
            % in a liner, or too loose at 20 °C already, a tighter seat
            fit.outer = [-90 -60];
            p = gbd.therm.play(brg, T, fit);
            v = told(tc, 'outer_fit', p, 'finding', 60);
            tc.verifySubstring(v.relation_en, 'liner');
            tc.verifySubstring(v.action_tr, 'Gömleği kalınlaştır');
            fit.outer = fit.outer + numberIn(v.action_en);
            told(tc, 'outer_fit', gbd.therm.play(brg, T, fit), 'pass', 60);
            fit.outer = [150 180];
            told(tc, 'outer_fit', gbd.therm.play(brg, T, fit), 'pass', 60);
            fit.outer = [NaN NaN];
            told(tc, 'outer_fit', gbd.therm.play(brg, T, fit), 'not_evaluated', 60);
            tc.verifyError(@() gbd.therm.verdict('inner_fit', gbd.therm.play(brg, T, bare), name()), ...
                'gbd:therm:verdict');
            tc.verifyError(@() gbd.therm.verdict('colour', p, name()), 'gbd:therm:verdict');
        end

        function testLinerInWords(tc)
            [~, fit, T] = earlierBearing();
            mats = struct('inner', fit.liner.mat, 'outer', fit.housing);
            T = struct('inner', T.liner, 'outer', T.housing);
            liner = @(I) gbd.therm.seat([180 186], 216, I, T, mats);
            limit = gbd.therm.elastic('a357').limit;
            told(tc, 'seat', liner(fit.liner.fit), 'pass', limit);
            told(tc, 'seat', liner(fit.liner.fit), 'not_evaluated');
            told(tc, 'seat', liner([NaN NaN]), 'not_evaluated', limit);
            % loose when hot: the interference asked for just holds
            v = told(tc, 'seat', liner([100 150]), 'finding', limit);
            tc.verifySubstring(v.msg_tr, 'gevşiyor');
            told(tc, 'seat', liner(numberIn(v.action_en) + [0.1 50]), 'pass', limit);
            % too tight when cold: the interference allowed just stays under the limit
            v = told(tc, 'seat', liner([1000 1060]), 'finding', limit);
            tc.verifyEqual(v.unit, 'MPa');
            tc.verifyGreaterThan(v.value, limit);
            told(tc, 'seat', liner(numberIn(v.action_en) - [60 0]), 'pass', limit);
            % both at once: no interference helps, the message says what does
            v = told(tc, 'seat', liner([100 1060]), 'finding', limit);
            tc.verifySubstring(v.action_tr, 'et kalınlığını artır');
            v = told(tc, 'seat', liner([100 150]), 'finding', 30);
            tc.verifySubstring(v.action_tr, 'et kalınlığını artır');
        end

        function testFloatInWords(tc)
            s = struct('L', 300, 'alpha_shaft', 12.3e-6, 'alpha_housing', 21.5e-6, 'room', 0.5);
            T = struct('shaft', [140; -40], 'housing', [120; -40]);
            told(tc, 'float', gbd.therm.float(s, T), 'pass');
            s.room = 0.1;
            v = told(tc, 'float', gbd.therm.float(s, T), 'finding');
            tc.verifyEqual(v.value, 0.2022, 'AbsTol', 1e-9);
            s.room = numberIn(v.action_en);
            told(tc, 'float', gbd.therm.float(s, T), 'pass');
            told(tc, 'float', gbd.therm.float(rmfield(s, 'room'), T), 'not_evaluated');
        end

        % ---- designs
        function testEveryArchitecture(tc, arch)
            % the meshes and main bearings of a design of each architecture, from a cold night
            % to hot running: every one gets its numbers and its words
            res = designCase(arch);
            cast = both('a357', 21.5e-6);
            for set = gbd.calc.stack.designSets(res)
                q = set.values;
                carrier = isfield(q, 'alphaH');
                mesh = struct('z1', q.z1, 'z2', q.z2, 'mn', q.mn_mm, 'alpha_n', q.alphan_deg, 'beta', ...
                    q.beta_deg, 'x1', q.x1, 'x2', q.x2, 'internal', strcmp(q.pair_type, 'internal'), ...
                    'alpha_frame', 21.5e-6, 'alpha1', 11.9e-6, 'alpha2', 11.9e-6);
                if carrier
                    mesh.alpha_frame = q.alphaH;
                end
                tol = tolerances([q.Esns1_um q.Tsn1_um q.Esns2_um q.Tsn2_um], q.Aa_um, [q.Fr1_um q.Fr2_um]);
                b = gbd.therm.backlash(mesh, struct('frame', [-40; 20; 118], 'gear1', [-40; 20; 145], ...
                    'gear2', [-40; 20; 145]), tol);
                tc.verifyTrue(all(isfinite([b.j_min; b.j_max])), set.label_en);
                tc.verifyEqual(b.dj(2), 0, 'AbsTol', 1e-12, set.label_en);
                v = gbd.therm.verdict('backlash', b, {set.label_tr, set.label_en});
                tc.verifySubstring(v.msg_tr, set.label_tr);
                tc.verifyTrue(any(strcmp(v.state, {'pass', 'finding'})));
            end
            for q = gbd.arch.parts(res).bearings
                D = gbd.cad.rule('bearing_D_slope') * q.d + gbd.cad.rule('bearing_D_offset');
                type = 'roller';
                if strcmp(q.type, 'QJ')
                    type = 'ball';
                end
                bore = gbd.calc.fits.ring(q.d, 'bore', 'P5');
                class = gbd.calc.fits.seat('bore', q.d, 'rotating', type, NaN).class;
                tc.assertNotEmpty(class, q.label_en);
                F = gbd.calc.fits.fit(q.d, [bore.upper bore.lower], class, []);
                fit = struct('inner', -[F.P20max F.P20min], 'outer', [-28 7], 'D_out', D + 36, 'housing', cast, ...
                    'liner', struct('D', D + 6, 'fit', 3.6 * (D + 6) + [0 60], 'mat', both('nitr_steel', 12.3e-6)));
                p = gbd.therm.play(struct('type', type, 'd', q.d, 'D', D, 'S0', [100 140]), ...
                    struct('inner', [-40; 142], 'outer', [-40; 137], 'liner', [-40; 132], 'housing', [-40; 120]), fit);
                tc.verifyTrue(all(isfinite([p.c_min; p.c_max])), q.label_en);
                tc.verifyTrue(all(p.c_min < p.c_max), q.label_en);
                for kind = {'play', 'inner_fit', 'outer_fit'}
                    v = gbd.therm.verdict(kind{1}, p, {q.label_tr, q.label_en}, 80 * strcmp(kind{1}, 'outer_fit'));
                    tc.verifySubstring(v.msg_en, q.label_en);
                    tc.verifyTrue(any(strcmp(v.state, {'pass', 'finding'})), [q.label_en ' ' kind{1}]);
                end
                v = gbd.therm.verdict('seat', p.boss, {q.label_tr, q.label_en}, cast.limit);
                tc.verifyTrue(any(strcmp(v.state, {'pass', 'finding'})), q.label_en);
            end
        end
    end
end

function v = told(tc, kind, r, state, varargin)
% The verdict on r, checked: its state, both languages, the action where one is due, terms that
% add up to the value, and no format sign or symbol in source form left in a text.
v = gbd.therm.verdict(kind, r, name(), varargin{:});
what = [kind ' ' state ': ' v.msg_en];
tc.verifyEqual(v.state, state, what);
gbd.calc.check(kind, name(), v.state, v.value, v.limit, v.unit, {v.msg_tr, v.msg_en});
for f = {'msg', 'about', 'relation', 'source', 'action'}
    for lang = {'_tr', '_en'}
        text = v.([f{1} lang{1}]);
        tc.verifyEqual(isempty(text), strcmp(f{1}, 'action') && strcmp(state, 'pass'), [what ' ' f{1}]);
        tc.verifyEmpty(regexp(text, '%|NaN|;', 'match', 'once'), text);
        tc.verifyEmpty(notationLeaks(text), text);
    end
end
tc.verifySubstring(v.msg_tr, 'Birinci çift');
tc.verifySubstring(v.msg_en, 'First pair');
if ~isnan(v.value) && ~strcmp(v.unit, 'MPa')
    tc.verifyEqual(sum([v.terms.value]), v.value, 'AbsTol', 1e-9, what);
end
end

function x = numberIn(text)
% The first number of an English text that stands before a unit.
x = str2double(strrep(regexp(text, '[\d.,]+(?= (mm|µm|MPa))', 'match', 'once'), ',', ''));
end

function n = name()
n = {'Birinci çift', 'First pair'};
end

function m = mat(alpha, E, nu)
m = struct('alpha', alpha, 'E', E, 'nu', nu);
end

function m = turning()
% A steel with a density, for parts that turn.
m = struct('alpha', 12.5e-6, 'E', 206000, 'nu', 0.3, 'rho', 7850);
end

function m = both(id, alpha)
% The elastic constants of a material with its expansion.
m = gbd.therm.elastic(id);
m.alpha = alpha;
end

function m = firstStage()
% The first stage of the T700 example, steel gears in an A357 housing.
m = struct('z1', 31, 'z2', 110, 'mn', 2, 'alpha_n', 20, 'beta', 15, 'x1', 0, 'x2', 0, 'internal', false, ...
    'alpha_frame', 21.5e-6, 'alpha1', 11.9e-6, 'alpha2', 11.9e-6);
end

function t = tolerances(E, Aa, Fr)
t = struct('Es1', E(1), 'Ts1', E(2), 'Es2', E(3), 'Ts2', E(4), 'Aa', Aa, 'Fr1', Fr(1), 'Fr2', Fr(2));
end

function b = roller(S0)
b = struct('type', 'roller', 'd', 120, 'D', 180, 'S0', S0);
end

function [brg, fit, T] = earlierBearing()
% The NU1024 of the propeller shaft of the T700 example in its liner: cold soak and
% maximum continuous power. Its outer ring and liner have one temperature there.
steel = mat(12.3e-6, 205e3, 0.29);
brg = struct('type', 'roller', 'd', 120, 'D', 180, 'S0', [100 140], 'De', 156, 'Di', 135, 'Dw', 15, ...
    'alpha', 12.3e-6, 'E', 205e3, 'nu', 0.29);
fit = struct('inner', [24 54], 'bore', 100, 'share', 0.8, 'outer', [0 0], 'D_out', 216, ...
    'housing', mat(21.5e-6, 72e3, 0.33), 'liner', struct('D', 186, 'fit', [667 727], 'mat', steel));
T = struct('inner', [-40; 137], 'roller', [-40; 134.5], 'outer', [-40; 132], 'liner', [-40; 132], ...
    'housing', [-40; 120]);
end
