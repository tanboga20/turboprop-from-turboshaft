classdef HousingSizeTest < matlab.unittest.TestCase
    %HOUSINGSIZETEST How thick the housing gets: the casting, the warm metal, the search and the made plan.
    %   Everything here is checked by hand; the solutions with finite elements are in HousingFeaTest.

    methods (Test)
        function testWallComesOutThinner(tc)
            % ISO 8062-3:2023, Table 7, grade 11: up to 10 mm the grade is 11 - 3 + 1 = 9 with 1.5 mm in all,
            % up to 16 mm 10 with 2.2, up to 25 mm 11 with 3.2, up to 40 mm 12 with 5,
            % up to 63 mm 12 with 5.6; a wall above 63 mm keeps the value of 63 mm
            tc.verifyEqual(gbd.cad.rule('cast_dctg'), 11);
            tc.verifyEqual(gbd.cad.castTolerance([5 10 10.5 16 20 25 30; 40 40.1 63 63.1 100 9.99 16.1]), ...
                [0.75 0.75 1.1 1.1 1.6 1.6 2.5; 2.5 2.8 2.8 2.8 2.8 0.75 1.6], 'AbsTol', 1e-12);
            % many wall sets at once, one a row, each with the ring at the end of its own nose
            t = [5 5 8 26 30 10 10 10 6; 5 6 7 12 5 10 10 10 9; 12 30 14 5.5 9 10 16 10 10];
            grown = gbd.calc.housingfea.thinGrowth(t);
            for k = 1:3
                tc.verifyEqual(grown(k, :), gbd.calc.housingfea.thinGrowth(t(k, :)), 'AbsTol', 1e-12);
            end
            tc.verifyEqual(grown(2, 5), (12 / 10.9)^2, 'AbsTol', 1e-12, 'no ring: as thick as the nose');
            tc.verifyEqual(grown(3, 5), (9 / 8.25)^2 * 5.5 / 4.75, 'AbsTol', 1e-12);
        end

        function testWarmMetalBearsLess(tc)
            s = gbd.calc.housingfea.strengthAt(24);
            tc.verifyEqual([s.Rm, s.Rp, s.amplitude], [1 1 29.6], 'AbsTol', 1e-12);
            s = gbd.calc.housingfea.strengthAt(100);
            tc.verifyEqual([s.Rm, s.Rp], [46 / 52, 39 / 42], 'AbsTol', 1e-12);
            s = gbd.calc.housingfea.strengthAt(124.5);                     % halfway to 149 °C
            tc.verifyEqual([s.Rm, s.Rp], [34.5 / 52, 30 / 42], 'AbsTol', 1e-12);
            tc.verifyEqual([s.Rm_MPa, s.Rp_MPa], [310 240] .* [s.Rm, s.Rp], 'AbsTol', 1e-9);
        end

        function testEveryAlloyHasItsOwnStrength(tc)
            % WE43 keeps its strength where A357 has lost 40 %; ZE41 is the weakest of the three
            s = gbd.calc.housingfea.strengthAt(150, 'WE43');
            tc.verifyEqual([s.Rm_MPa, s.Rp_MPa, s.amplitude], [220 * 257 / 277, 172, 84 / 2 / 1.25], 'AbsTol', 1e-9);
            tc.verifyEqual(s.like, 'WE43');
            z = gbd.calc.housingfea.strengthAt(149, 'ZE41');
            tc.verifyEqual(z.Rm, 0.735, 'AbsTol', 1e-9);
            a = gbd.calc.housingfea.strengthAt(134);
            tc.verifyGreaterThan(gbd.calc.housingfea.strengthAt(134, 'WE43').Rm_MPa, a.Rm_MPa);
            tc.verifyLessThan(gbd.calc.housingfea.strengthAt(134, 'ZE41').Rm_MPa, a.Rm_MPa);
            % an alloy without curves of its own: the shares of its family, the amplitude by its strength
            b = gbd.calc.housingfea.strengthAt(134, 'A356');
            tc.verifyEqual({b.like, b.Rm}, {'A357', a.Rm});
            tc.verifyEqual(b.amplitude / a.amplitude, b.Rm_MPa / a.Rm_MPa, 'RelTol', 1e-9);
            tc.verifyEqual(gbd.calc.housingfea.strengthAt(134, 'EV31').like, 'ZE41');
            res = designCase('M1');
            tc.verifyEqual(gbd.calc.housingfea.alloyOf(res), 'A357');
            res.R.in.mat.housing = 'WE43';
            tc.verifyEqual(gbd.calc.housingfea.alloyOf(res), 'WE43');
        end

        function testAllowedKUsesTheRating(tc)
            % the pitting safety goes with 1/sqrt(K), the root safety with 1/K
            K = gbd.calc.housingfea.allowedK([1.15 1.15 1.2], [1.1 1.5 NaN], [2.8 1.4 NaN], 1, 1.4);
            tc.verifyEqual(K, [1.15 * 1.21, 1.15, 1.2], 'AbsTol', 1e-12);
        end

        function testResonanceCountsThreePercentMoreSpeed(tc)
            [margin, mode, exc, gap] = gbd.calc.housingfea.resonance([102; 200], [100 180]);
            tc.verifyEqual([margin, mode, exc], [0 1 1]);
            tc.verifyEqual(gap(2, 2), 100 * (200 / 185.4 - 1), 'RelTol', 1e-9);
        end

        function testSearchFindsTheLightestByHand(tc)
            % one zone, one condition: a stress of 2.25 times what it may be at 6 mm, that goes with t^-2 and with the
            % thinnest the casting may be: ((6 - 0.75) / (t - 0.75))^2 * 2.25 <= 1 gives t >= 8.625 mm
            M = problem();
            [t, use] = gbd.calc.housingfea.sizingSearch(M, 5 * ones(1, 9), 30 * ones(1, 9), 1);
            tc.verifyEqual(t(1), 9);
            tc.verifyLessThanOrEqual(max(use), 1);
            tc.verifyEqual(use(1), 2.25 * (5.25 / 8.25)^2, 'RelTol', 1e-9);
            % what no condition holds goes to the thinnest wall
            tc.verifyEqual(t(2), 5);
            [~, kg] = gbd.calc.housingfea.sizingRate(M, t);
            tc.verifyEqual(kg, 10 + 3 * 0.5 - 1 * 0.2, 'AbsTol', 1e-12);
            % a tilt of 1.1 times what it may be: a quarter of it is the second zone and goes with t^-2, the rest stays:
            % 1.1 * (3/4 + (6 / t)^2 / 4) <= 1 gives 7.52 mm, and a thicker first zone does nothing for it
            M.use(2) = 1.1;
            [t, use] = gbd.calc.housingfea.sizingSearch(M, 5 * ones(1, 9), 30 * ones(1, 9), 1);
            tc.verifyEqual(t([1 2]), [9 8]);
            tc.verifyEqual(use(2), 1.1 * (0.75 + (6 / 8)^2 / 4), 'RelTol', 1e-9);
            % what the walls do not change is too much alone: no thickness holds it
            M.use(2) = 1.4;
            [~, use] = gbd.calc.housingfea.sizingSearch(M, 5 * ones(1, 9), 30 * ones(1, 9), 1);
            tc.verifyGreaterThan(use(2), 1.4 * 0.75);
        end

        function testRibsLeaveRoomForTheOil(tc)
            % the narrowest drilling of 5 mm, 5 mm of metal and 3 mm of air on both sides
            tc.verifyEqual(gbd.cad.oil.ribRoom(), 21);
            % a rib that needs 8.625 mm for its stress (as by hand above), 9 mm on the steps, and may be as thick as the
            % nose less 10 mm: the nose is 19 mm thick, though no stress asks for it
            M = problem();
            [M.t, M.free] = deal([6 6 30 6 6 6 6 6 6], ismember(1:9, [4 9]));
            [M.zone, M.per_mm, M.e] = deal([9 NaN], [0 0 0 0.5 0 0 0 0 0.2], zeros(2, 9));
            M.e(1, 9) = -2;
            M.room = [-10 1];
            t = gbd.calc.housingfea.sizingSearch(M, [5 5 5 15 5 5 5 5 5], 30 * ones(1, 9), 1);
            tc.verifyEqual(t([4 9]), [19 9]);
            M.room = [];                                          % without that condition both are as thin as they may be
            t = gbd.calc.housingfea.sizingSearch(M, [5 5 5 15 5 5 5 5 5], 30 * ones(1, 9), 1);
            tc.verifyEqual(t([4 9]), [15 9]);
        end

        function testReasonIsTheConditionTheWallHolds(tc)
            % the first condition is nearer to its limit, but the walls hardly touch it: 0.5 mm less take 0.0001 of it.
            % The second one has 0.1 left and loses half of that and more: 0.9 * (6 / 5.5)^2 = 1.07
            M = problem();
            [M.use, M.zone, M.judged] = deal([0.99 0.9], [NaN NaN], [true true]);
            [M.t, M.free] = deal(6 * ones(1, 9), (1:9) <= 2);
            M.e = zeros(2, 9);
            [M.e(1, 1), M.e(2, 1)] = deal(-0.0005, -2);
            tc.verifyEqual(gbd.calc.housingfea.sizingWhy(M, 5 * ones(1, 9)), [2 zeros(1, 8)]);
            M.t(1) = 5;
            tc.verifyEqual(gbd.calc.housingfea.sizingWhy(M, 5 * ones(1, 9)), zeros(1, 9));
        end

        function testTiltIsTheSumOfItsZones(tc)
            [part, P] = gbd.calc.housingfea.tiltParts([-0.5 -1 0.2 0 0 0 0 0 0]);
            tc.verifyEqual(part, [0.25 0.5 -0.1 0 0 0 0 0 0], 'AbsTol', 1e-12);
            tc.verifyEqual(P, 2);
            % more than all of it: the power is larger, and nothing is left that the walls do not change
            [part, P] = gbd.calc.housingfea.tiltParts([-1 -2 0 0 0 0 0 0 0]);
            tc.verifyEqual([sum(part), P], [1 3], 'AbsTol', 1e-12);
        end

        function testCrownHelpsAMeshOfTwoShafts(tc)
            % a small crown takes from the load at the end of a tilted tooth; the best one is no worse than it
            H = struct('over', 1.3, 'meshes', struct('a', 'input', 'b', 'mid', 'width', 60, 'dir', 0, 'w', 200, 'c', 20, ...
                'KHb', 1.15, 'SH', 1.02, 'SF', 1.6, 'f', 0, 'helix', 0, 'crown', 0));
            A = struct('f_um', 12, 'X', [], 'on', []);
            plain = gbd.calc.housingfea.corrections(H, A, 1, 1.4, NaN);
            H.meshes.crown = 3;
            T = gbd.calc.housingfea.corrections(H, A, 1, 1.4, NaN);
            tc.verifyEqual(T.crown, 3);
            tc.verifyLessThan(T.real, plain.real);
            tc.verifyLessThanOrEqual(plain.K, T.real + 1e-6);
        end

        function testWorstGapsMakeTheCrownLarger(tc)
            % a mesh of two shafts that the housing does not tilt in the middle of the gaps, 40 um at their worst ends
            H = struct('over', 1, 'meshes', struct('a', 'input', 'b', 'mid', 'width', 60, 'dir', 0, 'w', 400, 'c', 20, ...
                'KHb', 1.15, 'SH', 1.4, 'SF', 2, 'f', 0, 'helix', 0, 'crown', 0));
            A = struct('f_um', 0, 'X', [], 'on', []);
            W = struct('f_um', [-40; 40], 'X', [], 'f', []);
            plain = gbd.calc.housingfea.corrections(H, A, 1.25, 1.5, NaN);
            T = gbd.calc.housingfea.corrections(H, A, 1.25, 1.5, NaN, W);
            tc.verifyEqual([plain.SH_w plain.SF_w], [NaN NaN]);
            tc.verifyLessThan(T.SH_w, T.SH);
            tc.verifyGreaterThan(T.crown, plain.crown);
            tc.verifyGreaterThan(T.allowed_w, T.allowed);
        end

        function testCrownReachesTheMadePlan(tc)
            res = designCase('M1');
            res.detail = struct('helix', struct('a', 'input', 'b', 'mid', 'um', 6, 'crown', 3));
            P = gbd.cad.partPlan(res);
            g = P.parts(strcmp({P.parts.id}, 'pinion')).gear;
            tc.verifyEqual([g.helix, g.crown], [0.006 0.003], 'AbsTol', 1e-12);
            H = gbd.calc.housingfea.designHousing(res, false, false);
            e = H.meshes(isfinite([H.meshes.dir]));
            tc.verifyEqual([e(1).helix, e(1).crown], [6 3]);
        end

        function testZonesReachTheMadePlan(tc)
            res = designCase('M1');
            t0 = gbd.cad.partPlan(res);
            res.detail = struct('walls', struct('shell', 6, 'rear', 7, 'front', 9, 'nose', 10, 'tip', 12, 'hub', 6), ...
                'ribs', struct('n', [], 't', 8, 'L', []));
            P = gbd.cad.partPlan(res);
            z = P.layout.cast.thick;
            tc.verifyEqual([z.shell, z.rear, z.front, z.nose, z.tip, z.hub], [6 7 9 10 12 6]);
            kg = @(Q) sum([Q.parts(contains({Q.parts.id}, 'housing')).mass_kg]);
            tc.verifyGreaterThan(kg(P), kg(t0));
            tc.verifyEmpty(setdiff({P.findings.code}, {t0.findings.code}));
        end

        function testAPlateWithoutRoomTurnsTheSearchBack(tc)
            % a plate 2 mm thicker than the room between the two stages of M3: the sizing gets the error from
            % which it turns back half the way, and not that of the drawing, which would end it
            res = designCase('M3');
            c = gbd.cad.partPlan(res).layout.cast;
            names = gbd.calc.housingfea.zoneNames();
            walls = [cellfun(@(z) c.thick.(z), names(1:7)), NaN, 8];
            walls(7) = walls(7) + 2 * (c.relief(4) - c.joint(2)) + 2;
            tc.verifyError(@() gbd.calc.housingfea.sizingRun(res, walls, 4), 'gbd:calc:housingfea:plan');
        end

        function testBoltsOfAThickFlangeHaveALength(tc)
            % the usual lengths go on however thick the flanges are: a list without a length for a bolt has no mass
            tc.verifyEqual(arrayfun(@(l) gbd.cad.plan.boltLength(l), [15 42 117.4 120 120.5 161 395 401 455]), ...
                [16 45 120 120 130 180 400 420 460]);
            P = gbd.cad.partPlan(designCase('M1'));
            housing = P.parts(strcmp({P.parts.kind}, 'housing'));
            for extra = [0 100 600]
                parts = housing;
                k = find(strcmp({parts(1).features.name}, 'Flange'));
                parts(1).features(k).args.z1 = parts(1).features(k).args.z1 + extra;
                H = gbd.cad.plan.hardware(parts, struct('hold', {}), struct('thread', 'M10', 'class', '8.8'), ...
                    struct('type', 'diaphragm', 'bolts', struct('thread', 'M12', 'n', 8, 'grip', [20 20] + extra)));
                tc.verifyEqual([numel([H.mass_kg]), numel([H.qty])], numel(H) * [1 1]);
                tc.verifyGreaterThan([H.mass_kg], 0);
                bolts = H(ismember({H.id}, {'joint_bolt', 'coupling_bolt', 'coupling_bolt2'}));
                long = cellfun(@(s) sscanf(regexprep(s, '^M\d+ x ', ''), '%f', 1), {bolts.size});
                tc.verifyGreaterThan(long, [bolts.grip_mm]);
                tc.verifyLessThan(long, [bolts.grip_mm] + 50);
            end
        end

        function testLongBoltHasAPlainShank(tc)
            % a bolt longer than 10 d or 200 mm is of ISO 4014 with the thread its table gives (M8 22 mm, M10 26 and 32 mm,
            % M16 57 mm); its shank is as thick as d and fills the flanges, the nut stands on the thread
            of = [8 80; 8 90; 10 100; 10 110; 10 130; 24 200; 16 220];
            [b, standard] = arrayfun(@(d, L) gbd.cad.plan.boltThread(d, L), of(:, 1), of(:, 2), 'UniformOutput', false);
            tc.verifyEqual([b{:}], [80 22 100 26 32 200 57]);
            tc.verifyEqual(cellfun(@(s) sscanf(s, 'ISO %d'), standard).', [4017 4014 4017 4014 4014 4017 4014]);
            P = gbd.cad.partPlan(designCase('M1'));
            housing = P.parts(strcmp({P.parts.kind}, 'housing'));
            k = find(strcmp({housing(1).features.name}, 'Flange'));
            housing(1).features(k).args.z1 = housing(1).features(k).args.z1 + 60;
            H = gbd.cad.plan.hardware(housing, struct('hold', {}), struct('thread', 'M8', 'class', '10.9'), struct('type', 'spline'));
            h = H(1);
            L = sscanf(h.size, 'M8 x %f');
            tc.verifyEqual(h.standard, 'ISO 4014');
            tc.verifyEqual(h.mass_kg, 7.85e-6 * (sqrt(3) / 2 * 169 * 5.3 + pi / 4 * (64 * (L - 22) + (8 - 0.6495 * 1.25)^2 * 22)), 'RelTol', 1e-9);
            tc.verifyLessThan(L - 22, h.grip_mm + 2 * 1.6);
            P.layout.hardware(strcmp({P.layout.hardware.id}, 'joint_bolt')) = h;      % and the parts list says so
            for lang = {'tr', 'en'}
                T = gbd.cad.bom(P, [], lang{1});
                tc.verifySubstring(T.name(T.id == "joint_bolt"), '22 mm');
                tc.verifyTrue(startsWith(T.part_no(T.id == "joint_bolt"), "ISO 4014 M8 x "));
            end
        end

        function testRingStandsAtTheEndOfTheNose(tc)
            % a zone tip thicker than the nose is a ring at the free end of the nose, twice as wide as the nose is thick
            res = designCase('M1');
            walls = struct('shell', 6, 'rear', 7, 'front', 9, 'nose', 10, 'tip', 10, 'hub', 6);
            res.detail = struct('walls', walls);
            plain = gbd.cad.partPlan(res);
            tc.verifyEmpty(ringsOf(plain));
            res.detail.walls.tip = 25;
            P = gbd.cad.partPlan(res);
            r = ringsOf(P);
            tc.assertNumElements(r, 1);
            H = gbd.calc.housingfea.designHousing(res, false, false);
            s = [];
            b = 2 * 10;                                  % twice as wide as the wall of the nose is thick
            for q = H.seats
                [~, at, z] = gbd.calc.housingfea.endRing(H, q);
                if at
                    s = q;
                    tc.verifyEqual(z, H.L + H.nose - [b 0], 'AbsTol', 1e-6);
                end
            end
            tc.assertNotEmpty(s);
            tc.verifyEqual(r.args.circles(3), s.D + 2 * 25, 'AbsTol', 1e-9);
            tc.verifyEqual([r.args.z0, r.args.z1], H.L + H.nose - [b 0], 'AbsTol', 1e-6);
            % behind the ring the seat lies in the wall of the nose
            names = gbd.calc.housingfea.zoneNames();
            [t, zone] = gbd.calc.housingfea.wallAt(H, [(s.D / 2 + 5) * [1 1]; 0 0; H.L + H.nose - [5, b + 2]]);
            tc.verifyEqual(names(zone), {'tip', 'nose'});
            tc.verifyEqual(t, [20 10]);
            % for the heat the metal round the seat counts with its mean: the ring over b of the length B
            seats = vertcat(P.layout.cast.walls.seats);
            seats = seats(hypot(seats(:, 1), seats(:, 2)) < 1e-6 & abs(seats(:, 5) + seats(:, 4) - H.L - H.nose) < 1e-6, :);
            tc.assertSize(seats, [1 5]);
            [t, zone] = gbd.cad.plan.bossWall(P.layout.cast, [0 0], seats(5) + seats(4) / 2);
            tc.verifyEqual(zone, 'tip');
            tc.verifyEqual(t, 10 + 15 * b / seats(4), 'RelTol', 1e-9);
            % by hand: the ring outside the metal round the screws that hold the outer ring of the bearing
            kg = @(Q) sum([Q.parts(contains({Q.parts.id}, 'housing')).mass_kg]);
            f = plain.parts(strcmp({plain.parts.id}, 'housing_front')).features;
            D = max(arrayfun(@(q) roundAt(q, H.L + H.nose - 5), f));
            tc.verifyGreaterThan(D, H.nose_d + 20);
            hand = 2.68e-6 * pi / 4 * ((s.D + 50)^2 - D^2) * b;
            tc.verifyEqual(kg(P) - kg(plain), hand, 'RelTol', 0.02);
        end

        function testNumberOfRibsReachesTheMadePlan(tc)
            % the search may take more ribs than the rule; the page saves both numbers
            res = designCase('M1');
            walls = table([5; 5; 5; 5; 5; 5; 5; 10; 6], 'VariableNames', {'after'});
            saved = struct('of', gbd.tools.cad.designMark(res), 'walls', walls, 'ribs', [12 18]);
            H = gbd.calc.housingfea.designHousing(gbd.tools.cad.withDetail(res, saved), false, false);
            tc.verifyEqual([H.ribs.n, H.ribs.t], [18 6]);
            H = gbd.calc.housingfea.designHousing(res, false, false);
            tc.verifyEqual(H.ribs.n, gbd.cad.rule('rib_n'));
        end

        function testCornerOfThePolygonIsNoRib(tc)
            % the elements stand on polygons whose corners lie up to 2.4 % outside the circle of the nose
            H = gbd.calc.housingfea.designHousing(designCase('M1'), false, false);
            R = H.nose_d / 2 + H.thick.nose;
            H.seats(:) = [];                                               % the nose alone
            z = H.L + 2;
            [~, zone] = gbd.calc.housingfea.wallAt(H, [R * [0.99 1.02 1.05]; 0 0 0; z z z]);
            names = gbd.calc.housingfea.zoneNames();
            tc.verifyEqual(names(zone), {'nose', 'nose', 'rib'});
        end

        function testTheSizingJudgesAsThePageDoes(tc)
            % the page solves two meshes and takes the larger stress of each zone. A sizing that looks at the first one
            % alone keeps housings the page then refuses: a CT7-9 broke at 0.949 of its ultimate load
            tc.verifyEqual(gbd.calc.housingfea.meshPair(), [1, 1.4]);
            H = gbd.calc.housingfea.readHousing(withSet(gbd.calc.housingfea.spec(), partOf(designCase('M4'), 1))).H;
            in = struct('Rp_MPa', 200, 'Rm_MPa', 270, 'Cf', 1, 'Sa_MPa', 60);
            [low, high] = deal([10 40 10 10 10 10 10 10 10], [20 30 10 10 10 10 10 10 10]);
            s = gbd.calc.housingfea.strengthOf(H, [low; high], in);
            [~, more] = gbd.calc.housingfea.ribRead(H);                          % the ribs, the last zone
            T = gbd.lib.readLibrary(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'manual', 'ansys.csv'), {'app', 'ansys'});
            rib = startsWith(T.what, 'rib_');                                    % the next per cent above ANSYS
            tc.verifyEqual(more, 1 + ceil(100 * max(T.ansys(rib) ./ T.app(rib)) - 100) / 100, 'AbsTol', 1e-12);
            for lang = {'tr', 'en'; ',', '.'}                                    % the page names the factor
                tc.verifySubstring(gbd.ui.str('housingfea_scope_5', lang{1}), strrep(sprintf(' %g', more), '.', lang{2}));
            end
            tc.verifyEqual(s.thin, max(low, high) .* [ones(1, 8), more] .* ...
                gbd.calc.housingfea.thinGrowth(gbd.calc.housingfea.zoneWalls(H)), 'RelTol', 1e-12);
            res = designCase('M4');
            both = gbd.calc.housingfea.sizingRun(res, [], gbd.calc.housingfea.meshPair());
            fine = gbd.calc.housingfea.sizingRun(res, [], 1);
            at = strcmp({both.g.id}, 'stress');
            tc.verifyGreaterThanOrEqual([both.g(at).use], [fine.g(at).use]);
            tc.verifyTrue(any([both.g(at).use] > 1.001 * [fine.g(at).use]));      % the second mesh does say something
            tc.verifyEqual([both.g(~at).use], [fine.g(~at).use]);                 % the tilts are those of the first
            for k = 1:4                                       % the rated and the limit load, the moment in both senses
                out = gbd.calc.housingfea.compute(withSet(gbd.calc.housingfea.spec(), partOf(res, k)));
                left = min(rowValue(out, 'S'), rowValue(out, 'S_B'));
                load = {'limit', 'life'};
                load = load{1 + mod(k, 2)};
                if mod(k, 2) == 1
                    left = min(left, rowValue(out, 'S_D'));
                end
                mine = both.g(at & strcmp({both.g.load}, load) & [both.g.sense] == 1 + (k > 2));
                tc.verifyEqual(max([mine.use]), 1 / left, 'RelTol', 1e-6);
            end
        end

        function testRingBetweenCloseRibsIsRead(tc)
            % by hand: the ring round a bearing of 160 mm is 10 mm thick, and 36 ribs stand every 10 degrees. The middle
            % between two of them is 90 x 2 sin(2.5 deg) = 7.9 mm away from their corners, less than the 10 mm
            [a, z] = ndgrid(-90:5:90, [29 31.5 34]);                    % the ring is as wide as the nose is thick, 5 mm
            m.X = [90 * cosd(a(:)), 90 * sind(a(:)), z(:)].';
            m.n_corner = numel(a);
            k = reshape(1:numel(a), size(a));
            [p, q, r, s] = deal(k(1:end - 1, 1:2), k(2:end, 1:2), k(2:end, 2:3), k(1:end - 1, 2:3));
            m.F = [p(:), q(:), r(:); p(:), r(:), s(:)].';
            held = mod(a(:).', 10) == 0;
            seat = struct('x', 0, 'y', 0, 'D', 160, 'z0', 0, 'B', 34, 'role', 'roller');
            H = struct('nose_d', 160, 'nose', 84, 'back', 0, 'L', -50, 'ribs', struct('n', 36), 'seats', seat, ...
                'thick', struct('front', 5, 'nose', 5, 'rear', 5, 'tip', 10));
            tc.verifyFalse(any(gbd.calc.housingfea.readable(m, held, seat, 10)));
            on = gbd.calc.housingfea.readable(m, held, seat, 10, H);
            tc.verifyEqual(on, ~held);
            [there, ~, part] = gbd.calc.housingfea.gaps(H, m.X);
            tc.verifyEqual(sum(there(strcmp(part, 'ring'), :), 2), repmat(3, 18, 1));
            r = gbd.calc.housingfea.footRead(m, on, H);
            tc.verifyEqual([r.places, r.unread], [54 36]);       % the mesh has no foot: its wall and nose stay unread
            tc.verifyFalse(any(strcmp({r.where.part}, 'ring')));
        end

        function testNodeOneWallFromACornerIsRead(tc)
            % a wall stands on a hub. Opposite the corner between them, on the other face of the wall, a node lies
            % exactly one wall away. It counts for every thickness, whatever the rounding makes of the distance
            m.n_corner = 9;
            m.F = [1 2 3; 2 4 3; 1 5 2; 2 5 6; 7 9 8].';
            for t = [15.5984193, 15.598419254663703, 15.809271459740204, 17.281, linspace(3, 30, 200)]
                c = 240 - t;                                % the inner face of the wall, below it the hub at x = 0
                m.X = [0 0 c; 0 10 c; 50 0 c; 50 10 c; 0 0 c - 50; 0 10 c - 50; 0 0 240; 0 10 240; 50 0 240].';
                on = gbd.calc.housingfea.readable(m, false(1, 9), struct([]), t);
                tc.verifyEqual(on, logical([0 0 1 1 1 1 1 1 1]), sprintf('%.15g mm', t));
            end
            tc.verifyFalse(any(gbd.calc.housingfea.readable(m, false(1, 9), struct([]), 1.001 * t) & [0 0 0 0 0 0 1 1 0]));
        end

        function testCarrierPlatesReachTheMadePlan(tc)
            % thicker plates and the ground planets are parts of the design; the metal goes off at the propeller end
            res = designCase('M1');
            P = gbd.cad.partPlan(res);
            b = P.parts(strcmp({P.parts.id}, 'planet')).gear.b;
            c = struct('stage', 1, 't_mm', 0.3 * b, 'corr_um', 31);
            res.detail = struct('carriers', c);
            Q = gbd.cad.partPlan(res);
            of = @(P, id, name) P.parts(strcmp({P.parts.id}, id)).params(strcmp({P.parts(strcmp({P.parts.id}, id)).params.name}, name)).value;
            tc.verifyEqual(of(P, 'carrier', 'plate_t'), 0.25 * b, 'RelTol', 1e-9);
            tc.verifyEqual(of(Q, 'carrier', 'plate_t'), 0.3 * b, 'RelTol', 1e-9);
            planet = Q.parts(strcmp({Q.parts.id}, 'planet'));
            tc.verifyEqual(planet.gear.helix, -0.031, 'AbsTol', 1e-12);
            tc.verifyTrue(planet.gear.helix_both);
            row = gbd.cad.drw.gearTable(planet, Q, gbd.cad.drw.proposals(planet), 'en');
            tc.verifyTrue(any(strcmp({row.label_en}, gbd.ui.str('drwsheet_gear_helix_propeller_both', 'en'))));
        end
    end
end

function set = partOf(res, k)
% One of the four sets of loads of a design.
sets = gbd.calc.housingfea.designSets(res);
set = sets(k);
end

function D = roundAt(f, z)
% The diameter of a round pad on the output axis at z; 0 for any other feature.
D = 0;
if strcmp(f.type, 'Pad') && isfield(f.args, 'circles') && size(f.args.circles, 1) == 1 ...
        && max(abs(f.args.circles(1, 1:2))) < 1e-9 && f.args.z0 < z && f.args.z1 > z
    D = f.args.circles(3);
end
end

function f = ringsOf(P)
% The rings at the free ends of the noses, of all parts of the housing.
f = [P.parts(contains({P.parts.id}, 'housing')).features];
f = f(startsWith({f.name}, 'EndRing'));
end

function M = problem()
% A housing of two zones with one stress in the first and one tilt that the second one holds.
e = zeros(2, 9);
[e(1, 1), e(2, 2)] = deal(-2, -0.5);
M = struct('t', 6 * ones(1, 9), 'kg', 10, 'free', [true true false(1, 7)], 'per_mm', [0.5 0.2 zeros(1, 7)], ...
    'use', [2.25 0], 'zone', [1 NaN], 'e', e, 'judged', [true true], 'ratio', 1.2);
end
