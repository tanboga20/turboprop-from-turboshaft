classdef ProdCostTest < matlab.unittest.TestCase
    %PRODCOSTTEST The times and costs of the parts of the test plan (prodFixture): the time
    %   relations against their sources and against calculations by hand, the prices and what is
    %   missing, and the price list of a shop as a file.

    methods (Test)
        % ---- time relations
        function testEndoyExample(tc)
            % the two examples of the source, two gears a cycle: 10.495 and 7.859 min; the second
            % is 7.8601 from its own numbers
            L = [97.003 84.150];
            n = [190 240];
            tc.verifyEqual(gbd.prod.hobTime(61, L, n, 1, [4.4958 5.9944]), 10.495, 'AbsTol', 1e-3);
            tc.verifyEqual(gbd.prod.hobTime(61, L, n, 2, [2.9972 4.0132]), 7.859, 'AbsTol', 2e-3);
            % one cut
            tc.verifyEqual(gbd.prod.hobTime(40, 100, 200, 1, 2), 10, 'AbsTol', 1e-12);
        end

        function testGearGrindClosedForm(tc)
            tc.verifyEqual(60 * gbd.prod.gearGrindTime(37, 0.15, 70, 4), 97.125, 'AbsTol', 1e-9);
            % the example of the source: 3 mm of infeed, 278 mm wide at 10 mm³/(mm s), one space
            tc.verifyEqual(60 * gbd.prod.gearGrindTime(1, 3, 278, 10), 83.4, 'AbsTol', 1e-9);
            % with the strokes of the same table: 20 of them at 4000 mm/min, 0.45 s idle in each
            C = struct('speed', 4000, 'idle', 0.45, 'last', 0, 'wheel', 0, 'dressing', 0);
            [t, n] = gbd.prod.gearGrindTime(1, 3, 278, 10, C);
            tc.verifyEqual([60 * t, n], [92.4 20], 'AbsTol', 1e-9);
            % two more strokes without infeed, and a wheel of 250 mm that leaves the space
            [C.last, C.wheel, C.dressing] = deal(2, 250, 7);
            [t, n] = gbd.prod.gearGrindTime(10, 0.4, 100, 4, C);
            tc.verifyEqual(n, 7 + 2);
            tc.verifyEqual(t, 10 * 9 * (120 / (4000 / 60) + 0.45) / 60 + 7, 'RelTol', 1e-12);
        end

        function testShapingByHand(tc)
            % 200 double strokes a minute (stroke 50 mm at 20 m/min), 100 to reach 2 mm at 0.02,
            % and 1000 for a turn of 1000 mm at 1 mm: 5.5 min
            tc.verifyEqual(gbd.prod.shapeTime(1000 / pi, 50, 2, 20, 1, 0.02), 5.5, 'AbsTol', 1e-12);
            % two cuts add up
            tc.verifyEqual(gbd.prod.shapeTime(1000 / pi, 50, [2 2], [20 20], [1 1], 0.02), 11, 'AbsTol', 1e-12);
        end

        function testPlanetByHand(tc)
            % z 37, mn 2, b 70 with the hob of 63 mm: tooth depth 4.5 mm, 0.84 mm of it left for
            % the finishing cut; approach sqrt(W (D - W)), 1.016 mm clearance, 2.54 mm overrun.
            % The finishing feed leaves marks of 0.02 mm: sqrt(4 63 0.02/sin 20°) = 3.839 mm
            it = item('planet');
            t = opTime('hob', it);
            W = [3.66 0.84];
            L = 70 + sqrt(W .* (63 - W)) + 1.016 + 2.54;
            n = 1000 * [70.104 88.392] / (pi * 63);
            tc.verifyEqual(t.main, sum(37 * L ./ (n .* [4.4958 3.839])), 'RelTol', 1e-4);
            % stock 0.15 mm per flank, infeed 0.15/sin 20° = 0.4386 mm: 8 strokes of 0.06 mm and
            % 2 without infeed over 70 + 20.52 mm; the wheel dressed twice, 4.8 (2/5)^1.41 min
            t = opTime('gear_grind', it);
            tc.verifyEqual(t.main, 37 * 10 * (90.52 * 60 / 4000 + 0.45) / 60 + 2 * 4.8 * 0.4^1.41, 'RelTol', 1e-4);
            % whole cuts of 2.5 mm at 155 m/min and 0.3 mm over every surface of the section
            t = opTime('rough_turn', it);
            [area, once] = lathe(it.part, 155, 0.3);
            tc.verifyEqual(t.main, ceil(it.blank.V_chip / (2.5 * area)) * once, 'RelTol', 1e-9);
            t = opTime('finish_turn', it);
            [~, once] = lathe(it.part, 190, 0.15);
            tc.verifyEqual(t.main, once, 'RelTol', 1e-9);
            % the bore of 57 mm and the reference face, a ring from 59 mm to the root circle,
            % 0.15 mm of stock, wheel of 20 mm at 1.5 mm³/(mm s), 1.4 for the strokes at the end
            t = opTime('bore_grind', it);
            p = it.part.profile;
            r = zeros(0, 2);
            for s = p
                if abs(s.p(1, 2) - s.p(end, 2)) < 1e-9
                    r(end + 1, :) = sort(s.p([1 end], 1)); %#ok<AGROW>
                end
            end
            tc.verifyEqual(r(1, :), r(2, :), 'AbsTol', 1e-9);
            tc.verifyEqual(t.main, 1.4 * (pi * 57 * 70 + pi * sum(r(1, :)) * max(diff(r(1, :)), 20)) ...
                * 0.15 / 30 / 60, 'RelTol', 1e-9);
        end

        function testNarrowSeat(tc)
            % the journals of 80 mm are 26 mm wide, the wheel 40 mm: each uses 26 mm of it
            it = item('prop_shaft');
            t = opTime('cyl_grind', it);
            seats = it.part.surfaces(ismember({it.part.surfaces.type}, {'bearing_seat_shaft', 'seat', 'pin_seat', 'outer_seat'}));
            b = [seats.z1] - [seats.z0];
            tc.verifyTrue(all(b < 40));
            tc.verifyEqual(t.main, 1.4 * sum(pi * [seats.d] .* b * 0.15 ./ b) / 1.5 / 60, 'RelTol', 1e-9);
            % the stock of the heat treatment counts on the seats too
            it = item('planet');
            whole = opTime('bore_grind', it).main;
            it.heat.stock = 0.10;
            tc.verifyEqual(opTime('bore_grind', it).main, whole * 0.10 / 0.15, 'RelTol', 1e-9);
        end

        function testFinishingCutStartsAtItsOwnDepth(tc)
            % the hob of 100 mm and a tooth 9 mm deep with 0.5 mm left for the second cut. A
            % section of the hob y before its middle cuts 9 mm less its sag there; it touches
            % metal only where that is deeper than the 8.5 mm of the first cut
            sag = @(y) 50 - sqrt(50^2 - y^2);
            y = fzero(@(y) (9 - sag(y)) - 8.5, [0 40]);
            tc.verifyEqual(y, sqrt(0.5 * (100 - 0.5)), 'RelTol', 1e-9);
            tc.verifyEqual(y, 7.05, 'AbsTol', 0.01);
            tc.verifyEqual(gbd.prod.hobRun(0.5, 100, 200, 0), y, 'RelTol', 1e-9);
        end

        function testHelicalApproach(tc)
            % the pinion, z 31, beta 15°: equation (3) of the source with the cylinder of the gear
            it = item('pinion');
            t = opTime('hob', it);
            G = 31 * 2 / cosd(15) + 4;
            W = [3.66 0.84];
            L = 52 + sqrt(W .* ((63 + G - W) / cosd(15)^2 - G)) + 1.016 + 2.54;
            n = 1000 * [70.104 88.392] / (pi * 63);
            f = cosd(15) * sqrt(4 * 63 * 0.02 / sind(20));            % the marks of the last cut
            tc.verifyEqual(t.main, sum(31 * L ./ (n .* [4.4958 f])), 'RelTol', 1e-9);
        end

        function testRingByHand(tc)
            % the ring, z 119, mn 2, b 70: stroke 75 mm, 0.5 and 0.3 mm along the circle
            it = item('ring');
            t = opTime('shape', it);
            n = 1000 * [40 70] / 150;
            tc.verifyEqual(t.main, sum((pi * 238 ./ [0.5 0.3] + [3.66 0.84] / 0.02) ./ n), 'RelTol', 1e-9);
            % nitriding 0.5 to 0.7 mm: 100 h (0.6/0.7)², unless the heat treatment gives a time
            t = opTime('nitride', it);
            tc.verifyEqual(t.main, 6000 * (0.6 / 0.7)^2, 'RelTol', 1e-9);
            % with stock on it the furnace makes the deeper layer: 0.70 mm for 0.65 after grinding
            [it.heat.depth_lo, it.heat.depth_hi, it.heat.before_lo, it.heat.before_hi] = deal(0.65, 0.65, 0.70, 0.70);
            t = opTime('nitride', it);
            tc.verifyEqual(t.main, 6000, 'RelTol', 1e-9);
            it.heat.time_h = 60;
            t = opTime('nitride', it);
            tc.verifyEqual(t.main, 3600, 'RelTol', 1e-9);
        end

        function testChipsAreCutOnce(tc)
            % a gun-drilled bore is not turned as well; the pockets of a carrier are milled, and
            % lathe and mill together cut the whole of the chips
            chips = @(op, it) gbd.prod.chips(op, it.part, it.route, it.blank);
            it = item('prop_shaft');
            E = gbd.prod.envelope(it.part);
            tc.verifyEqual(chips('rough_turn', it), it.blank.V_chip - pi / 4 * E.d^2 * E.L, 'RelTol', 1e-9);
            tc.verifyEqual(chips('hob', it), 0);
            it.route.ops(strcmp({it.route.ops.op}, 'gun_drill')) = [];
            tc.verifyEqual(chips('rough_turn', it), it.blank.V_chip, 'RelTol', 1e-9);
            it = item('carrier');
            S = gbd.prod.outline(it.part);
            turned = chips('rough_turn', it);
            tc.verifyEqual(turned, it.blank.V_blank - sum(pi / 4 * S(:, 3).^2 .* diff(S(:, 1:2), 1, 2)), ...
                'RelTol', 1e-9);
            tc.verifyEqual(turned + chips('finish_mill', it), it.blank.V_chip, 'RelTol', 1e-9);
        end

        function testMilledFacesByHand(tc)
            % a housing of 200 x 100 mm with a wall of 5 mm: one ring, middle line pi 195, 5 mm
            % wide. A cutter of 32 mm goes round once and comes in over its own diameter; the
            % rough one of 50 mm takes the 3 mm of the casting in one layer
            it.part = gbd.prod.manualPart('housing', struct('D', 200, 'L', 100, 'wall', 5));
            tc.verifyEqual(gbd.prod.machined(it.part).faces, [pi * 195, 5], 'AbsTol', 1e-9);
            it.blank = gbd.prod.blank(it.part, 'casting');
            it.route = gbd.prod.route(it.part, [], 'casting');
            it.heat = [];
            tc.verifyEqual(opTime('finish_mill', it).main, (pi * 195 + 32) * 16 / (700000 * 0.07), 'RelTol', 1e-9);
            tc.verifyEqual(opTime('rough_mill', it).main, (pi * 195 + 50) * 50 / (700000 * 0.1), 'RelTol', 1e-9);
            % ten bolt holes take 0.32 min each. An oil passage of 8 mm is 120 mm long: the drill
            % starts 2 mm before it and its point leaves it behind, 100 m/min at 0.2 mm
            whole = opTime('finish_mill', it).main;
            hole = gbd.cad.newPart('x', 'housing').features;
            hole(1).name = 'BoltHoles';
            hole(1).type = 'Cut';
            hole(1).args = struct('circles', ones(10, 3));
            hole(2).name = 'Passage_1';
            hole(2).type = 'Drill';
            hole(2).args = struct('d', 8, 'from', [0 0 0], 'to', [0 72 96]);
            it.part.features = [reshape(it.part.features, 1, []), orderfields(hole, it.part.features)];
            M = gbd.prod.machined(it.part);
            tc.verifyEqual(M.holes, 10);
            tc.verifyEqual(M.passages, [8 120], 'AbsTol', 1e-9);
            tc.verifyEqual(opTime('finish_mill', it).main - whole, 11 * 0.32 + ...
                pi * 8 * (120 + 8 / 3.3286 + 2) / (100000 * 0.2), 'RelTol', 1e-9);
        end

        function testRangeOfTheTimes(tc)
            % the sum of the three times lies between its limits, and so does every sum of sums
            for it = prodFixture().items
                K = gbd.prod.cost(it.part, it.route, it.blank, it.heat);
                L = K.lines;
                t = [L.main_min] + [L.aux_min] + [L.setup_min];
                tc.verifyTrue(all([L.lo_min] <= t + 1e-9 & t <= [L.hi_min] + 1e-9), it.part.id);
                tc.verifyEqual([K.time_lo, K.time_min, K.time_hi], [sum([L.lo_min]), sum(t), sum([L.hi_min])], ...
                    'RelTol', 1e-12, it.part.id);
            end
            % the factors of the file: teeth ground, loading and set-up
            it = item('planet');
            T = gbd.prod.data('time_ranges');
            of = @(id) [T.lo(T.id == id), T.hi(T.id == id)];
            t = opTime('gear_grind', it);
            tc.verifyEqual([t.lo, t.hi], t.main * of("gear_grind") + (t.aux + t.setup) * of("fixed"), 'RelTol', 1e-12);
            % the time of the shop has no range
            own = struct2table(struct('op', "gear_grind", 'main_min', 30, 'aux_min', 10, 'setup_min', 40));
            t = gbd.prod.opTime('gear_grind', it.part, it.route, it.blank, it.heat, struct('times', own, 'run', 4));
            tc.verifyEqual([t.lo, t.hi], [50 50], 'AbsTol', 1e-12);
        end

        function testPublishedTimesAreInTheRange(tc)
            % B. W. Cluff, Gear Technology 05-06/1997, pp. 21-22: ground in minutes a planet, a ring,
            % a sun and a coarse gear, and the coarse gear hobbed. The range of the file holds them,
            % and its text names how many times the calculated time they are
            it = item('planet');
            times = zeros(1, 0);
            for x = {37 5.5 28 2.35 41 'gear_grind'; 117 5.5 28 2.35 156 'gear_grind'; 43 5.5 28 2.59 68 'gear_grind'
                    43 3.5 0 5 10 'gear_grind'; 43 3.5 0 5 28 'hob'}.'
                [z, pitch, beta, b, minutes, op] = x{:};
                g = it.part.gear;
                [g.z, g.mn, g.beta, g.b, g.x] = deal(z, 25.4 / pitch, beta, 25.4 * b, 0);
                g.da = g.mn * z / cosd(beta) + 2 * g.mn;
                it.part.gear = g;
                t = opTime(op, it);
                tc.verifyGreaterThanOrEqual(minutes, t.lo - (t.aux + t.setup) * 0.5, op);
                tc.verifyLessThanOrEqual(minutes, t.hi - (t.aux + t.setup) * 2, op);
                times(end + 1) = minutes / t.main; %#ok<AGROW>
            end
            tc.verifyEqual([min(times(1:4)), max(times(1:4)), times(5)], [0.28 3.6 2.1], 'AbsTol', 0.05);
        end

        function testTimeOfEveryFixturePart(tc)
            for it = prodFixture().items
                K = gbd.prod.cost(it.part, it.route, it.blank, it.heat);
                tc.verifyEqual(sort(fieldnames(K)), sort(fieldnames(gbd.prod.shape('cost'))));
                tc.verifyEqual(fieldnames(K.lines), fieldnames(gbd.prod.shape('lines')));
                tc.verifyTrue(isfinite(K.time_min) && K.time_min > 0, it.part.id);
                t = [[K.lines.main_min]; [K.lines.aux_min]; [K.lines.setup_min]];
                tc.verifyTrue(all(isfinite(t) & t >= 0, 'all'), it.part.id);
                tc.verifyEqual(K.time_min, sum(t, 'all'), 'RelTol', 1e-12);
                % every operation has its line, in the order of the route
                own = K.lines(~cellfun(@isempty, {K.lines.op}) & ~strcmp({K.lines.unit}, 'sample'));
                tc.verifyEqual({own.op}, {it.route.ops.op}, it.part.id);
                for s = K.lines
                    tc.verifyNotEmpty(s.item_tr, s.item);
                    tc.verifyNotEmpty(s.item_en, s.item);
                    for x = {s.source_tr, s.source_en, s.item_tr, s.item_en}
                        tc.verifyEmpty(notationLeaks(x{1}), s.item);
                    end
                    tc.verifyEqual(s.basis, gbd.prod.basis(s.source_tr));
                    tc.verifyEqual(startsWith(s.source_en, 'missing:'), s.missing, s.source_en);
                end
            end
        end

        function testTimesWithTheHeatTreatment(tc)
            % with the catalogue and the heat treatment of the app: the furnace holds for the
            % time they give, nitriding for the time of its depth
            for it = prodFixture().items
                if strcmp(it.part.make_buy, 'buy')
                    continue
                end
                g = gbd.prod.grade(it.grade.id);
                h = gbd.prod.heat(it.part, g);
                K = gbd.prod.cost(it.part, it.route, it.blank, h, struct('grade', g));
                tc.verifyTrue(isfinite(K.time_min) && K.time_min > 0, it.part.id);
                s = K.lines(ismember({K.lines.op}, {'carburize', 'nitride'}) & strcmp({K.lines.unit}, 'h'));
                if strcmp(h.process, 'carburize')
                    tc.verifyEqual(s.main_min, 60 * h.time_h / it.part.qty, 'RelTol', 1e-12, it.part.id);
                    tc.verifySubstring(s.source_en, 'diffusion equation');
                    tc.verifyFalse(contains(s.source_en, 'Time: Time:'), s.source_en);
                elseif strcmp(h.process, 'nitride')
                    depth = (h.depth_lo + h.depth_hi) / 2;
                    tc.verifyEqual(s.main_min, 6000 * (depth / 0.7)^2, 'RelTol', 1e-12);
                end
            end
        end

        function testEveryOperationHasItsTimes(tc)
            % a row of times for each operation of the shop, a price row for each machine and
            % each service, cutting data for each calculated time
            O = gbd.prod.data('operations');
            own = O.op(O.time_model ~= "service");
            tc.verifyEqual(sort(gbd.prod.data('times').op), sort(own));
            T = gbd.prod.data('times');
            calculated = ismember(T.op, O.op(ismember(O.time_model, ["rough", "area", "bore", "hob", "shape", "gear_grind", "heat"])));
            tc.verifyEqual(isnan(T.main_min), calculated);
            R = gbd.prod.data('rates');
            tc.verifyTrue(all(ismember(unique(O.machine(O.time_model ~= "service")), R.item)));
            outside = O.op(O.time_model == "service" & O.op ~= "buy");
            tc.verifyTrue(all(ismember("service_" + outside, R.item)));
            cut = O.op(ismember(O.time_model, ["rough", "area", "bore", "hob", "shape", "gear_grind"]));
            C = gbd.prod.data('cutting');
            tc.verifyTrue(all(ismember(cut, C.op(C.family == "steel"))));
            % no price of a material, a bearing, a forging, a casting, a coating or a test with
            % film or magnet is written: nobody publishes one
            empty = isnan(R.price);
            tc.verifyEqual(sort(R.item(empty)).', ["etch", "ndt", "service_cast", "service_coat", "service_forge", ...
                "service_hard_coat", "service_paint", "service_plate", "service_ring_roll"]);
            tc.verifyEqual(strcmp(gbd.prod.basis(R.source_tr), 'missing'), empty);
        end

        function testUnknownTimeIsMissing(tc)
            % carburizing without a holding time: no total of the times, and its name
            it = item('planet');
            it.heat.time_h = NaN;
            K = gbd.prod.cost(it.part, it.route, it.blank, it.heat);
            tc.verifyEqual(K.time_min, NaN);
            m = K.missing(strcmp({K.missing.item}, 'time_carburize'));
            tc.verifyEqual({m.item_tr, m.unit}, {'Sementasyon süresi', 'h'});
            tc.verifyFalse(ismember('furnace_atm', {K.missing.item}), 'the fee itself is known');
            % the shop enters it
            own = table("carburize", 400, 'VariableNames', {'op', 'main_min'});
            K = gbd.prod.cost(it.part, it.route, it.blank, it.heat, struct('times', own));
            s = K.lines(strcmp({K.lines.op}, 'carburize') & strcmp({K.lines.unit}, 'h'));
            tc.verifyEqual(s.main_min, 400 / it.part.qty, 'RelTol', 1e-12);
            tc.verifySubstring(s.source_tr, 'atölyenin girdiği süre');
        end

        % ---- lots, prices and what is missing
        function testSetupIsSharedByTheBatch(tc)
            it = item('prop_shaft');           % one per gearbox
            one = gbd.prod.cost(it.part, it.route, it.blank, it.heat);
            ten = gbd.prod.cost(it.part, it.route, it.blank, it.heat, struct('batch', 10));
            tc.verifyEqual([ten.lines.setup_min], [one.lines.setup_min] / 10, 'RelTol', 1e-12);
            T = gbd.prod.data('times');
            for k = 1:numel(one.lines)
                a = one.lines(k);
                b = ten.lines(k);
                share = 1;
                if ~isempty(a.op) && any(T.op == a.op) && T.per(T.op == a.op) == "load"
                    share = 10;                % the lot lies in one furnace
                end
                tc.verifyEqual([b.main_min b.aux_min], [a.main_min a.aux_min] / share, 'RelTol', 1e-12, a.op);
            end
            tc.verifyLessThan(ten.time_min, one.time_min);
            % the four planets of a gearbox are a lot of four
            it = item('planet');
            K = gbd.prod.cost(it.part, it.route, it.blank, it.heat);
            tc.verifyEqual(K.lines(strcmp({K.lines.op}, 'hob')).setup_min, 60 / 4);
            it.part.qty = 1;
            K = gbd.prod.cost(it.part, it.route, it.blank, it.heat);
            tc.verifyEqual(K.lines(strcmp({K.lines.op}, 'hob')).setup_min, 60);
            % a batch that is no number counts as 1
            for bad = {0, -2, NaN, 'x'}
                b = gbd.prod.cost(it.part, it.route, it.blank, it.heat, struct('batch', bad{1}));
                tc.verifyEqual(b.time_min, K.time_min);
            end
        end

        function testLoadsOfAFurnace(tc)
            % planet of 78 x 70 mm in 915 x 1220 x 915 mm with 25 mm between: 9 x 12 x 9 stand;
            % the blank of 84 x 76 mm weighs 3.3 kg, and 907 kg of parts are the smaller limit
            it = item('planet');
            [n, N, from] = gbd.prod.loads(it.part, it.blank, 'carburize', 4);
            tc.verifyEqual(N, min(9 * 12 * 9, floor(907 / it.blank.mass_kg)));
            tc.verifyEqual(n, 1);
            tc.verifySubstring(from{2}, '1,814 kg');
            tc.verifyEqual(gbd.prod.loads(it.part, it.blank, 'carburize', N), 1);
            tc.verifyEqual(gbd.prod.loads(it.part, it.blank, 'carburize', N + 1), 2);
            % the bowl: a quarter of 566 litres
            [~, N] = gbd.prod.loads(it.part, it.blank, 'superfinish', 1);
            tc.verifyEqual(N, floor(141.5e6 / (pi / 4 * 78^2 * 70)));
            % a ring lies flat: 257 mm across and 70 mm high, 3 x 4 x 9
            r = item('ring');
            [~, N] = gbd.prod.loads(r.part, r.blank, 'nitride', 1);
            tc.verifyEqual(N, min(3 * 4 * 9, floor(907 / r.blank.mass_kg)));
            % a part larger than the furnace is a load of its own
            it.part = gbd.prod.manualPart('shaft', struct('d_o', 200, 'L', 2000));
            [n, N, from] = gbd.prod.loads(it.part, it.blank, 'carburize', 3);
            tc.verifyEqual([n N], [3 1]);
            tc.verifySubstring(from{2}, 'larger machine');
        end

        function testTheFurnaceHoldsThePartWithoutItsChips(tc)
            % the disc before the first cut, the gear afterwards: more gears fit into a load
            P = gbd.cad.partPlan(designCase('M1'));
            Q = gbd.prod.plan(P);
            it = Q.items(arrayfun(@(i) strcmp(i.part.id, 'gear'), Q.items));
            tc.assertEqual(it.mfg, 'forged');
            own = it.blank.mass_kg * it.blank.V_part / it.blank.V_blank;
            tc.verifyEqual(own, it.part.mass_kg, 'RelTol', 0.02);
            light = it.blank;
            light.mass_kg = own;
            run = 400;
            n = @(op, B) gbd.prod.loads(it.part, B, op, run);
            setup = @(op) gbd.prod.opTime(op, it.part, it.route, it.blank, it.heat, struct('run', run)).setup;
            T = gbd.prod.data('times');
            for op = {'normalize', 'carburize', 'temper'}
                B = light;
                if strcmp(op{1}, 'normalize')
                    B = it.blank;
                end
                tc.verifyEqual(setup(op{1}), T.setup_min(T.op == op{1}) * n(op{1}, B) / run, 'RelTol', 1e-12, op{1});
            end
            tc.verifyLessThan(n('carburize', light), n('carburize', it.blank));
        end

        function testSeatsAreBoredInTheirSteelLiners(tc)
            Q = gbd.prod.plan(gbd.cad.partPlan(designCase('M1')));
            it = Q.items(arrayfun(@(i) strcmp(i.part.id, 'housing_mid'), Q.items));
            tc.assertTrue(any(strcmp({it.route.ops.op}, 'liner_fit')));
            time = @(r) gbd.prod.opTime('line_bore', it.part, r, it.blank, it.heat).main;
            bare = it.route;
            bare.ops = bare.ops(~strcmp({bare.ops.op}, 'liner_fit'));
            C = gbd.prod.data('cutting');
            v = @(family) C.vc_m_min(C.op == "line_bore" & C.family == family) * C.f_mm(C.op == "line_bore" & C.family == family);
            tc.verifyEqual(time(it.route) / time(bare), v("aluminium") / v("steel"), 'RelTol', 1e-9);
            % a thin plate lies flat in the furnace
            [~, N] = gbd.prod.loads(it.part, it.blank, 'heat_t6', 1);
            E = gbd.prod.envelope(it.part);
            fit = @(space, size) floor((space + 25) / (size + 25));
            tc.verifyEqual(N, max(1, min(fit(915, E.D) * fit(1220, E.D) * fit(915, E.L), floor(907 / it.blank.mass_kg))));
        end

        function testALargeLotNeedsSeveralLoads(tc)
            % 1000 planets: the time and the coupon of each load, shared by the pieces
            it = item('planet');
            opts = struct('batch', 250);
            K = gbd.prod.cost(it.part, it.route, it.blank, it.heat, opts);
            light = it.blank;                    % the chips do not go into the furnace
            light.mass_kg = light.mass_kg * light.V_part / light.V_blank;
            n = gbd.prod.loads(it.part, light, 'carburize', 1000);
            tc.verifyGreaterThan(n, 1);
            s = K.lines(strcmp({K.lines.op}, 'carburize') & strcmp({K.lines.unit}, 'h'));
            tc.verifyEqual([s.main_min, s.aux_min, s.setup_min], [60 * it.heat.time_h, 240, 30] * n / 1000, 'RelTol', 1e-12);
            s = K.lines(strcmp({K.lines.item}, 'test_hardness'));
            tc.verifyEqual(s.amount, n / 1000, 'RelTol', 1e-12);
            % work done piece by piece is not touched
            s = K.lines(strcmp({K.lines.op}, 'hob'));
            tc.verifyEqual(s.setup_min, 60 / 1000, 'RelTol', 1e-12);
            % a full furnace costs the same for each piece, however large the lot
            N = floor(1000 / n);
            time = @(k) gbd.prod.opTime('carburize', it.part, it.route, it.blank, it.heat, struct('run', k)).main;
            [~, N] = gbd.prod.loads(it.part, light, 'carburize', N);
            tc.verifyEqual(time(10 * N), time(N), 'RelTol', 1e-12);
        end

        function testCostOfALine(tc)
            % 1650 TL an hour, 650 TL for the coupon of the lot of four
            it = item('planet');
            K = gbd.prod.cost(it.part, it.route, it.blank, it.heat);
            s = K.lines(strcmp({K.lines.op}, 'hob'));
            tc.verifyEqual(s.cost, 1650 * (s.main_min + s.aux_min + s.setup_min) / 60, 'RelTol', 1e-12);
            tc.verifyEqual({s.item, s.unit, s.price}, {'hobber', 'h', 1650});
            s = K.lines(strcmp({K.lines.item}, 'test_hardness'));
            tc.verifyEqual([s.amount s.cost], [0.25 162.5], 'RelTol', 1e-12);
            % the services by the mass of the blank
            s = K.lines(strcmp({K.lines.op}, 'forge'));
            tc.verifyEqual({s.item, s.unit}, {'service_forge', 'kg'});
            tc.verifyEqual(s.amount, it.blank.mass_kg);
        end

        function testEmptyPriceIsMissingZeroIsGiven(tc)
            it = item('prop_shaft');
            opts = struct('grade', it.grade);
            K = gbd.prod.cost(it.part, it.route, it.blank, it.heat, opts);
            tc.verifyEqual(K.cost, NaN, 'no total and no part of one');
            tc.verifyTrue(ismember('material_4340', {K.missing.item}));
            % a price of 0 closes the gap, an empty cell does not
            names = string({K.missing.item}).';
            opts.rates = table(names, zeros(size(names)), repmat("teklif", size(names)), 'VariableNames', {'item', 'price', 'source'});
            full = gbd.prod.cost(it.part, it.route, it.blank, it.heat, opts);
            tc.verifyEmpty(full.missing);
            priced = K.lines(~[K.lines.missing]);
            tc.verifyEqual(full.cost, sum([priced.cost]), 'RelTol', 1e-12);
            opts.rates.price(1) = NaN;
            gap = gbd.prod.cost(it.part, it.route, it.blank, it.heat, opts);
            tc.verifyEqual({gap.missing.item}, cellstr(names(1)));
            tc.verifyEqual(gap.cost, NaN);
            % a price below 0 is no price
            opts.rates.price(1) = -5;
            gap = gbd.prod.cost(it.part, it.route, it.blank, it.heat, opts);
            tc.verifyEqual({gap.missing.item}, cellstr(names(1)));
        end

        function testShopTableIsNeverFilledFromTheGeneralModel(tc)
            it = item('planet');
            rates = table("lathe", 2000, "teklif", 'VariableNames', {'item', 'price', 'source'});
            K = gbd.prod.cost(it.part, it.route, it.blank, it.heat, struct('rate_mode', 'shop', 'rates', rates));
            given = K.lines(~[K.lines.missing]);
            tc.verifyEqual(unique({given.item}), {'lathe'});
            tc.verifyEqual(given(1).price, 2000);
            tc.verifySubstring(given(1).source_tr, 'kaynağı: teklif');
            tc.verifyTrue(all(ismember({'hobber', 'furnace', 'test_hardness'}, {K.missing.item})));
            s = K.lines(strcmp({K.lines.item}, 'hobber'));
            tc.verifySubstring(s.source_tr, 'atölye tablosunda fiyatı yok');
            % without any table every item is missing
            K = gbd.prod.cost(it.part, it.route, it.blank, it.heat, struct('rate_mode', 'shop'));
            tc.verifyTrue(all([K.lines.missing]));
            tc.verifyTrue(isfinite(K.time_min), 'the times need no price');
        end

        function testMissingItemsAreNamed(tc)
            % each item once, with its name, its unit and the row the price belongs in
            it = item('planet');
            K = gbd.prod.cost(it.part, it.route, it.blank, it.heat, struct('grade', it.grade));
            tc.verifyEqual(sort({K.missing.item}), {'etch', 'material_P53', 'ndt', 'service_forge'});
            m = K.missing(strcmp({K.missing.item}, 'material_P53'));
            tc.verifyEqual({m.item_tr, m.item_en, m.unit}, {'Malzeme: Pyrowear 53', 'Material: Pyrowear 53', 'kg'});
            s = K.lines(strcmp({K.lines.item}, 'material_P53'));
            tc.verifyTrue(startsWith(s.source_tr, 'eksik:'));
            tc.verifySubstring(s.source_tr, 'ücret tablosunda “Malzeme: Pyrowear 53” satırına yaz');
            % without a grade the material of the plan
            K = gbd.prod.cost(it.part, it.route, it.blank, it.heat);
            tc.verifyTrue(ismember('material_carb_steel', {K.missing.item}));
            % a bought bearing by its designation; one nobody selected by its place
            it = item('brg_prop_roller');
            K = gbd.prod.cost(it.part, it.route, it.blank, []);
            tc.verifyEqual({K.missing.item}, {'bearing_NU_216_ECP'});
            tc.verifyEqual(K.missing.item_en, 'Bearing: NU 216 ECP');
            it.part.bearing.designation = '';
            K = gbd.prod.cost(it.part, it.route, it.blank, []);
            tc.verifyEqual({K.missing.item}, {'bearing_brg_prop_roller'});
            tc.verifySubstring(K.missing.item_tr, 'tipi seçilmedi');
        end

        function testLabelSaysWhereThePricesComeFrom(tc)
            it = item('planet');
            label = @(opts) gbd.prod.cost(it.part, it.route, it.blank, it.heat, opts).label_tr;
            tc.verifyEqual(label(struct()), 'genel model');
            T = gbd.prod.data('rates');
            own = table("hobber", 2500, "teklif", 'VariableNames', {'item', 'price', 'source'});
            tc.verifyEqual(label(struct('rates', own)), 'genel model + kullanıcı');
            tc.verifyEqual(label(struct('rates', own, 'rate_mode', 'shop')), 'atölye tablosu');
            % two rows copied from the general model keep their source, in either language
            copied = T(ismember(T.item, ["lathe", "furnace"]), :);
            for lang = {'tr', 'en'}
                rows = table(copied.item, copied.price, copied.(['source_' lang{1}]), 'VariableNames', {'item', 'price', 'source'});
                opts = struct('rates', [own; rows], 'rate_mode', 'shop');
                K = gbd.prod.cost(it.part, it.route, it.blank, it.heat, opts);
                tc.verifyEqual(K.label_tr, 'atölye tablosu (2 kalem genel modelden)');
                tc.verifyEqual(K.label_en, 'shop table (2 items from the general model)');
                s = K.lines(strcmp({K.lines.item}, 'lathe'));
                tc.verifyTrue(startsWith(s.source_en, char(T.source_en(T.item == "lathe"))));
            end
            % a changed price is no copy, though its row still names the old source
            rows.price(1) = 1;
            K = gbd.prod.cost(it.part, it.route, it.blank, it.heat, struct('rates', rows, 'rate_mode', 'shop'));
            tc.verifyEqual(K.label_en, 'shop table (1 items from the general model)');
            s = K.lines(strcmp({K.lines.item}, char(rows.item(1))));
            tc.verifyTrue(startsWith(s(1).source_en, 'price entered by the user.'));
            % the same words for the lines of several parts
            Q = prodFixture();
            L = gbd.prod.shape('lines');
            for q = Q.items
                L = [L, gbd.prod.cost(q.part, q.route, q.blank, q.heat).lines]; %#ok<AGROW>
            end
            [tr, en] = gbd.prod.costLabel(L, struct());
            tc.verifyEqual({tr, en}, {'genel model', 'general model'});
        end

        function testCurrencyIsNotConverted(tc)
            % the fees of the general model are in TRY: in EUR they are missing, own prices count
            it = item('planet');
            own = table("lathe", 60, "teklif", 'VariableNames', {'item', 'price', 'source'});
            K = gbd.prod.cost(it.part, it.route, it.blank, it.heat, struct('rates', own, 'currency', 'EUR'));
            given = K.lines(~[K.lines.missing]);
            tc.verifyEqual(unique({given.item}), {'lathe'});
            s = K.lines(strcmp({K.lines.item}, 'hobber'));
            tc.verifySubstring(s.source_tr, 'bu tablo EUR cinsindendir');
            tc.verifyEqual(K.cost, NaN);
        end

        function testAssumptionsAreCounted(tc)
            it = item('planet');
            K = gbd.prod.cost(it.part, it.route, it.blank, it.heat);
            n = nnz(contains({K.lines.source_en}, 'assumption of the app'));
            tc.verifyEqual(K.assumed, n);
            tc.verifyGreaterThan(n, 10);
            tc.verifyLessThan(n, numel(K.lines), 'the material rests on none');
            % times and price of the shop: one assumption less
            own = table("hob", 30, 10, 5, 'VariableNames', {'op', 'setup_min', 'main_min', 'aux_min'});
            rates = table("hobber", 2500, "teklif", 'VariableNames', {'item', 'price', 'source'});
            K = gbd.prod.cost(it.part, it.route, it.blank, it.heat, struct('times', own, 'rates', rates));
            tc.verifyEqual(K.assumed, n - 1);
            s = K.lines(strcmp({K.lines.op}, 'hob'));
            tc.verifyEqual(s.basis, 'source');
            tc.verifyEqual([s.setup_min s.main_min s.aux_min], [30 / 4, 10, 5]);
        end

        function testRowsOfThePlan(tc)
            % the tables of the plan take the lines as they are
            Q = prodFixture();
            for k = 1:numel(Q.items)
                it = Q.items(k);
                Q.items(k).cost = gbd.prod.cost(it.part, it.route, it.blank, it.heat, struct('grade', it.grade));
            end
            for lang = {'tr', 'en'}
                C = gbd.prod.rows(Q, 'cost', lang{1});
                costs = [Q.items.cost];
                tc.verifyEqual(size(C, 1), numel([costs.lines]));
            end
        end

        % ---- the price list as a file
        function testShopFileOfTurkishExcel(tc)
            % the same list as UTF-8 with and without a mark, in the Turkish code page, as UTF-16,
            % and with tabs
            text = strjoin(["Kalem kodu;Ad;Birim;Birim fiyat;Kaynak", "lathe;CNC torna;h;1.650,50;""Teklif; Şubat""", ...
                "furnace;Fırın;h;800;İş ortağı", "ndt;Tahribatsız muayene;h;;", ";;;;", ...
                "material_P53;Çelik;kg;1.234.567,25;ğüşıöç"], sprintf('\r\n'));
            bom = uint8([239 187 191]);
            files = {[bom unicode2native(char(text), 'UTF-8')], unicode2native(char(text), 'UTF-8'), ...
                unicode2native(char(text), 'windows-1254'), [uint8([255 254]) unicode2native(char(text), 'UTF-16LE')], ...
                unicode2native(char(strrep(text, ';', sprintf('\t'))), 'windows-1254')};
            for k = 1:numel(files)
                [S, W] = gbd.prod.readShop(written(tc, files{k}));
                tc.verifyEmpty(W, sprintf('file %d', k));
                tc.verifyEqual(S.item.', ["lathe", "furnace", "ndt", "material_P53"]);
                tc.verifyEqual(S.price.', [1650.5 800 NaN 1234567.25]);
                tc.verifyEqual(S.source([2 4]).', ["İş ortağı", "ğüşıöç"]);
            end
        end

        function testUnclearPricesAreNotGuessed(tc)
            read = @(price) gbd.prod.readShop(written(tc, unicode2native(sprintf('Item code;Unit price\nlathe;%s\n', price), 'UTF-8')));
            good = {'1650', 1650; '1650,5', 1650.5; '1650.5', 1650.5; '1,650.50', 1650.5; '1.650,50', 1650.5; ...
                '0', 0; '0,650', 0.65; '1.234.567', 1234567; '12,3456', 12.3456; '1234.567', 1234.567; '1 650,5', 1650.5; '', NaN};
            for g = good.'
                S = read(g{1});
                tc.verifyEqual(S.price, g{2}, 'AbsTol', 1e-12, g{1});
            end
            % two readings, both named, and the price stays missing
            [S, W] = read('1.650');
            tc.verifyEqual(S.price, NaN);
            tc.verifyNumElements(W, 1);
            tc.verifyEqual(W.msg_tr, ['2. satırda, lathe kaleminde “1.650” iki türlü okunur: 1650 ya da 1,65. ' ...
                'Tahmin edilmedi, fiyat eksik sayıldı.']);
            tc.verifySubstring(W.action_en, '1650 or 1.65');
            [~, W] = read('2,000');
            tc.verifySubstring(W.msg_en, '2000 or 2.0');
            [~, W] = read('1.234');
            tc.verifySubstring(W.msg_tr, '1234 ya da 1,2340');
            for bad = {'1650 TL', '-5', '1.65.0', 'yok', '1,2,3'}
                [S, W] = read(bad{1});
                tc.verifyEqual(S.price, NaN, bad{1});
                tc.verifyEqual(W.code, 'shop_number', bad{1});
            end
        end

        function testRowsThatDoNotFit(tc)
            text = sprintf('Unit price;Item code\n5;lathe\n6;lathe\n7;\n8;lathes\n9;bearing_NU_216_ECP\n');
            [S, W] = gbd.prod.readShop(written(tc, unicode2native(text, 'UTF-8')));
            tc.verifyEqual(S.item.', ["lathe", "lathes", "bearing_NU_216_ECP"]);
            tc.verifyEqual(S.price.', [5 8 9]);
            tc.verifyEqual({W.code}, {'shop_twice', 'shop_no_item', 'shop_unknown'});
            tc.verifyTrue(startsWith(W(1).msg_en, 'Row 3'));
            tc.verifyError(@() gbd.prod.readShop(written(tc, unicode2native('a;b', 'UTF-8'))), 'gbd:prod:shop');
            tc.verifyError(@() gbd.prod.readShop(written(tc, uint8([]))), 'gbd:prod:shop');
            tc.verifyError(@() gbd.prod.readShop(fullfile(tempdir, 'no_such_list.csv')), 'gbd:prod:shop');
        end

        function testShopFileRoundTrip(tc)
            % the general model as the table of a shop, with prices that could read two ways
            T = gbd.prod.data('rates');
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            for lang = {'tr', 'en'}
                S = table([T.item; "material_P53"; "bearing_NU_216_ECP"; "material_x"], ...
                    [T.price; 1.234; 0.1 + 0.2; 1234.567], [T.(['source_' lang{1}]); "teklif; “A.Ş.”"; ""; "x"], ...
                    'VariableNames', {'item', 'price', 'source'});
                file = fullfile(folder, ['atölye-' lang{1} '.csv']);
                gbd.prod.writeShop(file, S, lang{1});
                [R, W] = gbd.prod.readShop(file);
                tc.verifyEmpty(W);
                tc.verifyEqual(R, S);
            end
            % the names help the reader
            tc.verifySubstring(fileread(file), 'CNC lathe;hour;1650');
            % the file gives the general model back, copy by copy
            it = item('planet');
            K = gbd.prod.cost(it.part, it.route, it.blank, it.heat, struct('rate_mode', 'shop', 'rates', R));
            G = gbd.prod.cost(it.part, it.route, it.blank, it.heat);
            tc.verifyEqual([K.lines.price], [G.lines.price]);
        end
    end
end

function it = item(id)
Q = prodFixture();
it = Q.items(arrayfun(@(i) strcmp(i.part.id, id), Q.items));
end

function [area, t] = lathe(part, vc, f)
% The surfaces of the section [mm²], and one cut over them, 2.5 mm longer at each end [min].
[area, way] = deal(0);
for s = part.profile
    d = s.p(1, 1) + s.p(end, 1);
    l = norm(s.p(end, :) - s.p(1, :));
    if d > 0 && l > 0
        area = area + pi * d * l;
        way = way + pi * d * (l + 5);
    end
end
t = way / (1000 * vc * f);
end

function t = opTime(op, it)
t = gbd.prod.opTime(op, it.part, it.route, it.blank, it.heat);
end

function file = written(tc, bytes)
% A file of these bytes in a folder of its own.
folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
file = fullfile(folder, 'list.csv');
fid = fopen(file, 'w');
fwrite(fid, bytes);
fclose(fid);
end
