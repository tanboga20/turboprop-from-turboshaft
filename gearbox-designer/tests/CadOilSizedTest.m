classdef CadOilSizedTest < matlab.unittest.TestCase
    %CADOILSIZEDTEST The oil system of designs whose housing was sized.
    %   Walls of unequal thickness, a ring round the nose, many ribs and a diaphragm coupling leave
    %   the oil lines other room than the plain housing does (tests/oilCase.m, codes with an s).

    properties (TestParameter)
        engine = {'t56_a1', 'ct7_9', 'm601e', 'twd10b', 'study_t700'}
    end

    methods (Test)
        function testWallsAreAsThickAsDrawn(tc)
            % the wide part of the housing has no radius of its own in cast.zones; its walls once
            % took the thickness of the nose
            [~, P] = oilCase(tc, 'pt6a_1971s');
            t = P.layout.cast.thick;
            at = @(k) gbd.cad.plan.wallAt(P.layout.cast, P.layout.walls(k).z);
            tc.verifyEqual({P.layout.walls.name}, {'rear', 'ring', 'ring', 'inner', 'front'});
            tc.verifyEqual([at(1), at(2), at(3), at(4), at(5)], [t.rear, t.shell, t.shell, t.front, t.nose]);
            tc.assertNotEqual(t.nose, t.shell);
            for p = P.parts(strcmp({P.parts.kind}, 'housing'))
                for f = p.features(startsWith({p.features.name}, 'Wall_'))
                    z = [f.args.z0, f.args.z1];
                    [far, k] = min(abs([P.layout.walls.z] - mean(z)));
                    tc.verifyLessThan(far, 1e-6 + diff(z) / 2);
                    tc.verifyEqual(diff(z), at(k), 'AbsTol', 1e-6, f.name);
                end
            end
        end

        function testBothEndsOfTheSumpHaveAnOutlet(tc)
            % the end walls of a sized housing are thicker than its shell
            for code = {'M1s', 'M4s', 'pt6a_1971s'}
                Y = oilCase(tc, code{1});
                tc.verifyTrue(all(ismember({'scavenge_rear', 'scavenge_front', 'chip_rear', 'chip_front'}, {Y.ports.id})), code{1});
            end
        end

        function testOilPassesADiaphragm(tc)
            % a diaphragm coupling leaves the carrier without a hub: the oil goes in round the rim
            % of its front plate, between the bolts of the disc
            [Y, P] = oilCase(tc, 'M1s');
            tc.assertEqual(P.layout.coupling.type, 'diaphragm');
            tc.verifyFalse(any(ismember({Y.findings.code}, {'dry', 'no_oil'})));
            b = Y.branches([Y.branches.rotating]);
            tc.assertNumElements(b, 1);
            tc.verifyEqual(b.sleeve.type, 'rim');
            n = P.layout.coupling.bolts.n;
            planets = numel(P.parts(strcmp({P.parts.id}, 'planet')).instances);
            tc.verifyEqual(mod(n, 2 * planets), 0);
            % the sleeve lets the oil inside it run out at its lowest place
            s = P.parts(0 < 0);
            for p = gbd.cad.oil.parts(Y)
                if strcmp(p.kind, 'sleeve')
                    s = p;
                end
            end
            q = s.features(strcmp({s.features.name}, 'Drain'));
            tc.assertNumElements(q, 1);
            i = s.instances;
            way = (q.args.to - q.args.from) * i.R.';
            tc.verifyGreaterThan(way(1:2) * Y.down.' / norm(way) / norm(Y.down), cosd(45));
        end

        function testSleeveStandsOnABearingSeat(tc)
            % this M601E has a diaphragm coupling, so its carrier has no hub, and the ring gear covers
            % the rim of the front plate. Behind the carrier stands the seat of a bearing: the sleeve
            % once found no place, and the second stage stayed dry
            [Y, P, lube] = oilCase(tc, 'kept_m601e_seat');
            tc.verifyFalse(any(ismember({Y.findings.code}, {'no_room_sleeve', 'no_oil', 'dry', 'no_room_bearing', 'pump_short'})));
            b = Y.branches([Y.branches.rotating]);
            S = b.sleeve;
            tc.assertEqual(S.type, 'seat');
            liner = P.parts(strcmp({P.parts.id}, 'liner_mid_front'));
            tc.verifyEqual(S.z_wall, liner.instances.t(3) + liner.params(strcmp({liner.params.name}, 'L')).value, 'AbsTol', 1e-9);
            % one line for both: the jets of the bearing stand still, those of the stage turn
            tc.verifyTrue(all(ismember({'stage2', 'mid_roller'}, b.serves)));
            tc.verifyEqual(arrayfun(@(j) startsWith(j.serves, 'mid'), b.jets), [b.jets.r_mm] == 0);
            tc.verifyEqual(nnz(arrayfun(@(q) any(strcmp({q.drills.in}, 'liner_mid_front')), Y.branches)), 1);
            op = struct('Q_pump', lube.Q_pump, 'p_set', lube.in.dpjet_kPa + 150, 'oil', char(lube.in.lube_oil), 'T_C', lube.in.Tin_C);
            C = gbd.calc.lube.circuit(b, op);
            tc.verifyGreaterThanOrEqual(C.jets.Q ./ C.jets.need, 1);
            % in the liner a hole inwards and one along the axis lead to the sleeve, with metal
            % between them and the drilling to the bearing. The oil in them is no faster than in a tube
            A = gbd.cad.oil.addTo(P, Y);
            tc.verifyFalse(any(ismember({A.findings.code}, {'thin_wall', 'rib_room'})));
            H = A.oil.holes(strcmp({A.oil.holes.part}, 'liner_mid_front') & strcmp({A.oil.holes.kind}, 'liner'));
            tc.assertNumElements(H, 3);
            up = H(arrayfun(@(q) abs(q.to(3) - q.from(3)) > 1, H));
            in = H(arrayfun(@(q) abs(q.to(3) - q.from(3)) < 1 && strcmp(q.serves, 'stage2'), H));
            own = H(strcmp({H.serves}, 'mid_roller'));
            tc.assertEqual([numel(up), numel(in), numel(own)], [1 1 1]);
            tc.verifyEqual(in.to, up.to, 'AbsTol', 1e-9);
            v = sum([b.jets([b.jets.r_mm] > 0).nom_Lmin]) / 6e4 ./ (pi / 4 * ([in.d_mm, up.d_mm] * 1e-3).^2);
            tc.verifyLessThanOrEqual(v, gbd.cad.oil.size('v_line') + 1e-9);
            line = b.drills(strcmp({b.drills.in}, 'housing_mid') & cellfun(@isempty, {b.drills.kind}));
            tc.verifyLessThanOrEqual(abs(line(end).to(3) - in.from(3)), in.d_mm / 4 + 1e-9);
            tc.verifyEqual(up.from(3), S.z_wall, 'AbsTol', 1e-9);
            e = own.from(1:2) / norm(own.from(1:2));
            far = abs(up.to(1) * e(2) - up.to(2) * e(1));
            tc.verifyGreaterThanOrEqual(far, (max(up.d_mm, in.d_mm) + own.d_mm) / 2 + gbd.cad.rule('liner_land') - 1e-9);
            % the part has them, 1.5 mm of steel stay round the one along the axis
            q = A.parts(strcmp({A.parts.id}, 'liner_mid_front'));
            i = q.instances;
            at = @(X) (X - i.t) * i.R;
            a = (0:30:330).' * pi / 180;
            ring = up.to(1:2) + (up.d_mm / 2 + 1.5) * [cos(a), sin(a)];
            tc.verifyTrue(all(partHolds(q, at([ring, repmat(S.z_wall - 0.2, 12, 1)]), 0)));
            tc.verifyFalse(any(partHolds(q, at([up.to(1:2), S.z_wall - 0.2; up.to + [0 0 0.2]; (up.to + in.from) / 2]), 0)));
            % the sleeve goes on from there: its own drilling begins at the same place
            p = gbd.cad.oil.parts(Y);
            p = p(strcmp({p.kind}, 'sleeve'));
            tc.assertNumElements(p, 1);
            i = p.instances;
            at = @(X) (X - i.t) * i.R;
            tc.verifyFalse(partHolds(p, at([up.to(1:2), S.z_wall + 0.2]), 0));
            tc.verifyTrue(all(partHolds(p, at([ring, repmat(S.z_wall + 0.2, 12, 1)]), 0)));
        end

        function testBearingKeepsItsLineWithoutTheSleeve(tc)
            % a shoulder of the liner half a millimetre too narrow: no hole for the oil of the
            % carrier keeps 2 mm of steel on both sides any more. The carrier has a message then,
            % and the bearing still gets its oil
            [~, P, lube] = oilCase(tc, 'kept_m601e_seat');
            k = find(strcmp({P.parts.id}, 'liner_mid_front'));
            n = {P.parts(k).params.name};
            P.parts(k).params(strcmp(n, 'flange_z0')).value = P.parts(k).params(strcmp(n, 'flange_z1')).value - 8.5;
            Y = gbd.cad.oil.system(P, lube);
            tc.verifyTrue(any(strcmp({Y.findings.code}, 'no_room_sleeve')));
            tc.verifyTrue(any(arrayfun(@(b) any(strcmp({b.drills.in}, 'liner_mid_front')), Y.branches)));
        end

        function testKeptPlansHaveOilEverywhere(tc, engine)
            % the full check of 24 December 2026 found teeth without oil, sumps without a window and
            % drillings with too little metal in these designs
            [Y, P] = oilCase(tc, ['kept_' engine]);
            own = Y.fed(~strcmp({Y.fed.how}, 'thrown'));
            tc.verifyEqual([own.jets], [own.wanted]);
            tc.verifyEqual([own.empty], zeros(1, numel(own)));
            A = gbd.cad.oil.addTo(P, Y);
            tc.verifyFalse(any(ismember({A.findings.code}, {'dry', 'no_oil', 'window_small', 'thin_wall', ...
                'rib_room', 'window_blocked', 'tube_long', 'no_room_bearing', 'no_room_mesh', 'no_post', 'no_room_sleeve'})), ...
                strjoin({A.findings.msg_en}, newline));
            % three of these plans are from the time when an outlet might stand on the flange bolts. The app says
            % so, and a new calculation lets their housings grow (CadOilSumpTest)
            tc.verifyEqual(ismember('window_none', {A.findings.code}), ismember(engine, {'ct7_9', 'm601e', 'twd10b'}));
        end

        function testALineBesideAThinPlate(tc)
            % the seat of the intermediate roller bearing of the T56 stands in a plate of 10 mm between
            % two joints. A drilling of 5 mm with 5 mm of metal round it needs 15 mm: the oil comes
            % by a tube beside the plate, and only a drilling along the axis goes into it
            [Y, P] = oilCase(tc, 'kept_t56_a1');
            b = Y.branches(strcmp({Y.branches.id}, 'ring_mid_stage'));
            [hole, cup] = deal(b.drills(1), b.drills(2));
            tc.assertEqual({hole.kind, cup.kind}, {'tube', 'cup'});
            plate = P.layout.joints(abs(P.layout.joints - b.jets(1).at(3)) < 10);
            tc.verifyEqual(diff(plate), 10, 'AbsTol', 1e-9);
            for q = b.drills
                across = norm(q.to(1:2) - q.from(1:2)) > 1;
                gap = max([plate(1) - max(q.from(3), q.to(3)), min(q.from(3), q.to(3)) - plate(2)]);
                tc.verifyTrue(~across || norm(q.to - b.jets(1).at) < 1e-6 || gap > q.d_mm / 2, ...
                    mat2str([q.from; q.to; q.d_mm, plate], 5));
            end
            % the tube is straight from the outside of the wall into its seat, and tilted by no more
            % than 5 degrees
            X = b.route(end - 1:end, :);
            u = diff(X) / norm(diff(X));
            tc.verifyLessThanOrEqual(abs(asind(u(3))), 5 + 1e-9);
            tc.verifyGreaterThan(abs(asind(u(3))), 0.1);
            tc.verifyLessThan(norm(b.outer(end, :) - hole.from), 1e-6);
            for x = [hole.from; hole.to; cup.from; cup.to].'
                tc.verifyLessThan(norm(cross(x.' - X(1, :), u)), 1e-6);
            end
            % the hole and the seat are drilled along the same line; both ends of the tube lie in them
            tc.verifyEqual(X(end, :), cup.to, 'AbsTol', 1e-9);
            tc.verifyEqual(norm(cup.to(1:2) - cup.from(1:2)), gbd.cad.oil.size('cup_depth'), 'AbsTol', 1e-9);
        end

        function testATubeComesInBesideAThinPlate(tc)
            % the middle plate of this M601E is 13.5 mm thick between its two joints, and all seats of
            % the second stage lie beside one of them. A drilling in the plate would need 15 mm; the
            % carrier and two roller bearings once got no oil. The hole in the wall now keeps its
            % distance from the joint, and the tube comes in at a slight slant
            [Y, P] = oilCase(tc, 'kept_m601e_thin');
            tc.verifyFalse(any(ismember({Y.findings.code}, {'no_room_sleeve', 'no_oil', 'dry', 'no_room_bearing', 'no_room_mesh'})));
            own = Y.fed(~strcmp({Y.fed.how}, 'thrown'));
            tc.verifyEqual([own.jets], [own.wanted]);
            tc.verifyEqual([own.empty], zeros(1, numel(own)));
            w = gbd.cad.rule('housing_wall');
            joints = P.layout.joints;
            plate = joints(1:2);
            tc.assertLessThan(diff(plate), 5 + 2 * w);
            for id = {'carrier', 'brg_inp_stage'}
                b = Y.branches(strcmp({Y.branches.id}, id{1}));
                [hole, cup] = deal(b.drills(1), b.drills(2));
                tc.assertEqual({hole.kind, cup.kind}, {'tube', 'cup'}, id{1});
                tc.verifyLessThan(cup.to(3) - plate(2), w + hole.d_mm / 2, id{1});
                tc.verifyGreaterThanOrEqual(min(abs(joints - b.outer(end, 3))), w + hole.d_mm / 2 - 1e-9, id{1});
                tube = [cup.from; hole.from];                  % what of it stands free
                u = diff(tube) / norm(diff(tube));
                tc.verifyGreaterThan(asind(abs(u(3))), 0.1, id{1});
                tc.verifyLessThanOrEqual(asind(abs(u(3))), gbd.cad.oil.size('tube_slant') + 1e-9, id{1});
                tc.verifyGreaterThanOrEqual(min(tube(:, 3)) - plate(2), hole.d_mm / 2 + gbd.cad.oil.size('tube_gap') - 1e-9, id{1});
            end
            % every hole has its metal, also where the slanted one opens into the bore of the seat
            A = gbd.cad.oil.addTo(P, Y);
            tc.verifyFalse(any(ismember({A.findings.code}, {'thin_wall', 'rib_room', 'window_blocked'})), ...
                strjoin({A.findings.msg_en}, newline));
            H = A.oil.holes(strcmp({A.oil.holes.part}, 'housing_mid') & strcmp({A.oil.holes.kind}, 'line'));
            tc.verifyTrue(any(abs(arrayfun(@(q) q.to(3) - q.from(3), H)) > 0.1));
            tc.verifyGreaterThanOrEqual([H.wall_mm], repmat(min(w, 5), 1, numel(H)));
            C = gbd.cad.oil.clearances(Y, P);
            tc.verifyGreaterThanOrEqual([C.gap_mm] - [C.need_mm], repmat(-1e-6, 1, numel(C)));
        end

        function testTheDrainPlugStandsBesideTheOutlet(tc)
            % the bays between the walls of this housing are too short for a drain plug beside the
            % outlets. It stands at the same height along the axis as the front outlet then, up the
            % side that the chip detector leaves free
            [Y, P] = oilCase(tc, 'kept_m601e_thin');
            tc.assertTrue(any(strcmp({Y.ports.id}, 'drain')), strjoin({Y.findings.msg_en}, newline));
            at = @(id) Y.ports(strcmp({Y.ports.id}, id)).at;
            [plug, out] = deal(at('drain'), at('scavenge_front'));
            tc.verifyEqual(plug(3), out(3), 'AbsTol', 1e-9);
            tc.verifyLessThan(plug(1), out(1) - 5);
            tc.verifyGreaterThan(plug(2), out(2));
            tc.verifyLessThan(plug(2) - out(2), 5);
            A = gbd.cad.oil.addTo(P, Y);
            tc.verifyFalse(any(strcmp({A.findings.code}, 'no_room_port')), strjoin({A.findings.code}));
            tc.verifyTrue(any(strcmp({A.oil.holes.serves}, 'drain')));
        end

        function testAHoleEndsAtTheBoreOfItsLiner(tc)
            % the rear liner of the input pinion of this CT7-9 holds two bearings, and its bores differ
            % by 20 mm. The hole to the wide one once went on through the bearing to the narrow bore
            [Y, P] = oilCase(tc, 'kept_ct7_9');
            A = gbd.cad.oil.addTo(P, Y);
            p = P.parts(strcmp({P.parts.id}, 'liner_pinion_rear'));
            own = A.oil.holes(strcmp({A.oil.holes.part}, p.id));
            tc.assertEqual({own.kind}, {'liner', 'liner'});
            r = zeros(1, 2);
            for i = 1:2
                [a, b] = deal(own(i).from - p.instances(1).t, own(i).to - p.instances(1).t);
                u = (a - b) / norm(a - b);
                tc.verifyEqual(partHolds(p, b + [0.4; 0.6] * u, 0), [false; true]);
                r(i) = norm(b(1:2));
            end
            tc.verifyGreaterThan(abs(diff(r)), 15);
            tc.verifyFalse(any(strcmp({A.findings.code}, 'thin_wall')));
        end

        function testNoDrillingGoesThroughTheBossOfAPin(tc)
            % a flexible pin has a boss on the front plate that stands round the hub. The oil once came in through
            % it, in a hole of 2 mm about 100 mm deep. It enters beside the boss and turns to the pin in the plate
            for place = {'kept_ct7_9', 'kept_twd10b'}
                [Y, P] = oilCase(tc, place{1});
                A = gbd.cad.oil.addTo(P, Y);
                S = Y.branches([Y.branches.rotating]).sleeve;
                tc.assertEqual(S.type, 'hub');
                tc.verifyGreaterThan(S.turn, 0);
                tc.verifyGreaterThanOrEqual(S.d_feed, 4);
                c = P.parts(strcmp({P.parts.kind}, 'carrier'));
                of = @(p, name) p.params(strcmp({p.params.name}, name)).value;
                pin = P.parts(strcmp({P.parts.kind}, 'pin'));
                at = vertcat(pin.instances.t);
                H = A.oil.holes(ismember({A.oil.holes.part}, {c.id, pin.id}));
                tc.verifyLessThanOrEqual([H.L_mm] ./ [H.d_mm], gbd.cad.oil.size('drill_ratio'), place{1});
                feeds = H(abs(arrayfun(@(h) h.from(3) - S.z_groove, H)) < 1e-6 & abs(arrayfun(@(h) h.to(3) - S.z_groove, H)) < 1e-6 ...
                    & abs([H.d_mm] - S.d_feed) < 1e-9);
                tc.verifyGreaterThanOrEqual(numel(feeds), size(at, 1), place{1});
                for h = feeds
                    [a, u] = deal(h.to(1:2), h.from(1:2) - h.to(1:2));
                    if norm(h.from(1:2)) < norm(h.to(1:2))
                        [a, u] = deal(h.from(1:2), -u);
                    end
                    v = at(:, 1:2) - a;                    % the tool comes along this line from far outside
                    far = v * u.' > 0;
                    beside = abs(v(far, :) * [-u(2); u(1)]) / norm(u);
                    tc.verifyGreaterThanOrEqual(min([beside; Inf]), of(c, 'boss_d') / 2 + S.d_feed / 2 + 0.99, place{1});
                end
                tc.verifyFalse(any(ismember({A.findings.code}, {'thin_wall', 'no_oil', 'dry', 'pump_short', 'no_room_bearing'})), ...
                    strjoin({A.findings.code}));
                % in the pin the hole lies near the line on which the load does not bend it: three times
                % the stress there stays below that of the core
                r = S.way(end, 1);
                a = norm(at(1, 1:2));
                off = atan2(r * sin(S.turn), a - r * cos(S.turn));
                tc.verifyLessThanOrEqual(3 * sin(off) * (of(pin, 'd_core') / of(pin, 'd_seat'))^3, 1);
            end
        end

        function testNarrowPostsGetASmallerDrilling(tc)
            % the posts of a carrier of the TWD-10B are too narrow for the usual drilling and the metal
            % round it. A smaller one brings the oil to the teeth, down to 3 mm
            [Y, P] = oilCase(tc, 'kept_twd10b');
            least = gbd.cad.oil.size('post_drill_min');
            tc.verifyEqual(least, 3);
            b = Y.branches([Y.branches.rotating]);
            d = [];
            for q = [b.drills]
                if startsWith(q.in, 'carrier') && q.plug && norm(q.to(1:2) - q.from(1:2)) < 1e-6
                    k = P.parts(strcmp({P.parts.id}, q.in)).params;
                    if norm(q.from(1:2)) > k(strcmp({k.name}, 'hub_d_out')).value / 2
                        d(end + 1) = q.d_mm; %#ok<AGROW>   % an oilway along the axis in a post, not in the hub
                    end
                end
            end
            tc.verifyGreaterThanOrEqual(min(d), least);
            tc.verifyLessThan(min(d), gbd.cad.oil.size('post_drill'));
        end

        function testClampsBetweenCloseRibs(tc)
            % 18 ribs on the nose: the tube lies over them, beside the middle of a gap, so that its
            % posts stand between two of them
            [Y, P] = oilCase(tc, 'M4s');
            tc.verifyEqual(P.layout.cast.ribs.n, 18);
            tc.verifyFalse(any(strcmp({Y.findings.code}, 'tube_clamp')));
            b = Y.branches(strcmp({Y.branches.id}, 'brg_prop_front'));
            tc.verifyLessThanOrEqual(max(b.spans_mm), b.span_mm);
            own = Y.clamps(strcmp({Y.clamps.branch}, b.id));
            nose = P.layout.cast.zones(~isnan(P.layout.cast.zones(:, 3)), 1);
            tc.verifyTrue(any(arrayfun(@(q) q.at(3) > nose, own)));
        end

        function testRibsTooCloseAreAFinding(tc)
            % 18 ribs of 7 mm on a nose of 149 mm leave 18.9 mm between them; a drilling of 5 mm with
            % 5 mm of metal round it and 3 mm to each rib needs 21 mm: the app says what stays dry
            [Y, P] = oilCase(tc, 'pt6a_1971s');
            r = max(P.layout.cast.zones(:, 3)) / 2;
            ribs = P.layout.cast.ribs;
            tc.verifyLessThan(2 * r * sind(180 / ribs.n) - ribs.t, 21);
            dry = Y.fed([Y.fed.jets] < [Y.fed.wanted]);
            tc.verifyNotEmpty(dry);
            tc.verifyTrue(all(startsWith({dry.part}, 'prop')), strjoin({dry.part}, ', '));
            tc.verifyEqual(nnz(strcmp({Y.findings.code}, 'no_oil')), numel(dry));
            tc.verifyTrue(any(strcmp({Y.findings.code}, 'no_room_bearing')));
        end
    end
end
