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

        function testKeptPlansHaveOilEverywhere(tc, engine)
            % the full check of 24 December 2026 found teeth without oil, sumps without a window and
            % drillings with too little metal in these designs
            [Y, P] = oilCase(tc, ['kept_' engine]);
            own = Y.fed(~strcmp({Y.fed.how}, 'thrown'));
            tc.verifyEqual([own.jets], [own.wanted]);
            tc.verifyEqual([own.empty], zeros(1, numel(own)));
            A = gbd.cad.oil.addTo(P, Y);
            tc.verifyFalse(any(ismember({A.findings.code}, {'dry', 'no_oil', 'window_none', 'window_small', 'thin_wall', ...
                'rib_room', 'window_blocked', 'tube_long', 'no_room_bearing', 'no_room_mesh', 'no_post', 'no_room_sleeve'})), ...
                strjoin({A.findings.msg_en}, newline));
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
