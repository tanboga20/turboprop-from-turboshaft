classdef SketchModelTest < matlab.unittest.TestCase
    %SKETCHMODELTEST The drawing model of the workspace without its page: entities, layers,
    %   snaps, edit operations, undo, the command line, the project file and DXF
    %   (gbd.sketch).
    %
    %   The expected numbers come from the geometry itself, worked out here or checked on the
    %   result (distances, tangents, areas), not from the functions under test.

    properties (Constant)
        EXACT = 1e-12
    end

    methods (Test)

        % ---- trim and extend
        function testTrimLineAtIntersection(tc)
            % the part clicked on stays, up to the crossing at (30, 0); with erase it goes
            [S, id] = lines(tc, [0 0 100 0; 20 -10 50 20]);
            tc.verifyEmpty(S.apply('trim', struct('id', id(1), 'at', [10 1])));
            tc.verifyEqual(S.get(id(1)).geom.p, [0 0; 30 0], 'AbsTol', tc.EXACT);
            S.undo();
            S.apply('trim', struct('id', id(1), 'at', [10 1], 'erase', true));
            tc.verifyEqual(S.get(id(1)).geom.p, [30 0; 100 0], 'AbsTol', tc.EXACT);
        end

        function testTrimWithSeveralCrossings(tc)
            % three crossings: the part between two of them, or the two beside it
            [S, id] = lines(tc, [0 0 100 0; 20 -5 20 5; 50 -5 50 5; 80 -5 80 5]);
            S.apply('trim', struct('id', id(1), 'at', [30 0]));
            tc.verifyEqual(S.get(id(1)).geom.p, [20 0; 50 0], 'AbsTol', tc.EXACT);
            S.undo();
            [msg, made] = S.apply('trim', struct('id', id(1), 'at', [30 0], 'erase', true));
            tc.verifyEmpty(msg);
            tc.verifyNumElements(made, 1);
            tc.verifyEqual(S.get(id(1)).geom.p, [0 0; 20 0], 'AbsTol', tc.EXACT);
            tc.verifyEqual(S.get(made).geom.p, [50 0; 100 0], 'AbsTol', tc.EXACT);
            S.undo();                               % only the edges named cut
            S.apply('trim', struct('id', id(1), 'at', [30 0], 'edges', id(4)));
            tc.verifyEqual(S.get(id(1)).geom.p, [0 0; 80 0], 'AbsTol', tc.EXACT);
        end

        function testTrimKeepsTheClickedPartOfEveryType(tc)
            % a circle about (0, 0), r = 50, cut by x = 30 in (30, -40) and (30, 40)
            [S, ~] = lines(tc, [30 -60 30 60]);
            c = S.add('circle', struct('p', [0 0], 'r', 50));
            half = acosd(0.6);
            S.apply('trim', struct('id', c, 'at', [51 0]));
            tc.verifyEqual(arcOf(S.get(c)), [360 - half, 2 * half], 'AbsTol', 1e-10);
            S.undo();
            S.apply('trim', struct('id', c, 'at', [-51 0]));
            tc.verifyEqual(arcOf(S.get(c)), [half, 360 - 2 * half], 'AbsTol', 1e-10);
            S.undo();
            S.apply('trim', struct('id', c, 'at', [-51 0], 'erase', true));
            tc.verifyEqual(arcOf(S.get(c)), [360 - half, 2 * half], 'AbsTol', 1e-10);

            % an arc over 0 degrees, cut by the x axis
            [S, ~] = lines(tc, [0 0 20 0]);
            a = S.add('arc', struct('p', [0 0], 'r', 10, 'a0', 300, 'a1', 60));
            S.apply('trim', struct('id', a, 'at', 10 * [cosd(30) sind(30)]));
            tc.verifyEqual(arcOf(S.get(a)), [0 60], 'AbsTol', 1e-10);
            S.undo();
            S.apply('trim', struct('id', a, 'at', 10 * [cosd(330) sind(330)]));
            tc.verifyEqual(arcOf(S.get(a)), [300 60], 'AbsTol', 1e-10);

            % a closed rectangle 100 x 50 cut by x = 40: its left part, over the start
            [S, ~] = lines(tc, [40 -10 40 60]);
            r = add(tc, S, 'rectangle', [0 0; 100 50]);
            S.apply('trim', struct('id', r, 'at', [0 25]));
            g = S.get(r).geom;
            tc.verifyFalse(g.closed);
            tc.verifyEqual(g.p, [40 50; 0 50; 0 0; 40 0], 'AbsTol', tc.EXACT);
        end

        function testTrimAtTouchingEntities(tc)
            % a circle that touches the line cuts it there, but the line does not divide the
            % circle; an end that lies on the line cuts too
            [S, id] = lines(tc, [0 0 100 0; 70 0 70 30]);
            c = S.add('circle', struct('p', [40 5], 'r', 5));
            S.apply('trim', struct('id', id(1), 'at', [50 0]));
            tc.verifyEqual(S.get(id(1)).geom.p, [40 0; 70 0], 'AbsTol', 1e-9);
            msg = S.apply('trim', struct('id', c, 'at', [40 10]));
            tc.verifyEqual(msg.key, 'trim_closed');
        end

        function testTrimAPolylineThatCrossesItself(tc)
            S = gbd.sketch.Sketch();
            id = S.add('polyline', struct('p', [0 0; 10 0; 10 10; 5 10; 5 -5]));
            S.apply('trim', struct('id', id, 'at', [10 5]));   % the loop from (5, 0) to (5, 0)
            g = S.get(id).geom;
            tc.verifyEqual(g.p([1 end], :), [5 0; 5 0], 'AbsTol', tc.EXACT);
            tc.verifyEqual(S.snap([10 10], 'endpoint', 1).p, [10 10]);
        end

        function testTrimRefusesWithoutACrossing(tc)
            [S, id] = lines(tc, [0 0 100 0; 0 10 100 10; 0 0 -10 5]);
            before = S.Model;
            msg = S.apply('trim', struct('id', id(1), 'at', [10 0]));
            tc.verifyEqual(msg.key, 'trim_none');   % parallel, and one that meets its end
            tc.verifyEqual(S.Model, before);
            t = S.add('text', struct('p', [0 0]), struct('text', 'A'));
            tc.verifyEqual(S.apply('trim', struct('id', t, 'at', [0 0])).key, 'curve_only');
        end

        function testExtendToBoundary(tc)
            % to the nearer of two boundaries, at the end that was clicked
            [S, id] = lines(tc, [0 0 10 0; 25 -5 25 5; 40 -5 40 5; -7 -5 -7 5]);
            S.apply('extend', struct('id', id(1), 'at', [9 0]));
            tc.verifyEqual(S.get(id(1)).geom.p, [0 0; 25 0], 'AbsTol', tc.EXACT);
            S.apply('extend', struct('id', id(1), 'at', [2 0]));
            tc.verifyEqual(S.get(id(1)).geom.p, [-7 0; 25 0], 'AbsTol', tc.EXACT);
            tc.verifyEqual(S.apply('extend', struct('id', id(1), 'at', [2 0])).key, 'extend_none');
        end

        function testExtendAnArcBothWays(tc)
            % r = 10 from 0 to 90 degrees: on to y = 5 at 150, back over 0 to y = -5 at 330
            [S, ~] = lines(tc, [-20 5 0 5; 0 -5 20 -5]);
            a = S.add('arc', struct('p', [0 0], 'r', 10, 'a0', 0, 'a1', 90));
            S.apply('extend', struct('id', a, 'at', [0 10]));
            tc.verifyEqual(arcOf(S.get(a)), [0 150], 'AbsTol', 1e-10);
            S.apply('extend', struct('id', a, 'at', [10 0]));
            tc.verifyEqual(arcOf(S.get(a)), [330 180], 'AbsTol', 1e-10);
            c = S.add('circle', struct('p', [0 0], 'r', 3));
            tc.verifyEqual(S.apply('extend', struct('id', c, 'at', [3 0])).key, 'extend_closed');
        end

        function testExtendTheEndOfAPolyline(tc)
            [S, ~] = lines(tc, [-30 20 60 20]);
            p = S.add('polyline', struct('p', [0 0; 30 0; 30 10]));
            S.apply('extend', struct('id', p, 'at', [30 9]));
            tc.verifyEqual(S.get(p).geom.p, [0 0; 30 0; 30 20], 'AbsTol', tc.EXACT);
        end

        % ---- offset
        function testOffsetLineAndArc(tc)
            [S, id] = lines(tc, [0 0 30 40]);
            [~, made] = S.apply('offset', struct('id', id, 'at', [0 40], 'distance', 5));
            tc.verifyEqual(S.get(made).geom.p, [-4 3; 26 43], 'AbsTol', tc.EXACT);
            [~, made] = S.apply('offset', struct('id', id, 'at', [30 0]));     % through the point
            tc.verifyEqual(S.get(made).geom.p(1, :), 24 * [0.8 -0.6], 'AbsTol', tc.EXACT);
            a = S.add('arc', struct('p', [5 5], 'r', 20, 'a0', 350, 'a1', 80));
            [~, in] = S.apply('offset', struct('id', a, 'at', [6 6], 'distance', 4));
            [~, out] = S.apply('offset', struct('id', a, 'at', [50 6], 'distance', 4));
            tc.verifyEqual([S.get(in).geom.r, S.get(out).geom.r], [16 24], 'AbsTol', tc.EXACT);
            tc.verifyEqual(arcOf(S.get(in)), [350 90], 'AbsTol', 1e-10);
        end

        function testOffsetThatVanishes(tc)
            S = gbd.sketch.Sketch();
            c = S.add('circle', struct('p', [0 0], 'r', 20));
            r = add(tc, S, 'rectangle', [0 0; 100 50]);
            n = numel(S.Model.entities);
            tc.verifyEqual(S.apply('offset', struct('id', c, 'at', [1 0], 'distance', 20)).key, 'offset_vanishes');
            tc.verifyEqual(S.apply('offset', struct('id', c, 'at', [1 0], 'distance', 21)).key, 'offset_vanishes');
            for d = [25 26 60]                      % half the height leaves a line, no area
                tc.verifyEqual(S.apply('offset', struct('id', r, 'at', [50 20], 'distance', d)).key, 'offset_vanishes');
            end
            tc.verifyEqual(S.apply('offset', struct('id', r, 'at', [50 0], 'distance', 5)).key, 'offset_side');
            tc.verifyEqual(S.apply('offset', struct('id', r, 'at', [50 20], 'distance', -5)).key, 'distance');
            tc.verifyNumElements(S.Model.entities, n);
        end

        function testOffsetPolyline(tc)
            S = gbd.sketch.Sketch();
            r = add(tc, S, 'rectangle', [0 0; 100 50]);
            [~, in] = S.apply('offset', struct('id', r, 'at', [50 20], 'distance', 5));
            tc.verifyEqual(corners(S.get(in)), [5 5; 5 45; 95 5; 95 45], 'AbsTol', 1e-10);
            [~, out] = S.apply('offset', struct('id', r, 'at', [110 60], 'distance', 5));  % from its corner
            tc.verifyEqual(corners(S.get(out)), [-5 -5; -5 55; 105 -5; 105 55], 'AbsTol', 1e-10);
            % open, one leg shorter than the distance: what stays is 10 from both legs
            p = S.add('polyline', struct('p', [0 0; 100 0; 100 5]));
            [~, made] = S.apply('offset', struct('id', p, 'at', [50 1], 'distance', 10));
            tc.verifyEqual(S.get(made).geom.p, [0 10; 100 - sqrt(75), 10], 'AbsTol', 1e-9);
        end

        function testOffsetFallsApartAtANeck(tc)
            % two squares 20 x 20 joined by a neck 4 high: 3 mm inside, two squares are left
            S = gbd.sketch.Sketch();
            p = [0 0; 20 0; 20 8; 40 8; 40 0; 60 0; 60 20; 40 20; 40 12; 20 12; 20 20; 0 20];
            id = S.add('polyline', struct('p', p, 'closed', true));
            [msg, made] = S.apply('offset', struct('id', id, 'at', [1 1], 'distance', 3));
            tc.verifyEmpty(msg);
            tc.assertNumElements(made, 2);
            for k = made
                I = gbd.sketch.geom.info(S.Model, k);
                tc.verifyGreaterThan(I.area, 14 ^ 2 - 1e-9);    % 14 x 14 and a tip into the neck
                tc.verifyLessThan(I.area, 14 ^ 2 + 12);
            end
            verifyDistance(tc, S, id, made, 3);
        end

        function testOffsetWithArcs(tc)
            % a slot 60 long, r = 10: inside and outside, and a corner sharper than its fillet
            S = gbd.sketch.Sketch();
            slot = S.add('polyline', struct('p', [0 -10; 60 -10; 60 10; 0 10], 'b', [0 1 0 1], 'closed', true));
            for d = [4 -4]
                [~, made] = S.apply('offset', struct('id', slot, 'at', [30 (10 - sign(d))], 'distance', abs(d)));
                I = gbd.sketch.geom.info(S.Model, made);
                r = 10 - d;
                tc.verifyEqual(I.area, 120 * r + pi * r ^ 2, 'RelTol', 1e-9);
                verifyDistance(tc, S, slot, made, abs(d));
            end
            round1 = add(tc, S, 'rectangle', [100 0; 200 50]);
            S.apply('fillet', struct('ids', round1, 'at', [100 0], 'r', 6));
            [~, made] = S.apply('offset', struct('id', round1, 'at', [150 20], 'distance', 10));
            tc.verifyEqual(corners(S.get(made)), [110 10; 110 40; 190 10; 190 40], 'AbsTol', 1e-7);
        end

        function testOffsetKeepsItsDistance(tc)
            % star-shaped polygons with straight and curved sides that do not cross themselves:
            % every curve that comes out is as far from the polygon as asked
            R = RandStream('mt19937ar', 'Seed', 0);
            tried = 0;
            for k = 1:40
                n = 5 + mod(k, 8);
                a = (0.8 * rand(R, n, 1) + (0:n - 1).') * 360 / n;
                r = 30 + 40 * rand(R, n, 1);
                b = (rand(R, n, 1) - 0.5) * 0.4 * (mod(k, 2) == 0);
                S = gbd.sketch.Sketch();
                id = S.add('polyline', struct('p', r .* [cosd(a), sind(a)], 'b', b, 'closed', true));
                P = gbd.sketch.geom.pieces('polyline', S.get(id).geom);
                C = gbd.sketch.geom.crossings(P, P);
                if nnz(C(:, 1) < C(:, 2)) > n
                    continue
                end
                tried = tried + 1;
                for at = {[0 0], [500 1]}
                    for d = [0.5 4 9]
                        [msg, made] = S.apply('offset', struct('id', id, 'at', at{1}, 'distance', d));
                        tc.assertEmpty(msg, sprintf('%d %g', k, d));
                        verifyDistance(tc, S, id, made, d);
                        tc.verifyTrue(all(arrayfun(@(e) e.geom.closed, S.get(made))));
                    end
                end
            end
            tc.verifyGreaterThan(tried, 25);
        end

        % ---- fillet and chamfer
        function testFilletTangentAndRadius(tc)
            % two lines that cross at (10, 5), in each of their four corners
            u = [cosd(20) sind(20)];
            v = [cosd(75) sind(75)];
            x = [10 5];
            r = 7;
            for su = [-1 1]
                for sv = [-1 1]
                    [S, id] = lines(tc, [x - 60 * u, x + 60 * u; x - 50 * v, x + 50 * v]);
                    [msg, made] = S.apply('fillet', struct('ids', id, 'at', x + [20 * su * u; 15 * sv * v], 'r', r));
                    tc.assertEmpty(msg);
                    g = S.get(made).geom;
                    tc.verifyEqual(g.r, r, 'AbsTol', tc.EXACT);
                    tc.verifyEqual(abs((g.p - x) * [-u(2); u(1)]), r, 'AbsTol', tc.EXACT);
                    tc.verifyEqual(abs((g.p - x) * [-v(2); v(1)]), r, 'AbsTol', tc.EXACT);
                    corner = 55 + 70 * (su ~= sv);              % the angle between the two sides
                    long = r / tand(corner / 2);
                    tc.verifyEqual(mod(g.a1 - g.a0, 360), 180 - corner, 'AbsTol', 1e-10);
                    tc.verifyEqual(g.p, x + (su * u + sv * v) / norm(su * u + sv * v) * r / sind(corner / 2), 'AbsTol', 1e-11);
                    tc.verifyEqual(ends(S.get(id(1))), sortrows([x + su * long * u; x + su * 60 * u]), 'AbsTol', 1e-11);
                    tc.verifyEqual(ends(S.get(id(2))), sortrows([x + sv * long * v; x + sv * 50 * v]), 'AbsTol', 1e-11);
                    tc.verifyEqual(ends(S.get(made)), sortrows([x + su * long * u; x + sv * long * v]), 'AbsTol', 1e-11);
                end
            end
        end

        function testFilletLengthensLines(tc)
            % lines that stop before their corner (0, 0), and the corner itself with r = 0
            [S, id] = lines(tc, [20 0 50 0; 0 30 0 60]);
            S.apply('fillet', struct('ids', id, 'at', [40 0; 0 40], 'r', 5));
            tc.verifyEqual(ends(S.get(id(1))), [5 0; 50 0], 'AbsTol', tc.EXACT);
            tc.verifyEqual(ends(S.get(id(2))), [0 5; 0 60], 'AbsTol', tc.EXACT);
            S.undo();
            [msg, made] = S.apply('fillet', struct('ids', id, 'at', [40 0; 0 40], 'r', 0));
            tc.verifyEmpty(msg);
            tc.verifyEmpty(made);
            tc.verifyEqual(ends(S.get(id(1))), [0 0; 50 0], 'AbsTol', tc.EXACT);
            tc.verifyEqual(ends(S.get(id(2))), [0 0; 0 60], 'AbsTol', tc.EXACT);
            S.undo();                               % the arc alone
            S.apply('fillet', struct('ids', id, 'at', [40 0; 0 40], 'r', 5, 'trim', false));
            tc.verifyEqual(ends(S.get(id(1))), [20 0; 50 0]);
            tc.verifyNumElements(S.Model.entities, 3);
        end

        function testFilletBetweenLineAndArcOnEachSide(tc)
            % the x axis and the upper half of a circle, R = 50, r = 5: outside the centre is
            % R + r from (0, 0), inside R - r, and r above the axis
            for right = [-1 1]
                for in = [true false]
                    [S, id] = lines(tc, [-100 0 100 0]);
                    a = S.add('arc', struct('p', [0 0], 'r', 50, 'a0', -20, 'a1', 200));
                    onLine = [right * (50 + 30 * (1 - 2 * in)), 0];
                    [msg, made] = S.apply('fillet', struct('ids', [id a], 'at', [onLine; 0 50], 'r', 5));
                    tc.assertEmpty(msg);
                    g = S.get(made).geom;
                    far = 50 + 5 * (1 - 2 * in);
                    tc.verifyEqual(g.p, [right * sqrt(far ^ 2 - 25), 5], 'AbsTol', 1e-11);
                    tc.verifyEqual(g.r, 5, 'AbsTol', tc.EXACT);
                    e = ends(S.get(id));
                    tc.verifyEqual(sum(abs(e(:, 1) - g.p(1)) < 1e-10), 1);      % cut below the centre
                    tc.verifyTrue(any(abs(e(:, 1) - 100 * right * (1 - 2 * in)) < 1e-10));  % the clicked side
                    t = 50 * g.p / norm(g.p);       % where the arcs touch
                    d = ends(S.get(a)) - t;
                    tc.verifyEqual(min(vecnorm(d, 2, 2)), 0, 'AbsTol', 1e-10);
                    tc.verifyLessThan(abs(mod(S.get(a).geom.a1 - S.get(a).geom.a0, 360) ...
                        - (200 - atan2d(5, abs(g.p(1))))), 1e-9);
                end
            end
        end

        function testFilletBetweenArcsAndCircles(tc)
            % a circle stays whole; between two circles apart the arc touches both
            S = gbd.sketch.Sketch();
            a = S.add('circle', struct('p', [0 0], 'r', 20));
            b = S.add('circle', struct('p', [60 0], 'r', 10));
            [msg, made] = S.apply('fillet', struct('ids', [a b], 'at', [10 17; 55 9], 'r', 30));
            tc.assertEmpty(msg);
            g = S.get(made).geom;
            tc.verifyEqual([norm(g.p), norm(g.p - [60 0])], [50 40], 'AbsTol', 1e-10);
            tc.verifyGreaterThan(g.p(2), 0);
            tc.verifyLessThan(mod(g.a1 - g.a0, 360), 180);
            tc.verifyEqual({S.get(a).type, S.get(b).type}, {'circle', 'circle'});
            % two arcs that cross at (0, 30): the arc below lies r inside both
            S = gbd.sketch.Sketch();
            a = S.add('arc', struct('p', [-40 0], 'r', 50, 'a0', 0, 'a1', 80));
            b = S.add('arc', struct('p', [40 0], 'r', 50, 'a0', 100, 'a1', 180));
            [msg, made] = S.apply('fillet', struct('ids', [a b], 'at', [10 5; -10 5], 'r', 4));
            tc.assertEmpty(msg);
            g = S.get(made).geom;
            tc.verifyEqual(g.p, [0, sqrt(46 ^ 2 - 40 ^ 2)], 'AbsTol', 1e-10);
        end

        function testFilletOfPolylineCorners(tc)
            % the four corners of a rectangle 100 x 50, one click each; the last piece ends
            % where the first starts
            S = gbd.sketch.Sketch();
            r = add(tc, S, 'rectangle', [0 0; 100 50]);
            for at = [1 1; 99 1; 99 49; 1 49].'
                [msg, made] = S.apply('fillet', struct('ids', r, 'at', at.', 'r', 10));
                tc.verifyEmpty(msg);
                tc.verifyEmpty(made);
            end
            I = gbd.sketch.geom.info(S.Model, r);
            tc.verifyEqual(I.length, 300 - 80 + 20 * pi, 'AbsTol', 1e-10);
            tc.verifyEqual(I.area, 5000 - 400 + 100 * pi, 'AbsTol', 1e-9);
            tc.verifyEqual(I.centre, [50 25], 'AbsTol', 1e-10);
            tc.verifyEqual(numel(S.get(r).geom.b), 8);
            % a square used up by its corners is a circle in four pieces
            q = add(tc, S, 'rectangle', [0 0; 20 20]);
            for at = [1 1; 19 1; 19 19; 1 19].'
                tc.verifyEmpty(S.apply('fillet', struct('ids', q, 'at', at.', 'r', 10)));
            end
            I = gbd.sketch.geom.info(S.Model, q);
            tc.verifyEqual([I.length, I.area], [20 * pi, 100 * pi], 'AbsTol', 1e-9);
            tc.verifyEqual(numel(S.get(q).geom.b), 4);
        end

        function testFilletWithTheEndOfAPolyline(tc)
            % the last piece of a polyline and a line; a piece in the middle can be cut, but
            % not lengthened
            [S, id] = lines(tc, [80 -50 80 50]);
            p = S.add('polyline', struct('p', [0 30; 0 0; 60 0]));
            [msg, ~] = S.apply('fillet', struct('ids', [p id], 'at', [40 0; 80 30], 'r', 8));
            tc.verifyEmpty(msg);
            tc.verifyEqual(S.get(p).geom.p, [0 30; 0 0; 72 0], 'AbsTol', 1e-11);
            tc.verifyEqual(ends(S.get(id)), [80 8; 80 50], 'AbsTol', 1e-11);
            S.undo();
            msg = S.apply('fillet', struct('ids', [p id], 'at', [0 20; 80 30], 'r', 8));
            tc.verifyEqual(msg.key, 'parallel');
            r = add(tc, S, 'rectangle', [100 0; 120 20]);
            msg = S.apply('fillet', struct('ids', [r id], 'at', [110 0; 80 30], 'r', 8));
            tc.verifyEqual(msg.key, 'fillet_closed');
        end

        function testFilletRefuses(tc)
            [S, id] = lines(tc, [0 0 100 0; 0 20 100 20; 0 0 0 30]);
            before = S.Model;
            key = @(ids, at, r) S.apply('fillet', struct('ids', ids, 'at', at, 'r', r)).key;
            tc.verifyEqual(key(id(1:2), [50 0; 50 20], 5), 'parallel');
            tc.verifyEqual(key(id([1 3]), [50 0; 0 20], 30), 'fillet_large');  % nothing of the shorter stays
            tc.verifyEqual(key(id([1 3]), [50 0; 0 20], 31), 'fillet_large');
            tc.verifyEqual(key(id([1 3]), [50 0; 0 20], -1), 'size');
            tc.verifyEqual(key(id([1 3]), [50 0], 5), 'two');
            tc.verifyEqual(key(id(1), [50 0], 5), 'no_corner');
            tc.verifyEqual(S.Model, before);
            c = S.add('circle', struct('p', [50 60], 'r', 10));        % 40 above the second line
            tc.verifyEqual(key([id(2) c], [50 20; 50 50], 5), 'fillet_none');
        end

        function testChamferLengths(tc)
            [S, id] = lines(tc, [0 0 100 0; 0 0 0 60]);
            [msg, made] = S.apply('chamfer', struct('ids', id, 'at', [50 0; 0 30], 'd', [3 7]));
            tc.verifyEmpty(msg);
            tc.verifyEqual(ends(S.get(made)), [0 7; 3 0], 'AbsTol', tc.EXACT);
            tc.verifyEqual(ends(S.get(id(1))), [3 0; 100 0], 'AbsTol', tc.EXACT);
            tc.verifyEqual(ends(S.get(id(2))), [0 7; 0 60], 'AbsTol', tc.EXACT);
            S.undo();                               % 2 x 30 degrees
            [~, made] = S.apply('chamfer', struct('ids', id, 'at', [50 0; 0 30], 'd', 2, 'angle', 30));
            tc.verifyEqual(ends(S.get(made)), [0 2 * tand(30); 2 0], 'AbsTol', tc.EXACT);
            S.undo();
            key = @(a) S.apply('chamfer', a).key;
            a = struct('ids', id, 'at', [50 0; 0 30], 'd', 60);
            tc.verifyEqual(key(a), 'chamfer_large');
            a.d = 2;
            a.angle = 90;                           % never reaches the other line
            tc.verifyEqual(key(a), 'chamfer_angle');
            c = S.add('circle', struct('p', [0 0], 'r', 20));
            tc.verifyEqual(key(struct('ids', [id(1) c], 'at', [50 0; 0 20], 'd', 2)), 'chamfer_lines');
        end

        function testChamferOfAPolylineCorner(tc)
            S = gbd.sketch.Sketch();
            r = add(tc, S, 'rectangle', [0 0; 100 50]);
            tc.verifyEmpty(S.apply('chamfer', struct('ids', r, 'at', [99 49], 'd', [4 6])));
            tc.verifyEqual(corners(S.get(r)), [0 0; 0 50; 94 50; 100 0; 100 46], 'AbsTol', tc.EXACT);
        end

        % ---- moves
        function testMirrorRotateMoveCopy(tc)
            [S, id] = lines(tc, [10 0 20 0]);
            a = S.add('arc', struct('p', [0 0], 'r', 10, 'a0', 350, 'a1', 40));
            S.apply('move', struct('ids', [id a], 'by', [5 -3]));
            tc.verifyEqual(S.get(id).geom.p, [15 -3; 25 -3]);
            S.apply('rotate', struct('ids', [id a], 'centre', [5 -3], 'angle', 90));
            tc.verifyEqual(S.get(id).geom.p, [5 7; 5 17]);
            tc.verifyEqual(arcOf(S.get(a)), [80 50], 'AbsTol', 1e-10);
            S.apply('rotate', struct('ids', a, 'centre', [5 -3], 'angle', -90));
            tc.verifyEqual(arcOf(S.get(a)), [350 50], 'AbsTol', 1e-10);
            % mirrored about the line at 45 degrees through the centre: 40 becomes 50, 350 100
            [~, made] = S.apply('mirror', struct('ids', a, 'axis', [5 -3; 6 -2]));
            tc.verifyEqual(arcOf(S.get(made)), [50 50], 'AbsTol', 1e-10);
            tc.verifyEqual(S.get(made).geom.p, [5 -3], 'AbsTol', tc.EXACT);
            tc.verifyEqual(arcOf(S.get(a)), [350 50], 'AbsTol', 1e-10);        % the original stays
            [~, made] = S.apply('copy', struct('ids', id, 'by', [10 0; 20 0]));
            tc.verifyEqual(S.get(made(1)).geom.p, [15 7; 15 17]);
            tc.verifyEqual(S.get(made(2)).geom.p, [25 7; 25 17]);
            tc.verifyNumElements(made, 2);
            S.apply('scale', struct('ids', id, 'centre', [5 7], 'factor', 2.5));
            tc.verifyEqual(S.get(id).geom.p, [5 7; 5 32]);
        end

        function testMirroredPolylineAndText(tc)
            % a bulge turns the other way; a text stays readable on the other side of its point
            S = gbd.sketch.Sketch();
            p = S.add('polyline', struct('p', [0 0; 10 0; 10 5], 'b', [0 1 0]));
            t = S.add('text', struct('p', [3 1]), struct('text', 'AB', 'anchor', 'lb'));
            S.apply('mirror', struct('ids', [p t], 'axis', [0 0; 0 1], 'copy', false));
            tc.verifyEqual(S.get(p).geom.p, [0 0; -10 0; -10 5], 'AbsTol', tc.EXACT);
            tc.verifyEqual(S.get(p).geom.b, [0; -1; 0]);
            tc.verifyEqual({S.get(t).geom.p, S.get(t).props.anchor}, {[-3 1], 'rb'});
            S.apply('rotate', struct('ids', t, 'centre', [0 0], 'angle', 180));
            tc.verifyEqual({S.get(t).geom.p, S.get(t).props.anchor}, {[3 -1], 'lt'});
            S.apply('rotate', struct('ids', t, 'centre', [3 -1], 'angle', -90));      % read from the right
            tc.verifyEqual({S.get(t).geom.dir, S.get(t).props.anchor}, {90, 'rb'});
            tc.verifyEqual(S.apply('mirror', struct('ids', p, 'axis', [1 1; 1 1])).key, 'axis');
            tc.verifyEqual(S.apply('scale', struct('ids', p, 'centre', [0 0], 'factor', 0)).key, 'factor');
        end

        % ---- split, join, explode, blocks
        function testSplitJoinAndExplode(tc)
            [S, id] = lines(tc, [0 0 30 0]);
            [~, made] = S.apply('split', struct('id', id, 'at', [20 1; 10 -1]));
            tc.verifyEqual(S.get(id).geom.p, [0 0; 10 0], 'AbsTol', tc.EXACT);
            tc.verifyEqual(vertcat(S.get(made(2)).geom.p), [20 0; 30 0], 'AbsTol', tc.EXACT);
            tc.verifyEqual(S.apply('split', struct('id', id, 'at', [-5 0])).key, 'split_end');
            c = S.add('circle', struct('p', [0 0], 'r', 5));
            tc.verifyEqual(S.apply('split', struct('id', c, 'at', [5 0])).key, 'split_circle');
            [~, other] = S.apply('split', struct('id', c, 'at', [0 5; 0 -5]));
            tc.verifyEqual(sortrows([arcOf(S.get(c)); arcOf(S.get(other))]), [90 180; 270 180], 'AbsTol', 1e-10);
            % ends 5e-7 mm apart join, ends 2e-6 mm apart do not
            [S, id] = lines(tc, [0 0 10 0; 10 10 10 5e-7; 10 10 0 10; 0 2e-6 0 10]);
            tc.verifyEmpty(S.apply('join', struct('ids', id)));
            tc.verifyNumElements(S.Model.entities, 1);
            g = S.get(id(1)).geom;
            tc.verifyFalse(g.closed);
            tc.verifyEqual(g.p, [0 0; 10 0; 10 10; 0 10; 0 0], 'AbsTol', 1e-5);
            S.undo();
            S.apply('join', struct('ids', id, 'tol', 1e-5));
            tc.verifyTrue(S.get(id(1)).geom.closed);
            [msg, made] = S.apply('explode', struct('ids', id(1)));
            tc.verifyEmpty(msg);
            tc.verifyNumElements(made, 4);
            tc.verifyTrue(all(strcmp({S.get(made).type}, 'line')));
            tc.verifyEqual(S.apply('explode', struct('ids', made)).key, 'explode');
        end

        function testJoinKeepsArcs(tc)
            % a half circle between two lines, one of them drawn from its far end
            [S, id] = lines(tc, [0 0 30 0; 0 20 30 20]);
            a = S.add('arc', struct('p', [30 10], 'r', 10, 'a0', 270, 'a1', 90));
            tc.verifyEmpty(S.apply('join', struct('ids', [id a])));
            I = gbd.sketch.geom.info(S.Model, id(1));
            tc.verifyEqual(I.length, 60 + 10 * pi, 'AbsTol', 1e-10);
            tc.verifyEqual(I.box, [0 0 40 20], 'AbsTol', 1e-10);
            [~, made] = S.apply('explode', struct('ids', id(1)));
            back = S.get(made);
            tc.verifyEqual(arcOf(back(strcmp({back.type}, 'arc'))), [270 180], 'AbsTol', 1e-10);
        end

        function testBlocks(tc)
            % a block of a line and a circle, placed turned, scaled and mirrored; its contents
            % are snapped to, cut others and come out again
            [S, id] = lines(tc, [0 0 10 0]);
            c = S.add('circle', struct('p', [10 0], 'r', 2));
            [msg, made] = S.apply('block', struct('ids', [id c], 'name', 'Pim', 'base', [0 0]));
            tc.verifyEmpty(msg);
            tc.verifyNumElements(S.Model.entities, 1);
            tc.verifyEqual(S.snap([10.2 0.1], 'centre', 1).p, [10 0]);
            two = S.add('block', struct('p', [100 0], 'angle', 90, 'scale', 3, 'flip', true), struct('name', 'Pim'));
            tc.verifyEqual(S.snap([100 30], {'centre', 'endpoint'}, 1).p, [100 30], 'AbsTol', tc.EXACT);
            l = S.add('line', struct('p', [80 10; 120 10]));
            S.apply('trim', struct('id', l, 'at', [85 10]));
            tc.verifyEqual(S.get(l).geom.p, [80 10; 100 10], 'AbsTol', tc.EXACT);
            [~, parts] = S.apply('explode', struct('ids', two));
            e = S.get(parts);
            tc.verifyEqual(e(2).geom, struct('p', [100 30], 'r', 6), 'AbsTol', tc.EXACT);
            tc.verifyEqual(S.apply('trim', struct('id', made, 'at', [5 0])).key, 'block_first');
            tc.verifyEqual(S.apply('block', struct('ids', l, 'name', 'pim', 'base', [0 0])).key, 'block_exists');
            [~, msg] = S.add('block', struct('p', [0 0]), struct('name', 'Yok'));
            tc.verifyEqual(msg.key, 'block_missing');
        end

        % ---- dimensions
        function testDimensionsMeasure(tc)
            dim = @(kind, p, at, dir) gbd.sketch.entity('dim', struct('p', p, 'at', at, 'dir', dir), struct('kind', kind));
            text = @(e, lang) gbd.sketch.dimText(e, lang);
            tc.verifyEqual(text(dim('linear', [0 0; 30 40], [0 50], 0), 'tr'), '30');
            tc.verifyEqual(text(dim('linear', [0 0; 30 40], [50 0], 90), 'tr'), '40');
            tc.verifyEqual(text(dim('aligned', [0 0; 30.25 0], [0 5], 0), 'tr'), '30,25');
            tc.verifyEqual(text(dim('aligned', [0 0; 30.25 0], [0 5], 0), 'en'), '30.25');
            tc.verifyEqual(text(dim('radius', [0 0; 3 4], [9 9], 0), 'tr'), 'R5');
            tc.verifyEqual(text(dim('diameter', [0 0; 3 4], [9 9], 0), 'tr'), 'Ø10');
            tc.verifyEqual(text(dim('angle', [0 0; 10 0; 0 10], [5 5], 0), 'tr'), '90°');
            tc.verifyEqual(text(dim('angle', [0 0; 10 0; 0 10], [-5 -5], 0), 'tr'), '270°');
            e = gbd.sketch.entity('dim', struct('p', [0 0; 25 0], 'at', [0 5]), struct('before', 'Ø', 'after', ' k5'));
            tc.verifyEqual(text(e, 'tr'), 'Ø25 k5');
            e.props.text = '24,9';
            tc.verifyEqual(text(e, 'tr'), 'Ø24,9 k5');
        end

        function testDimensionsFollowTheirEntities(tc)
            [S, id] = lines(tc, [0 0 100 0]);
            c = S.add('circle', struct('p', [0 50], 'r', 10));
            d = S.add('dim', struct('p', [0 0; 100 0], 'at', [50 10], 'ref', [id 1; id 2]));
            r = S.add('dim', struct('p', [0 50; 10 50], 'at', [20 50], 'ref', [c 0; c 0]), struct('kind', 'radius'));
            measured = @(k) gbd.sketch.measure(S.get(k));
            tc.verifyEqual(S.get(d).layer, 'OLCU');
            S.modify(id, struct('geom', struct('p', [0 0; 80 0])));
            tc.verifyEqual(measured(d), 80, 'AbsTol', tc.EXACT);
            S.modify(c, struct('geom', struct('r', 14)));
            tc.verifyEqual(measured(r), 14, 'AbsTol', tc.EXACT);
            S.apply('move', struct('ids', id, 'by', [5 7]));
            tc.verifyEqual(S.get(d).geom.p, [5 7; 85 7], 'AbsTol', tc.EXACT);
            tc.verifyEqual(S.get(d).geom.at, [45 17], 'AbsTol', 1e-9);         % its line goes along
            % moved alone, only its line goes
            S.apply('move', struct('ids', d, 'by', [0 3]));
            tc.verifyEqual(S.get(d).geom.p, [5 7; 85 7], 'AbsTol', tc.EXACT);
            % cut in the middle, the far end is that of the second part
            S.add('line', struct('p', [40 0; 40 20]));
            S.add('line', struct('p', [60 0; 60 20]));
            [~, made] = S.apply('trim', struct('id', id, 'at', [50 7], 'erase', true));
            tc.verifyEqual(S.get(d).geom.ref, [id 1; made 2]);
            tc.verifyEqual(measured(d), 80, 'AbsTol', tc.EXACT);
            % erased, the dimension keeps its points and loses the link
            S.remove(id);
            tc.verifyEqual(S.get(d).geom.ref, [0 0; made 2]);
            tc.verifyEqual(measured(d), 80, 'AbsTol', tc.EXACT);
            % copied with its line, it measures the copy
            [~, two] = S.apply('copy', struct('ids', [c r], 'by', [100 0]));
            tc.verifyEqual(S.get(two(2)).geom.ref, [two(1) 0; two(1) 0]);
        end

        function testAngleDimensionFollows(tc)
            [S, id] = lines(tc, [0 0 50 0; 0 0 30 30]);
            d = S.add('dim', struct('p', [0 0; 50 0; 30 30], 'at', [20 8], 'ref', [0 0; id(1) 1; id(2) 1]), struct('kind', 'angle'));
            tc.verifyEqual(gbd.sketch.measure(S.get(d)), 45, 'AbsTol', 1e-10);
            S.apply('rotate', struct('ids', id(2), 'centre', [0 0], 'angle', 15));
            tc.verifyEqual(gbd.sketch.measure(S.get(d)), 60, 'AbsTol', 1e-10);
        end

        function testDrawnParts(tc)
            % every type is drawn with elements of a sheet, in both languages
            M = sample().Model;
            for e = M.entities
                for lang = {'tr', 'en'}
                    p = gbd.sketch.prims(M, e, lang{1});
                    tc.verifyGreaterThan(numel(p), 0, e.type);
                    tc.verifyTrue(all(ismember({p.type}, {'line', 'arc', 'circle', 'text'})), e.type);
                end
            end
            % the line of a dimension 10 above what it measures, its text above the line
            e = gbd.sketch.entity('dim', struct('p', [0 0; 50 0], 'at', [25 10]), struct());
            p = gbd.sketch.prims(M, e, 'tr');
            tc.verifyEqual(p(1).p, [0 10; 50 10], 'AbsTol', tc.EXACT);
            t = p(strcmp({p.type}, 'text'));
            tc.verifyEqual({t.text, t.p(1)}, {'50', 25}, 'AbsTol', tc.EXACT);
            tc.verifyGreaterThan(t.p(2) - t.h / 2, 10);
            % beside an upright line it is read from the right
            e = gbd.sketch.entity('dim', struct('p', [0 0; 0 50], 'at', [-10 25], 'dir', 90), struct());
            t = gbd.sketch.prims(M, e, 'tr');
            t = t(strcmp({t.type}, 'text'));
            tc.verifyEqual({t.a0, t.p(2)}, {90, 25}, 'AbsTol', tc.EXACT);
            tc.verifyLessThan(t.p(1) + t.h / 2, -10);
        end

        % ---- snaps and selection
        function testSnapBesideASingleEntity(tc)
            % every kind of snap point where only one entity is near
            modes = {'endpoint', 'midpoint', 'centre', 'intersection', 'quadrant', 'perpendicular', 'tangent', 'nearest'};
            S = lines(tc, [0 0 100 0]);
            tc.verifyEqual(S.snap([99 1], modes, 3).p, [100 0]);
            tc.verifyEmpty(S.snap([30 1], modes(1:7), 3));
            tc.verifyEqual(S.snap([30 1], modes, 3).p, [30 0], 'AbsTol', tc.EXACT);
            S = gbd.sketch.Sketch();
            S.add('circle', struct('p', [0 0], 'r', 10));
            tc.verifyEqual(S.snap([9.5 1], modes, 3).type, 'quadrant');
            tc.verifyEqual(S.snap([1 1], modes, 3).type, 'centre');
            S = gbd.sketch.Sketch();
            S.add('point', struct('p', [5 5]));
            tc.verifyEqual(S.snap([5.5 5], modes, 3).p, [5 5]);
        end

        function testSnapModes(tc)
            [S, id] = lines(tc, [0 0 100 0; 60 -20 60 40]);
            c = S.add('circle', struct('p', [20 30], 'r', 10));
            at = @(p, mode, varargin) S.snap(p, mode, 3, varargin{:});
            tc.verifyEqual(at([99 1], 'endpoint').p, [100 0]);
            tc.verifyEqual(at([99 1], 'endpoint').ref, [id(1) 2]);
            tc.verifyEqual(at([51 1], 'midpoint').p, [50 0]);
            tc.verifyEqual(at([21 30], 'centre').p, [20 30]);
            tc.verifyEqual(at([21 30], 'centre').ref, [c 0]);
            tc.verifyEqual(at([61 1], 'intersection').p, [60 0], 'AbsTol', tc.EXACT);
            tc.verifyEqual(at([61 1], 'intersection').id, id);
            tc.verifyEqual(at([20 41], 'quadrant').p, [20 40]);
            from = struct('from', [35 25]);
            tc.verifyEqual(at([36 1], 'perpendicular', from).p, [35 0], 'AbsTol', tc.EXACT);
            tc.verifyEqual(at([59 24], 'perpendicular', from).p, [60 25], 'AbsTol', tc.EXACT);
            tc.verifyEqual(at([20 21], 'perpendicular', struct('from', [20 0])).p, [20 20], 'AbsTol', tc.EXACT);
            % from (20, 10) the tangents touch at 30 degrees below the centre line
            t = at([20 + 10 * cosd(30), 24], 'tangent', struct('from', [20 10])).p;
            tc.verifyEqual(t, [20 + 10 * cosd(30), 25], 'AbsTol', 1e-11);
            tc.verifyEqual((t - [20 30]) * (t - [20 10]).', 0, 'AbsTol', 1e-10);
            tc.verifyEmpty(at([20 25], 'tangent', struct('from', [20 32])));   % from inside
            tc.verifyEqual(at([31 1], 'nearest').p, [31 0], 'AbsTol', tc.EXACT);
            tc.verifyEqual(at([-11 -19], 'grid').p, [-10 -20]);
            tc.verifyEmpty(at([-11 -24], 'grid', struct('grid', 25)));
            % the nearest of several, objects before the grid, nothing out of reach
            all1 = {'endpoint', 'midpoint', 'intersection', 'grid', 'nearest'};
            tc.verifyEqual(at([59 1], all1).type, 'intersection');
            tc.verifyEqual(at([99.9 0], all1).type, 'endpoint');
            tc.verifyEqual(at([80 0.5], all1).type, 'nearest');
            tc.verifyEmpty(at([80 9], {'endpoint', 'intersection'}));
        end

        function testSnapPointsForTheCanvas(tc)
            [S, ~] = lines(tc, [0 0 100 0; 60 -20 60 40]);
            add(tc, S, 'rectangle', [10 -5; 30 5]);
            P = gbd.sketch.geom.snapPoints(S.Model, {'endpoint', 'midpoint', 'intersection'});
            kinds = {P.type};
            tc.verifyEqual([nnz(strcmp(kinds, 'endpoint')), nnz(strcmp(kinds, 'midpoint')), ...
                nnz(strcmp(kinds, 'intersection'))], [8 6 3]);
            S.apply('layer_set', struct('name', 'KESIM', 'visible', false));
            tc.verifyEmpty(gbd.sketch.geom.snapPoints(S.Model, {'endpoint'}));
            tc.verifyEmpty(S.snap([0 0], 'endpoint', 5));
        end

        function testSelection(tc)
            [S, id] = lines(tc, [0 0 100 0; 0 10 100 10]);
            t = S.add('text', struct('p', [0 40], 'h', 5), struct('text', 'Göbek'));
            c = S.add('circle', struct('p', [50 100], 'r', 20));
            tc.verifyEqual(S.selectAt([50 9], 2), id(2));
            tc.verifyEmpty(S.selectAt([50 5], 2));
            tc.verifyEqual(S.selectAt([5 42], 1), t);
            tc.verifyEmpty(S.selectAt([50 100], 2));                           % the inside of a circle
            tc.verifyEqual(S.selectAt([50 119], 2), c);
            tc.verifyEqual(S.selectBox([-5 -5; 105 5], false), id(1));         % wholly inside
            tc.verifyEqual(S.selectBox([40 -5; 60 15], false), zeros(1, 0));
            tc.verifyEqual(S.selectBox([60 15; 40 -5], true), id);             % reaches into it
            tc.verifyEqual(S.selectBox([49 99; 51 101], true), zeros(1, 0));   % within the circle
            S.select([id t]);
            S.select(id(1), 'toggle');
            S.select(c, 'add');
            tc.verifyEqual(S.Selection, [id(2) t c]);
            S.apply('erase');                       % the selection, and it is empty then
            tc.verifyEqual([S.Model.entities.id], id(1));
            tc.verifyEmpty(S.Selection);
            tc.verifyEqual(S.apply('erase').key, 'select');
        end

        % ---- undo, layers, input
        function testUndoRedoRoundTrip(tc)
            % 40 random operations; undone one by one every drawing before comes back, and
            % redone the last
            R = RandStream('mt19937ar', 'Seed', 0);
            [S, ~] = lines(tc, 100 * rand(R, 12, 4));
            S.add('circle', struct('p', [50 50], 'r', 30));
            add(tc, S, 'rectangle', [20 20; 70 60]);
            first = S.steps();
            seen = {S.Model};
            ops = {'move', 'copy', 'rotate', 'mirror', 'trim', 'extend', 'offset', 'fillet', 'erase', 'split'};
            for k = 1:200
                id = [S.Model.entities.id];
                pick = id(randi(R, numel(id), 1, 2));
                a = struct('ids', pick(1), 'by', 10 * rand(R, 1, 2), 'centre', [0 0], 'angle', 360 * rand(R), ...
                    'axis', 100 * rand(R, 2), 'at', 100 * rand(R, 1, 2), 'distance', 5 * rand(R), 'r', 5 * rand(R));
                op = ops{randi(R, numel(ops))};
                if strcmp(op, 'fillet')
                    a.ids = pick;
                    a.at = 100 * rand(R, 2);
                end
                before = S.Model;
                msg = S.apply(op, a);
                if isempty(msg)
                    seen{end + 1} = S.Model; %#ok<AGROW>
                else
                    tc.verifyEqual(S.Model, before);
                end
                if numel(seen) > 40
                    break
                end
            end
            tc.assertGreaterThan(numel(seen), 40);
            for k = numel(seen) - 1:-1:1
                tc.verifyEmpty(S.undo());
                tc.assertEqual(S.Model, seen{k});
            end
            tc.verifyEqual(S.steps(), first);
            for k = 2:numel(seen)
                S.redo();
            end
            tc.verifyEqual(S.Model, seen{end});
            tc.verifyEqual(S.redo().key, 'redo_none');
            S.undo();                               % a new change ends what could be redone
            S.add('line', struct('p', [0 0; 1 1]));
            [~, canRedo] = S.steps();
            tc.verifyEqual(canRedo, 0);
        end

        function testUndoKeepsAHundredSteps(tc)
            S = gbd.sketch.Sketch();
            for k = 1:130
                S.add('line', struct('p', [0 0; k 1]));
            end
            while isempty(S.undo())
            end
            tc.verifyNumElements(S.Model.entities, 30);
            tc.verifyEqual(S.undo().key, 'undo_none');
        end

        function testLockedLayerRejectsEdits(tc)
            [S, id] = lines(tc, [0 0 100 0; 50 -10 50 10]);
            S.apply('layer_set', struct('name', 'KESIM', 'locked', true));
            before = S.Model;
            a = struct('ids', id(1), 'at', [10 0], 'by', [1 1], 'centre', [0 0], 'angle', 5, 'factor', 2, ...
                'axis', [0 0; 1 1], 'distance', 3, 'geom', struct('p', [0 0; 1 1]), 'name', 'A', 'base', [0 0], ...
                'r', 2, 'd', 2);
            for op = {'erase', 'modify', 'move', 'copy', 'rotate', 'mirror', 'scale', 'trim', 'extend', 'offset', ...
                    'split', 'join', 'explode', 'block', 'fillet', 'chamfer'}
                msg = S.apply(op{1}, a);
                tc.assertNotEmpty(msg, op{1});
                tc.verifyEqual(msg.key, 'locked', op{1});
                tc.verifySubstring(msg.tr, 'Kesim');
                tc.verifySubstring(msg.en, 'Cut');
                tc.verifyEqual(S.Model, before);
            end
            [~, msg] = S.add('line', struct('p', [0 0; 1 1]));
            tc.verifyEqual(msg.key, 'locked');
            other = S.add('line', struct('p', [20 -9; 20 9]), [], 'YARDIMCI');
            S.apply('trim', struct('id', other, 'at', [20 5]));                % it still cuts
            tc.verifyEqual(S.get(other).geom.p, [20 0; 20 9], 'AbsTol', tc.EXACT);
        end

        function testLayers(tc)
            S = gbd.sketch.Sketch();
            tc.verifyEqual({S.Model.layers.name}, {'KESIM', 'OLCU', 'YAZI', 'YARDIMCI'});
            titles = @(lang) arrayfun(@(l) string(gbd.sketch.layerTitle(l, lang)), S.Model.layers);
            tc.verifyEqual(titles('tr'), ["Kesim", "Ölçü", "Yazı", "Yardımcı"]);
            tc.verifyEmpty(S.apply('layer_add', struct('name', 'Göbek 1', 'color', 5, 'linetype', 'hidden')));
            tc.verifyEqual(S.Model.layers(5).name, 'GOBEK_1');
            tc.verifyEqual(gbd.sketch.layerTitle(S.Model.layers(5), 'en'), 'Göbek 1');
            S.apply('layer_use', struct('name', 'göbek 1'));
            id = S.add('line', struct('p', [0 0; 1 1]));
            tc.verifyEqual(S.get(id).layer, 'GOBEK_1');
            key = @(op, a) S.apply(op, a).key;
            tc.verifyEqual(key('layer_remove', struct('name', 'GOBEK_1')), 'layer_current');
            S.apply('layer_use', struct('name', 'KESIM'));
            tc.verifyEqual(key('layer_remove', struct('name', 'GOBEK_1')), 'layer_used');
            tc.verifyEqual(key('layer_remove', struct('name', 'OLCU')), 'layer_fixed');
            tc.verifyEqual(key('layer_add', struct('name', 'gobek 1')), 'layer_exists');
            tc.verifyEqual(key('layer_add', struct('name', ' ')), 'layer_name');
            tc.verifyEqual(key('layer_set', struct('name', 'YOK', 'locked', true)), 'layer_missing');
            tc.verifyEqual(key('layer_set', struct('name', 'OLCU', 'color', 300)), 'layer_color');
            S.modify(id, struct('layer', 'YARDIMCI'));
            tc.verifyEmpty(S.apply('layer_remove', struct('name', 'GOBEK_1')));
            S.apply('layer_set', struct('name', 'KESIM', 'visible', false));
            [~, msg] = S.add('line', struct('p', [0 0; 1 1]));
            tc.verifyEqual(msg.key, 'hidden');
        end

        function testEntitiesThatAreNone(tc)
            S = gbd.sketch.Sketch();
            wrong = {
                'line', struct('p', [1 1; 1 1]), struct(), 'length'
                'line', struct('p', [1 1]), struct(), 'number'
                'line', struct('p', [0 0; NaN 1]), struct(), 'number'
                'line', struct('p', [0 0; 2e6 1]), struct(), 'far'
                'line', struct(), struct(), 'number'
                'circle', struct('p', [0 0], 'r', 0), struct(), 'radius'
                'circle', struct('p', [0 0], 'r', -4), struct(), 'radius'
                'circle', struct('p', [0 0], 'r', 'x'), struct(), 'number'
                'arc', struct('p', [0 0], 'r', 2, 'a0', 30, 'a1', 30), struct(), 'length'
                'polyline', struct('p', [2 2; 2 2; 2 2]), struct(), 'length'
                'text', struct('p', [0 0]), struct('text', '  '), 'text'
                'text', struct('p', [0 0]), struct('text', repmat('ş', 1, 40)), 'text'
                'text', struct('p', [0 0], 'h', 0), struct('text', 'A'), 'height'
                'datum', struct('p', [0 0]), struct('letter', 'O'), 'letter'
                'surface', struct('p', [0 0]), struct('Ra', -1), 'roughness'
                'gdt', struct('p', [0 0]), struct('characteristic', 'flatness', 'value', 0.02, 'datums', {{'A'}}), 'gdt_datum_form'
                'gdt', struct('p', [0 0]), struct('characteristic', 'none', 'value', 0.02), 'characteristic'
                'dim', struct('p', [0 0; 0 9], 'at', [0 5]), struct('kind', 'linear'), 'length'
                'line', struct('p', [0 0; 1 1]), struct('key', {{1 2}}), 'property'
                };
            for k = 1:size(wrong, 1)
                [id, msg] = S.add(wrong{k, 1:3});
                tc.verifyEmpty(id);
                tc.assertNotEmpty(msg, sprintf('%d', k));
                tc.verifyEqual(msg.key, wrong{k, 4}, sprintf('%d', k));
            end
            tc.verifyEmpty(S.Model.entities);
            % a corner given twice is one, a polyline back at its start is closed
            id = S.add('polyline', struct('p', [0 0; 5 0; 5 0; 5 5; 0 0]));
            tc.verifyEqual(S.get(id).geom, struct('p', [0 0; 5 0; 5 5], 'b', zeros(3, 1), 'closed', true));
        end

        function testNoInputThrows(tc)
            % arguments that are missing, of another size or no numbers: a message, never an
            % error, and the drawing stays
            S = sample();
            R = RandStream('mt19937ar', 'Seed', 1);
            ids = [S.Model.entities.id];
            junk = {[], NaN, [1 2 3], 'x', 1e9, [Inf 0], zeros(0, 2), {1}, -1, 0, [0 0; 0 0], [5 5; 5 5], ids, 999};
            names = {'ids', 'id', 'at', 'by', 'centre', 'angle', 'axis', 'factor', 'distance', 'r', 'd', 'tol', ...
                'base', 'edges', 'copy', 'trim', 'erase'};
            ops = {'erase', 'modify', 'move', 'copy', 'rotate', 'mirror', 'scale', 'trim', 'extend', 'offset', ...
                'split', 'join', 'explode', 'block', 'fillet', 'chamfer'};
            for k = 1:1500
                op = ops{randi(R, numel(ops))};
                a = struct('ids', ids(randi(R, numel(ids), 1, 1 + mod(k, 2))), 'at', 60 * rand(R, 1 + mod(k, 2), 2), 'name', 'B');
                for n = names(randi(R, numel(names), 1, 3))
                    a.(n{1}) = junk{randi(R, numel(junk))};
                end
                try
                    [M, msg] = gbd.sketch.apply(S.Model, op, a);
                catch err
                    tc.assertFail(sprintf('%s: %s\n%s', op, getReport(err, 'extended', 'hyperlinks', 'off'), jsonencode(a)));
                end
                if ~isempty(msg)
                    tc.verifyEqual(M, S.Model);
                    tc.verifyNotEmpty(msg.tr);
                end
            end
            tc.verifyError(@() S.apply('paint'), 'gbd:sketch:op');
        end

        function testParseCommandAliasesAndCoordinates(tc)
            parse = @(varargin) gbd.sketch.parseCommand(varargin{:});
            for word = {'kırp', 'tr', 'TR', 'KIRP', 'kirp', ' Trim ', 'Quick  Trim'}
                tc.verifyEqual(parse(word{1}).name, 'trim', word{1});
            end
            tc.verifyEqual(parse('ÇİZGİ').name, 'line');
            tc.verifyEqual(parse('ötele').name, parse('O').name);
            tc.verifyEqual({parse('Corner').name, parse('Profile').name}, {'fillet', 'polyline'});
            point = @(varargin) parse(varargin{:}).p;
            tc.verifyEqual(point('12,30'), [12 30]);
            tc.verifyEqual(point('12.5,-30'), [12.5 -30]);
            tc.verifyEqual(point('12,5;30'), [12.5 30]);
            tc.verifyEqual(point('12.5;30'), [12.5 30]);
            tc.verifyEqual(point('12,5'), [12 5]);
            tc.verifyEqual(point('@10,0', [5 5]), [15 5]);
            tc.verifyEqual(point('@2,5;-1', [5 5]), [7.5 4]);
            tc.verifyEqual(point('@50<30', [1 2]), [1 + 50 * cosd(30), 27], 'AbsTol', tc.EXACT);
            tc.verifyEqual(point('@12,5<-90°', [1 2]), [1 -10.5], 'AbsTol', tc.EXACT);
            tc.verifyEqual(point('50<90', [1 2]), [0 50], 'AbsTol', tc.EXACT);
            tc.verifyEqual({parse('25').kind, parse('25').value}, {'number', 25});
            tc.verifyEqual({parse('2,5', [], 'number').kind, parse('2,5', [], 'number').value}, {'number', 2.5});
            tc.verifyEqual(parse('').kind, 'empty');
            for bad = {'12,5,30', '@', '@5', '1<2<3', '5;', '12..5', '-', 'foo', '1.234,5;x'}
                cmd = parse(bad{1});
                tc.verifyEqual(cmd.kind, 'error', bad{1});
                tc.verifySubstring(cmd.msg.tr, bad{1});
            end
            T = gbd.sketch.commands();              % no word calls two commands
            words = [T{:, 2}];
            tc.verifyNumElements(unique(words), numel(words));
            for k = 1:size(T, 1)
                for word = T{k, 2}
                    tc.verifyEqual(parse(word{1}).name, T{k, 1}, word{1});
                end
            end
        end

        function testShapes(tc)
            shape = @(varargin) gbd.sketch.shape(varargin{:});
            [~, g] = shape('polygon', [0 0; 10 0], 6);
            tc.verifyEqual(vecnorm(diff(g.p([1:end 1], :)), 2, 2), 10 * ones(6, 1), 'AbsTol', tc.EXACT);
            [type, g] = shape('arc3', [10 0; 0 -10; -10 0]);       % over the bottom
            tc.verifyEqual({type, g.p, g.r}, {'arc', [0 0], 10}, 'AbsTol', tc.EXACT);
            tc.verifyEqual([g.a0 g.a1], [180 0], 'AbsTol', 1e-10);
            [~, g] = shape('arc3', [10 0; 0 10; -10 0]);
            tc.verifyEqual([g.a0 g.a1], [0 180], 'AbsTol', 1e-10);
            [~, g] = shape('circle3', [7 4; 2 9; -3 4]);
            tc.verifyEqual([g.p g.r], [2 4 5], 'AbsTol', tc.EXACT);
            [~, g] = shape('arc', [1 1; 6 1; 1 -9]);
            tc.verifyEqual([g.r g.a0 g.a1], [5 0 270], 'AbsTol', 1e-10);
            [~, g] = shape('curve', [0 0; 10 5; 20 0; 30 5], 8);
            tc.verifyEqual(g.p(1:8:end, :), [0 0; 10 5; 20 0; 30 5]);
            [~, ~, msg] = shape('arc3', [0 0; 1 1; 2 2]);
            tc.verifyEqual(msg.key, 'collinear');
            [~, ~, msg] = shape('rectangle', [0 0; 5 0]);
            tc.verifyEqual(msg.key, 'length');
            [~, ~, msg] = shape('polygon', [0 0; 5 0], 2);
            tc.verifyEqual(msg.key, 'sides');
            tc.verifyEqual(gbd.sketch.geom.ortho([10 10], [30 12]), [30 10]);
            tc.verifyEqual(gbd.sketch.geom.ortho([10 10], [12 -30]), [10 -30]);
        end

        % ---- crossings
        function testCrossingsAgainstEquations(tc)
            % lines and circles at random: their common points solve both equations, and there
            % are as many as the distances of the centres ask for
            R = RandStream('mt19937ar', 'Seed', 2);
            n = 400;
            L = [100 * rand(R, n, 4), zeros(n, 5)];
            c = 100 * rand(R, 2 * n, 2);
            r = 5 + 45 * rand(R, 2 * n, 1);
            C = [c + [r, zeros(2 * n, 1)], c + [r, zeros(2 * n, 1)], c, r, zeros(2 * n, 1), 360 * ones(2 * n, 1)];
            A = C(1:n, :);
            B = C(n + 1:end, :);
            [x, y, s] = gbd.sketch.geom.meet(L, A);
            off = abs((L(:, 3) - L(:, 1)) .* (A(:, 6) - L(:, 2)) - (L(:, 4) - L(:, 2)) .* (A(:, 5) - L(:, 1))) ...
                ./ hypot(L(:, 3) - L(:, 1), L(:, 4) - L(:, 2));
            tc.verifyEqual(sum(~isnan(x), 2), 2 * (off < A(:, 7)));
            tc.verifyLessThan(max(abs(hypot(x - A(:, 5), y - A(:, 6)) - A(:, 7)), [], 'all'), 1e-10);
            u = (L(:, 3:4) - L(:, 1:2)) ./ hypot(L(:, 3) - L(:, 1), L(:, 4) - L(:, 2));
            tc.verifyLessThan(max(abs([x - L(:, 1) - s .* u(:, 1); y - L(:, 2) - s .* u(:, 2)]), [], 'all'), 1e-10);
            [x, y] = gbd.sketch.geom.meet(A, B);
            d = hypot(A(:, 5) - B(:, 5), A(:, 6) - B(:, 6));
            tc.verifyEqual(sum(~isnan(x), 2), 2 * (d < A(:, 7) + B(:, 7) & d > abs(A(:, 7) - B(:, 7))));
            tc.verifyLessThan(max(abs(hypot(x - B(:, 5), y - B(:, 6)) - B(:, 7)), [], 'all'), 1e-9);
        end

        function testTouchingAndParallel(tc)
            full = @(c, r) [c + [r 0], c + [r 0], c, r, 0, 360];
            count = @(A, B) nnz(~isnan(gbd.sketch.geom.meet(A, B)));
            line = @(p) [p, zeros(1, 5)];
            tc.verifyEqual(count(full([0 0], 10), full([25 0], 15)), 1);       % from outside
            tc.verifyEqual(count(full([0 0], 10), full([6 8], 20)), 1);        % the smaller inside
            tc.verifyEqual(count(full([6 8], 20), full([0 0], 10)), 1);
            tc.verifyEqual(count(full([0 0], 10), full([0 0], 10)), 0);
            tc.verifyEqual(count(full([0 0], 10), full([0 0], 4)), 0);
            tc.verifyEqual(count(line([-5 10 5 10]), full([0 0], 10)), 1);
            tc.verifyEqual(count(line([-5 10.001 5 10.001]), full([0 0], 10)), 0);
            tc.verifyEqual(count(line([0 0 10 0]), line([20 0 30 0])), 0);     % along one line
            [x, y] = gbd.sketch.geom.meet(full([6 8], 20), full([0 0], 10));
            tc.verifyEqual([x(1) y(1)], [-6 -8], 'AbsTol', 1e-9);
        end

        % ---- files
        function testStructRoundTrip(tc)
            % every type, block and layer comes back bit by bit, through a project file too
            S = sample();
            [T, msg] = gbd.sketch.Sketch.fromStruct(S.toStruct());
            tc.verifyEmpty(msg);
            tc.verifyTrue(isequaln(T.Model, S.Model));
            P = struct('language', 'tr', 'design', struct('inputs', struct()), 'tools', containers.Map(), ...
                'ui', struct('lastTool', ''));
            P.tools('cad.sketch') = struct('inputs', S.toStruct());
            Q = gbd.project.decode(gbd.project.encode(P));
            T = gbd.sketch.Sketch.fromStruct(Q.tools('cad.sketch').inputs);
            tc.verifyTrue(isequaln(T.Model, S.Model));
            tc.verifyEqual(T.add('line', struct('p', [0 0; 1 1])), S.add('line', struct('p', [0 0; 1 1])));
        end

        function testDamagedFiles(tc)
            for text = {'{}', 'x', '[1,2]', '{"format":2}', '{"format":1,"layers":[]}'}
                [S, msg] = gbd.sketch.Sketch.fromStruct(struct('drawing', text{1}));
                tc.verifyEqual(msg.key, 'load_bad', text{1});
                tc.verifyEqual(S.Model, gbd.sketch.empty());
            end
            [S, msg] = gbd.sketch.Sketch.fromStruct(struct());
            tc.verifyEmpty(msg);
            [S, ~] = deal(S, msg);
            S.add('line', struct('p', [0 0; 1 1]));
            S.add('circle', struct('p', [0 0], 'r', 5));
            text = strrep(S.toStruct().drawing, '"r":5', '"r":-5');
            [S, msg] = gbd.sketch.Sketch.fromStruct(struct('drawing', text));
            tc.verifyEqual(msg.key, 'load_partial');
            tc.verifyNumElements(S.Model.entities, 1);
        end

        function testDxfRoundTrip(tc)
            % the five entities of the file: read into the model and written again nothing
            % changes, a polyline with arcs and a turned text included
            none = [];
            D.layers = struct('name', {'GOVDE', 'EKSEN', 'KENAR-2'}, 'color', {5, 1, 200}, ...
                'ltype', {'CONTINUOUS', 'CENTER', 'DASHED'});
            D.entities = [
                item('LINE', 'GOVDE', [0.1 0.2; 30 1 / 3], none, none, none, '', none)
                item('CIRCLE', 'EKSEN', [5 6], pi, none, none, '', none)
                item('ARC', 'KENAR-2', [5 6], 7.25, 350, 10, '', none)
                item('ARC', 'KENAR-2', [5 6], 7.25, 0, 360, '', none)
                item('POLYLINE', 'GOVDE', [0 0; 10 0; 10 10], none, none, none, '', none)
                item('POLYLINE', 'GOVDE', [0 0; 10 0; 10 10; 0 0], none, none, none, '', none)
                item('POLYLINE', 'GOVDE', [0 0; 10 0; 10 10; 0 0], none, none, none, '', none)
                item('TEXT', 'EKSEN', [1 2], none, none, none, 'Göbek Ø40 ^1', 3.5)
                item('TEXT', 'EKSEN', [1 9], none, 90, none, 'dik', 5)
                ].';
            D.entities(7).b = [0; 1; -0.25; 0];
            D.ltscale = 1;
            file = [tempname '.dxf'];
            tc.addTeardown(@() delete(file));
            gbd.cad.dxf.write(file, D);
            [M, R] = gbd.sketch.readDxf(file);
            tc.verifyEqual({R.state, isempty(R.left), R.unit, R.smooth}, {'read', true, '', 0});
            tc.verifyEqual({M.layers.linetype}, {'continuous', 'center', 'hidden'});
            [back, notes] = gbd.sketch.toDrawing(M, 'tr');
            tc.verifyEmpty(notes);
            tc.verifyEqual(back, D, 'RelTol', 1e-9);
        end

        function testDxfOfEveryType(tc)
            % signs, dimensions and blocks go as lines, arcs and texts, and it is said
            S = sample();
            [D, notes] = gbd.sketch.toDrawing(S.Model, 'en');
            tc.verifyEqual({notes.key}, {'dxf_phantom', 'dxf_parts'});
            file = [tempname '.dxf'];
            tc.addTeardown(@() delete(file));
            gbd.cad.dxf.write(file, D);
            [M, R] = gbd.sketch.readDxf(file);
            tc.verifyEmpty(R.left);
            tc.verifyNumElements(M.entities, numel(D.entities));
            b = gbd.sketch.geom.extent(S.Model);
            tc.verifyEqual(gbd.sketch.geom.extent(M), b, 'AbsTol', 1e-6);
        end

        % ---- speed and texts
        function testSpeedOfALargeDrawing(tc)
            % 5000 entities: each operation in a fraction of a second, undo at once (printed); a limit
            % is some ten times what a slow machine needs, so that only a runaway trips it
            R = RandStream('mt19937ar', 'Seed', 3);
            p = 800 * rand(R, 5000, 2);
            q = p + 30 * (rand(R, 5000, 2) - 0.5);
            E = repmat(struct('type', 'line', 'geom', []), 1, 5000);
            for k = 1:5000
                if mod(k, 5) == 0
                    E(k).type = 'arc';
                    E(k).geom = struct('p', p(k, :), 'r', 12, 'a0', 10, 'a1', 200);
                else
                    E(k).geom = struct('p', [p(k, :); q(k, :)]);
                end
            end
            S = gbd.sketch.Sketch();
            time = struct();
            t = tic; S.apply('add', struct('entities', E)); time.add = toc(t);
            t = tic; gbd.sketch.geom.snapPoints(S.Model, {'endpoint', 'midpoint', 'intersection', 'centre'}); time.canvas = toc(t);
            t = tic; S.snap([400 400], {'endpoint', 'intersection', 'nearest'}, 5); time.snap = toc(t);
            t = tic; S.selectAt([400 400], 50); time.pick = toc(t);
            t = tic; S.selectBox([0 0; 400 400], true); time.box = toc(t);
            t = tic; S.apply('move', struct('ids', S.Selection, 'by', [1 1])); time.move = toc(t);
            id = [S.Model.entities.id];
            t = tic;
            for k = 1:20
                S.apply('trim', struct('id', id(k), 'at', p(k, :)));
            end
            time.trim = toc(t) / 20;
            t = tic; S.apply('offset', struct('id', id(1), 'at', [0 0], 'distance', 2)); time.offset = toc(t);
            t = tic; S.undo(); S.undo(); time.undo = toc(t);
            t = tic; s = S.toStruct(); time.save = toc(t);
            t = tic; gbd.sketch.Sketch.fromStruct(s); time.open = toc(t);
            tc.log(1, strtrim(sprintf('%s ', jsonencode(time))));
            limit = struct('add', 50, 'canvas', 30, 'snap', 5, 'pick', 10, 'box', 15, 'move', 30, 'trim', 5, ...
                'offset', 5, 'undo', 1, 'save', 30, 'open', 100);
            for f = fieldnames(limit).'
                tc.verifyLessThan(time.(f{1}), limit.(f{1}), f{1});
            end
        end

        function testTextsOfBothLanguages(tc)
            % every message of the code is in the dictionary, and every row is used
            root = fileparts(fileparts(mfilename('fullpath')));
            T = gbd.lib.readLibrary(fullfile(root, 'data', 'strings', 'drwmodel.csv'), {});
            list = dir(fullfile(root, '+gbd', '+sketch', '**', '*.m'));
            [code, asked] = deal('');
            for f = list.'
                text = fileread(fullfile(f.folder, f.name));
                code = [code, text]; %#ok<AGROW>
                if ~endsWith(f.folder, '+out') && ~strcmp(f.name, 'readDxf.m')    % their states are answers, no messages
                    asked = [asked, text]; %#ok<AGROW>
                end
            end
            used = regexp(code, '(?:refusal|no)\(''(\w+)''', 'tokens');
            states = regexp(asked, 'state = ''(\w+)''', 'tokens');
            keys = regexp(code, 'key = ''(\w+)''', 'tokens');
            used = setdiff(unique([[used{:}], [states{:}], [keys{:}]]), {'ok'});
            rows = extractAfter(cellstr(T.id), 'drwmodel_').';
            tc.verifyEmpty(setdiff(used, rows));
            tc.verifyEmpty(setdiff(rows(~startsWith(rows, 'layer_') | ismember(rows, used)), used));
            for k = 1:height(T)
                tc.verifyEmpty(notationLeaks(strrep(T.tr(k), '%s', 'x')), T.id(k));
                tc.verifyEmpty(notationLeaks(strrep(T.en(k), '%s', 'x')), T.id(k));
                tc.verifyEqual(count(T.tr(k), '%s'), count(T.en(k), '%s'), T.id(k));
            end
        end
    end
end

function [S, id] = lines(tc, L)
% A sketch with the lines [x0 y0 x1 y1], one to a row, and their ids.
S = gbd.sketch.Sketch();
id = zeros(1, size(L, 1));
for k = 1:size(L, 1)
    [id(k), msg] = S.add('line', struct('p', [L(k, 1:2); L(k, 3:4)]));
    tc.assertEmpty(msg);
end
end

function id = add(tc, S, kind, p)
[type, g, msg] = gbd.sketch.shape(kind, p);
tc.assertEmpty(msg);
id = S.add(type, g);
end

function a = arcOf(e)
% The start and the sweep of an arc [deg].
a = [mod(e.geom.a0, 360), mod(e.geom.a1 - e.geom.a0, 360)];
end

function p = ends(e)
% The ends of a line or an arc in the order of x, then y.
if strcmp(e.type, 'arc')
    a = [e.geom.a0; e.geom.a1];
    p = e.geom.p + e.geom.r * [cosd(a), sind(a)];
else
    p = e.geom.p;
end
[~, k] = sortrows(round(p, 6), [1 2]);
p = p(k, :);
end

function p = corners(e)
p = sortrows(round(e.geom.p, 6), [1 2]);
end

function verifyDistance(tc, S, id, made, d)
% Points along the entities made are at the distance d from the entity id: none nearer, and
% none further away than a corner between two straight sides reaches.
P = gbd.sketch.geom.pieces(S.get(id).type, S.get(id).geom);
turn = false;
for e = S.get(made)
    Q = gbd.sketch.geom.pieces(e.type, e.geom);
    L = gbd.sketch.geom.lengths(Q);
    for f = [0.02 0.31 0.5 0.77 0.98]
        X = gbd.sketch.geom.part(Q, f * L, L);
        for k = 1:size(X, 1)
            near = min(sampled(P, X(k, 1:2)));
            tc.verifyGreaterThan(near, d - 1e-6);
            turn = turn || near > d + 1e-6;
            if f == 0.5 && Q(k, 7) > 0
                tc.verifyLessThan(near, d + 1e-6);  % an arc lies at the distance everywhere
            end
        end
    end
end
end

function d = sampled(P, p)
% The distance of the point p from each piece, worked out here: the perpendicular or an end.
d = min(vecnorm(P(:, 1:2) - p, 2, 2), vecnorm(P(:, 3:4) - p, 2, 2));
for k = 1:size(P, 1)
    if P(k, 7) == 0
        v = P(k, 3:4) - P(k, 1:2);
        t = (p - P(k, 1:2)) * v.' / (v * v.');
        if t > 0 && t < 1
            d(k) = abs(v(1) * (p(2) - P(k, 2)) - v(2) * (p(1) - P(k, 1))) / norm(v);
        end
    else
        w = mod(atan2d(p(2) - P(k, 6), p(1) - P(k, 5)) - P(k, 8), 360);
        if (P(k, 9) > 0 && w < P(k, 9)) || (P(k, 9) < 0 && w - 360 > P(k, 9))
            d(k) = min(d(k), abs(norm(p - P(k, 5:6)) - P(k, 7)));
        end
    end
end
end

function e = item(type, layer, xy, r, a0, a1, text, h)
e = struct('type', type, 'layer', layer, 'xy', xy, 'r', r, 'a0', a0, 'a1', a1, 'text', text, 'h', h, 'b', []);
end

function S = sample()
% A drawing with every type of entity, a layer of the user, a block and numbers that have
% no short decimal form.
S = gbd.sketch.Sketch();
S.apply('layer_add', struct('name', 'Gövde dışı', 'color', 5, 'linetype', 'phantom'));
l = S.add('line', struct('p', [0 0; 100 / 3, pi]));
S.add('polyline', struct('p', [0 0; 40 0; 40 20; sqrt(2) 20], 'b', [0 1 0 0], 'closed', true));
S.add('polyline', struct('p', [0 60; 40 60; 40 70]), struct('key', 'gear/face_a', 'no', [1 2 3]), 'Gövde dışı');
c = S.add('circle', struct('p', [70 20], 'r', 1 / 7 + 10));
S.add('arc', struct('p', [70 20], 'r', 15, 'a0', 350, 'a1', 1 / 3));
S.add('point', struct('p', [5 5]));
S.add('text', struct('p', [0 30]), struct('text', 'Göbek "A" \ğ', 'anchor', 'cm'));
S.add('leader', struct('p', [40 20; 50 40; 60 40]), struct('text', 'M6'));
S.add('dim', struct('p', [0 0; 100 / 3, pi], 'at', [20 15], 'ref', [l 1; l 2]), struct('after', ' H7'));
S.add('dim', struct('p', [70 20; 80 20], 'at', [90 40], 'ref', [c 0; c 0]), struct('kind', 'diameter'));
S.add('dim', struct('p', [0 0; 10 0; 0 10], 'at', [8 8]), struct('kind', 'angle'));
S.add('gdt', struct('p', [60 60], 'leader', [40 20; 55 63; 60 63]), ...
    struct('characteristic', 'position', 'value', 0.02, 'zone', 'dia', 'modifier', 'mmc', 'datums', {{'A', 'B-C'}}));
S.add('datum', struct('p', [70 0]), struct('letter', 'A'));
S.add('surface', struct('p', [20 0]), struct('Ra', 0.8));
a = S.add('line', struct('p', [0 0; 3 0]));
S.apply('block', struct('ids', a, 'name', 'Çentik', 'base', [1 0]));
S.add('block', struct('p', [30 80], 'angle', 30, 'scale', 2, 'flip', true), struct('name', 'Çentik'));
end
