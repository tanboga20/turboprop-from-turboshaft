classdef SketchConstraintTest < matlab.unittest.TestCase
    %SKETCHCONSTRAINTTEST Constraints and driving dimensions of the drawing workspace
    %   (gbd.sketch.constrain, gbd.sketch.geom.solve, gbd.sketch.geom.settle).
    %
    %   What a constraint asks for is worked out here on the numbers of the entities, not
    %   with the equations of the solver.

    properties (Constant)
        NEAR = 1e-9
    end

    methods (Test)

        % ---- one constraint at a time
        function testStraightConstraints(tc)
            [S, id] = lines([0 0 50 10; 5 20 40 60; 70 0 80 45]);
            first = S.get(id(1)).geom.p;
            tie(tc, S, 'parallel', [id(1) 1; id(2) 1]);
            tc.verifyEqual(cross1(way(S, id(1)), way(S, id(2))), 0, 'AbsTol', 1e-7);
            tie(tc, S, 'perpendicular', [id(1) 1; id(3) 1]);
            tc.verifyEqual(way(S, id(1)) * way(S, id(3)).', 0, 'AbsTol', 1e-7);
            tie(tc, S, 'equal', [id(1) 1; id(3) 1]);
            tc.verifyEqual(norm(way(S, id(3))), hypot(50, 10), 'AbsTol', tc.NEAR);
            tc.verifyEqual(S.get(id(1)).geom.p, first);         % the first gives no way
            tie(tc, S, 'horizontal', [id(1) 1]);                % the others turn with it
            w = way(S, id(1));
            tc.verifyEqual(w(2), 0, 'AbsTol', tc.NEAR);
            w = way(S, id(2));
            tc.verifyEqual(w(2), 0, 'AbsTol', tc.NEAR);
            w = way(S, id(3));
            tc.verifyEqual(w(1), 0, 'AbsTol', tc.NEAR);
        end

        function testParallelFromPerpendicular(tc)
            % from exactly 90 degrees apart, where the sine tells no direction
            [S, id] = lines([0 0 50 0; 20 10 20 60]);
            tie(tc, S, 'parallel', [id(1) 1; id(2) 1]);
            tc.verifyEqual(cross1(way(S, id(1)), way(S, id(2))), 0, 'AbsTol', 1e-7);
            tc.verifyEqual(norm(way(S, id(2))), 50, 'AbsTol', tc.NEAR);
        end

        function testPlacesTiedTogether(tc)
            [S, id] = lines([0 0 50 10; 60 20 90 60]);
            tie(tc, S, 'coincident', [id(1) 2; id(2) 1]);
            tc.verifyEqual(S.get(id(2)).geom.p, [50 10; 90 60], 'AbsTol', tc.NEAR);
            c = S.add('circle', struct('p', [0 100], 'r', 20));
            tie(tc, S, 'on', [id(1) 1; c 1]);
            tc.verifyEqual(norm(S.get(id(1)).geom.p(1, :) - S.get(c).geom.p), 20, 'AbsTol', tc.NEAR);
            tc.verifyEqual(S.get(c).geom.r, 20);
            tie(tc, S, 'vertical', [id(2) 2; c 0]);
            tc.verifyEqual(S.get(id(2)).geom.p(2, 1), S.get(c).geom.p(1), 'AbsTol', tc.NEAR);
            verifyHolds(tc, S);
        end

        function testRoundConstraints(tc)
            [S, id] = lines([0 0 100 0]);
            c = S.add('circle', struct('p', [30 25], 'r', 10));
            a = S.add('arc', struct('p', [80 40], 'r', 15, 'a0', 200, 'a1', 300));
            tie(tc, S, 'tangent', [id 1; c 1]);
            g = S.get(c).geom;
            tc.verifyEqual([g.p(2), g.r], [10 10], 'AbsTol', tc.NEAR);         % it moves, r stays
            tie(tc, S, 'tangent', [c 1; a 1]);
            g = S.get(a).geom;
            tc.verifyEqual(norm(g.p - S.get(c).geom.p), 25, 'AbsTol', tc.NEAR);
            tc.verifyEqual(mod(g.a1 - g.a0, 360), 100, 'AbsTol', 1e-7);
            tie(tc, S, 'equal', [c 1; a 1]);
            tc.verifyEqual(S.get(a).geom.r, 10, 'AbsTol', tc.NEAR);
            tc.verifyEqual(norm(S.get(a).geom.p - S.get(c).geom.p), 20, 'AbsTol', tc.NEAR);
            d = S.add('circle', struct('p', [0 0], 'r', 3));
            tie(tc, S, 'concentric', [c 1; d 1]);
            tc.verifyEqual(S.get(d).geom.p, S.get(c).geom.p, 'AbsTol', tc.NEAR);
            tc.verifyEqual(S.get(d).geom.r, 3);
            verifyHolds(tc, S);
        end

        function testFromWhatWasClicked(tc)
            % entities and points instead of places: the nearest end, the nearest piece
            [S, id] = lines([0 0 50 10; 60 20 90 60]);
            r = S.add('polyline', struct('p', [100 0; 200 5; 200 50]));
            tc.verifyEmpty(S.apply('constrain', struct('type', 'coincident', 'ids', id, 'at', [48 9; 61 22])));
            tc.verifyEqual(S.Model.constraints(1).refs, [id(1) 2; id(2) 1]);
            tc.verifyEmpty(S.apply('constrain', struct('type', 'vertical', 'ids', r, 'at', [201 30])));
            tc.verifyEqual(S.Model.constraints(2).refs, [r 2]);
            S.apply('constrain', struct('type', 'horizontal', 'ids', id(1)));
            p = S.get(id(1)).geom.p;
            tc.verifyEqual(p(1, 2), p(2, 2), 'AbsTol', tc.NEAR);
        end

        function testConstraintsRefused(tc)
            [S, id] = lines([0 0 50 0; 0 20 50 30]);
            c = S.add('circle', struct('p', [30 25], 'r', 10));
            key = @(type, refs) S.apply('constrain', struct('type', type, 'refs', refs)).key;
            tc.verifyEqual(key('parallel', [id(1) 1; c 1]), 'constraint_lines');
            tc.verifyEqual(key('concentric', [id(1) 1; c 1]), 'constraint_rounds');
            tc.verifyEqual(key('tangent', [id(1) 1; id(2) 1]), 'constraint_kind');
            tc.verifyEqual(key('equal', [id(1) 1; c 1]), 'constraint_kind');
            tc.verifyEqual(key('coincident', [id(1) 1; c 5]), 'constraint_place');
            tc.verifyEqual(key('parallel', [id(1) 1]), 'constraint_count');
            tc.verifyEqual(key('parallel', [id(1) 1; id(1) 1]), 'constraint_count');
            tc.verifyEqual(key('parallel', [id(1) 1; 99 1]), 'gone');
            tie(tc, S, 'horizontal', [id(1) 1]);
            tc.verifyEqual(key('horizontal', [id(1) 1]), 'constraint_exists');
            before = S.Model;
            tc.verifyEqual(key('vertical', [id(1) 1]), 'constraint_conflict');  % it would have no length
            tc.verifyEqual(S.Model, before);
            tc.verifyEmpty(S.apply('unconstrain', struct('ids', S.Model.constraints.id)));
            tc.verifyEmpty(S.Model.constraints);
            tc.verifyEqual(S.apply('unconstrain', struct('ids', id(1))).key, 'constraint_none');
            tie(tc, S, 'vertical', [id(1) 1]);                  % alone it turns and keeps its length
            tc.verifyEqual(sortrows(abs(way(S, id(1)))), [0 50], 'AbsTol', tc.NEAR);
        end

        % ---- driving dimensions
        function testDrivingDimensionOfARectangle(tc)
            % four lines drawn with snapped ends: the width goes from 100 to 130, the lower
            % left corner and the height stay; then the height
            [S, id] = lines([0 0 100 0; 100 0 100 50; 100 50 0 50; 0 50 0 0]);
            tc.verifyEmpty(S.apply('constrain', struct('type', 'auto', 'ids', id)));
            types = {S.Model.constraints.type};
            tc.verifyEqual([nnz(strcmp(types, 'coincident')), nnz(strcmp(types, 'horizontal')), nnz(strcmp(types, 'vertical'))], [4 2 2]);
            w = S.add('dim', struct('p', [0 0; 100 0], 'at', [50 -10], 'ref', [id(1) 1; id(1) 2]));
            h = S.add('dim', struct('p', [0 0; 0 50], 'at', [-10 25], 'dir', 90, 'ref', [id(4) 2; id(4) 1]));
            tc.verifyEmpty(S.apply('drive', struct('id', w, 'value', 130)));
            verifyBox(tc, S, id, 130, 50);
            tc.verifyEqual(gbd.sketch.dimText(S.get(w), 'tr'), '130');
            tc.verifyEmpty(S.apply('drive', struct('id', h, 'value', 42.5)));
            verifyBox(tc, S, id, 130, 42.5);
            tc.verifyEqual(S.get(h).geom.p, [0 0; 0 42.5], 'AbsTol', tc.NEAR);
            % the value holds when a side is moved: the whole rectangle comes along
            tc.verifyEmpty(S.apply('move', struct('ids', id(2), 'by', [10 0])));
            p = S.get(id(1)).geom.p;
            tc.verifyEqual(p, [10 0; 140 0], 'AbsTol', 1e-8);
            verifyHolds(tc, S);
            S.undo();
            S.apply('drive', struct('id', w, 'value', []));     % set free, it measures again
            S.apply('move', struct('ids', id(2), 'by', [10 0]));
            tc.verifyEqual(gbd.sketch.measure(S.get(w)), 140, 'AbsTol', tc.NEAR);
        end

        function testDrivingRadiusAngleAndDistance(tc)
            [S, id] = lines([0 0 50 0; 0 0 40 20]);
            c = S.add('circle', struct('p', [10 60], 'r', 5));
            tie(tc, S, 'coincident', [id(1) 1; id(2) 1]);
            a = S.add('dim', struct('p', [0 0; 50 0; 40 20], 'at', [30 6], 'ref', [0 0; id(1) 1; id(2) 1]), struct('kind', 'angle'));
            for value = [30 75 160]
                tc.verifyEmpty(S.apply('drive', struct('id', a, 'value', value)));
                w = way(S, id(1));
                v = way(S, id(2));
                tc.verifyEqual(mod(atan2d(v(2), v(1)) - atan2d(w(2), w(1)), 360), value, 'AbsTol', 1e-8);
                tc.verifyEqual(gbd.sketch.measure(S.get(a)), value, 'AbsTol', 1e-8);
            end
            d = S.add('dim', struct('p', [10 60; 15 60], 'at', [20 60], 'ref', [c 0; c 0]), struct('kind', 'diameter'));
            S.apply('drive', struct('id', d, 'value', 25));
            tc.verifyEqual(S.get(c).geom, struct('p', [10 60], 'r', 12.5), 'AbsTol', tc.NEAR);
            e = S.add('dim', struct('p', [0 0; 10 60], 'at', [0 30], 'ref', [id(1) 1; c 0]), struct('kind', 'aligned'));
            S.apply('drive', struct('id', e, 'value', 100));
            tc.verifyEqual(norm(S.get(c).geom.p - S.get(id(1)).geom.p(1, :)), 100, 'AbsTol', tc.NEAR);
            verifyHolds(tc, S);
        end

        function testDrivingRefused(tc)
            [S, id] = lines([0 0 50 0]);
            free = S.add('dim', struct('p', [0 0; 50 0], 'at', [20 5]));
            d = S.add('dim', struct('p', [0 0; 50 0], 'at', [20 5], 'ref', [id 1; id 2]));
            two = S.add('dim', struct('p', [0 0; 50 0], 'at', [20 15], 'ref', [id 1; id 2]));
            key = @(k, v) S.apply('drive', struct('id', k, 'value', v)).key;
            tc.verifyEqual(key(free, 60), 'drive_free');
            tc.verifyEqual(key(id, 60), 'drive_dimension');
            tc.verifyEqual(key(d, 0), 'drive_value');
            tc.verifyEqual(key(d, -4), 'drive_value');
            tc.verifyEmpty(S.apply('drive', struct('id', d, 'value', 60)));
            before = S.Model;
            tc.verifyEqual(key(two, 70), 'constraint_conflict');               % 60 and 70 at once
            tc.verifyEqual(S.Model, before);
        end

        function testFilletFollowsADrivingDimension(tc)
            % the arc of a corner whose ends were tied stays tangent and keeps its radius
            [S, id] = lines([0 0 80 0; 80 0 80 60]);
            S.apply('constrain', struct('type', 'auto', 'ids', id));
            [~, arc] = S.apply('fillet', struct('ids', id, 'at', [40 0; 80 30], 'r', 8));
            types = sort({S.Model.constraints.type});
            tc.verifyEqual(types, {'coincident', 'coincident', 'horizontal', 'tangent', 'tangent', 'vertical'});
            d = S.add('dim', struct('p', [0 0; 72 0], 'at', [40 -10], 'ref', [id(1) 1; id(1) 2]));
            tc.verifyEmpty(S.apply('drive', struct('id', d, 'value', 112)));
            tc.verifyEqual(S.get(id(1)).geom.p, [0 0; 112 0], 'AbsTol', tc.NEAR);
            g = S.get(arc).geom;
            tc.verifyEqual([g.p, g.r], [112 8 8], 'AbsTol', tc.NEAR);
            tc.verifyEqual(S.get(id(2)).geom.p, [120 8; 120 60], 'AbsTol', tc.NEAR);
        end

        function testChamferFollowsAndUndoBringsBack(tc)
            [S, id] = lines([0 0 80 0; 80 0 80 60]);
            S.apply('constrain', struct('type', 'auto', 'ids', id));
            [~, edge] = S.apply('chamfer', struct('ids', id, 'at', [40 0; 80 30], 'd', 5));
            before = S.Model;
            tc.verifyEmpty(S.apply('move', struct('ids', id(2), 'by', [20 0])));
            tc.verifyEqual(S.get(id(2)).geom.p, [100 5; 100 60], 'AbsTol', tc.NEAR);
            tc.verifyEqual(S.get(edge).geom.p(2, :), [100 5], 'AbsTol', tc.NEAR);
            verifyHolds(tc, S);
            S.undo();
            tc.verifyEqual(S.Model, before);
        end

        function testPolylineWithArcsKeepsItsShape(tc)
            % a slot 60 between its centres and r = 10: longer it is a slot still
            S = gbd.sketch.Sketch();
            s = S.add('polyline', struct('p', [0 -10; 60 -10; 60 10; 0 10], 'b', [0 1 0 1], 'closed', true));
            tie(tc, S, 'horizontal', [s 1]);
            d = S.add('dim', struct('p', [0 0; 60 0], 'at', [30 -20], 'ref', [s -4; s -2]));
            tc.verifyEqual(gbd.sketch.measure(S.get(d)), 60, 'AbsTol', tc.NEAR);
            tc.verifyEmpty(S.apply('drive', struct('id', d, 'value', 85)));
            I = gbd.sketch.geom.info(S.Model, s);
            tc.verifyEqual([I.length, I.area], [170 + 20 * pi, 1700 + 100 * pi], 'AbsTol', 1e-7);
        end

        % ---- constraints and the other operations
        function testMovedEntitiesCarryTheirNeighbours(tc)
            [S, id] = lines([0 0 50 0; 50 0 90 40; 90 40 120 0]);
            S.apply('constrain', struct('type', 'auto', 'ids', id));
            tc.verifyEmpty(S.apply('move', struct('ids', id(2), 'by', [0 10])));
            tc.verifyEqual(S.get(id(2)).geom.p, [50 10; 90 50], 'AbsTol', tc.NEAR);
            tc.verifyEqual(S.get(id(1)).geom.p, [0 10; 50 10], 'AbsTol', tc.NEAR);     % still horizontal
            tc.verifyEqual(S.get(id(3)).geom.p, [90 50; 120 0], 'AbsTol', tc.NEAR);    % its far end stays
        end

        function testFixedAndLockedStay(tc)
            [S, id] = lines([0 0 50 0; 60 5 90 40]);
            tie(tc, S, 'fixed', [id(2) 0]);
            tie(tc, S, 'coincident', [id(1) 2; id(2) 1]);
            tc.verifyEqual(S.get(id(2)).geom.p, [60 5; 90 40]);
            tc.verifyEqual(S.get(id(1)).geom.p, [0 0; 60 5], 'AbsTol', tc.NEAR);
            tc.verifyEqual(S.apply('move', struct('ids', id(2), 'by', [1 0])).key, 'constraint_fixed');
            tc.verifyEmpty(S.apply('move', struct('ids', id(1), 'by', [0 8])));     % back to its tied end
            tc.verifyEqual(S.get(id(1)).geom.p(2, :), [60 5], 'AbsTol', tc.NEAR);
            [S, id] = lines([0 0 50 0]);
            two = S.add('line', struct('p', [60 5; 90 40]), [], 'YARDIMCI');
            S.apply('layer_set', struct('name', 'YARDIMCI', 'locked', true));
            tie(tc, S, 'coincident', [two 1; id 2]);
            tc.verifyEqual(S.get(two).geom.p, [60 5; 90 40]);
            tc.verifyEqual(S.get(id).geom.p(2, :), [60 5], 'AbsTol', tc.NEAR);
        end

        function testTurnsDropWhatCannotHold(tc)
            % a turned rectangle is one still, its sides no longer horizontal and vertical
            [S, id] = lines([0 0 100 0; 100 0 100 50; 100 50 0 50; 0 50 0 0]);
            S.apply('constrain', struct('type', 'auto', 'ids', id));
            tc.verifyEmpty(S.apply('rotate', struct('ids', id, 'centre', [0 0], 'angle', 30)));
            types = {S.Model.constraints.type};
            tc.verifyEqual(types, repmat({'coincident'}, 1, 4));
            tc.verifyEqual(S.get(id(1)).geom.p, [0 0; 100 * [cosd(30) sind(30)]], 'AbsTol', tc.NEAR);
            S.undo();
            [~, made] = S.apply('copy', struct('ids', id, 'by', [0 80]));      % a copy has its own
            tc.verifyNumElements(S.Model.constraints, 16);
            S.apply('move', struct('ids', made(1), 'by', [0 -5]));
            tc.verifyEqual(S.get(made(2)).geom.p, [100 75; 100 130], 'AbsTol', tc.NEAR);
            tc.verifyEqual(S.get(id(2)).geom.p, [100 0; 100 50]);
        end

        function testCutsKeepWhatStillHolds(tc)
            [S, id] = lines([0 0 100 0; 100 0 100 50; 40 -10 40 10]);
            S.apply('constrain', struct('type', 'auto', 'ids', id(1:2)));
            S.apply('trim', struct('id', id(1), 'at', [10 0]));                % the tied end goes
            tc.verifyEqual(sort({S.Model.constraints.type}), {'horizontal', 'vertical'});
            S.undo();
            S.apply('trim', struct('id', id(1), 'at', [60 0]));
            tc.verifyEqual(sort({S.Model.constraints.type}), {'coincident', 'horizontal', 'vertical'});
            S.remove(id(1));
            tc.verifyEqual({S.Model.constraints.type}, {'vertical'});
            S.undo();
            S.apply('unconstrain', struct('ids', id(1)));       % all those of the entity
            tc.verifyEqual({S.Model.constraints.type}, {'vertical'});
            S.undo();
            S.undo();
            tc.verifyNumElements(S.Model.constraints, 3);
        end

        function testNoInputThrows(tc)
            % references and values at random: a message or a drawing in which all links hold
            R = RandStream('mt19937ar', 'Seed', 4);
            types = {'coincident', 'on', 'horizontal', 'vertical', 'parallel', 'perpendicular', 'tangent', ...
                'equal', 'concentric', 'fixed', 'auto'};
            junk = {[], NaN, 'x', {1}, [1 2 3], [0 0], [999 1; 1 1], -3, 1e9, 0, 35};
            done = 0;
            for round1 = 1:12
                [S, id] = lines(100 * rand(R, 4, 4));
                id(5) = S.add('circle', struct('p', [50 50], 'r', 15));
                id(6) = S.add('arc', struct('p', [20 60], 'r', 12, 'a0', 340, 'a1', 120));
                id(7) = S.add('polyline', struct('p', [0 0; 30 0; 40 10; 40 30], 'b', [0 tand(22.5) 0 0]));
                id(8) = S.add('dim', struct('p', S.get(id(1)).geom.p, 'at', [0 0], 'ref', [id(1) 1; id(1) 2]), struct('kind', 'aligned'));
                for k = 1:25
                    a = struct('type', types{randi(R, numel(types))}, 'refs', [id(randi(R, 8, 2, 1)).', randi(R, 4, 2, 1) - 1]);
                    op = 'constrain';
                    if mod(k, 5) == 0
                        a = struct('id', id(8), 'value', 10 + 60 * rand(R));
                        op = 'drive';
                    elseif mod(k, 7) == 0
                        a.refs = junk{randi(R, numel(junk))};
                    elseif mod(k, 9) == 0
                        a = struct('ids', id(randi(R, 7)), 'by', 10 * rand(R, 1, 2));
                        op = 'move';
                    elseif mod(k, 11) == 0
                        a = struct('id', id(8), 'value', junk{randi(R, numel(junk))});
                        op = 'drive';
                    end
                    before = S.Model;
                    try
                        msg = S.apply(op, a);
                    catch err
                        tc.assertFail(sprintf('%s: %s\n%s', op, getReport(err, 'extended', 'hyperlinks', 'off'), jsonencode(a)));
                    end
                    if isempty(msg)
                        done = done + 1;
                        tc.verifyLessThan(max([0, gbd.sketch.geom.misses(S.Model)]), 1e-7, jsonencode(a));
                    else
                        tc.verifyEqual(S.Model, before);
                    end
                end
            end
            tc.log(1, sprintf('%d of 300 done', done));
            tc.verifyGreaterThan(done, 60);
        end

        function testSavedWithTheDrawing(tc)
            [S, id] = lines([0 0 100 0; 100 0 100 50]);
            S.apply('constrain', struct('type', 'auto', 'ids', id));
            tie(tc, S, 'fixed', [id(1) 0]);
            d = S.add('dim', struct('p', [100 0; 100 50], 'at', [120 0], 'dir', 90, 'ref', [id(2) 1; id(2) 2]));
            S.apply('drive', struct('id', d, 'value', 60));
            [T, msg] = gbd.sketch.Sketch.fromStruct(S.toStruct());
            tc.verifyEmpty(msg);
            tc.verifyTrue(isequaln(T.Model, S.Model));
            tc.verifyEmpty(T.apply('drive', struct('id', d, 'value', 70)));
            tc.verifyEqual(T.get(id(2)).geom.p, [100 0; 100 70], 'AbsTol', tc.NEAR);
            text = strrep(S.toStruct().drawing, '"horizontal"', '"sideways"');
            [T, msg] = gbd.sketch.Sketch.fromStruct(struct('drawing', text));
            tc.verifyEqual(msg.key, 'load_partial');
            tc.verifyNumElements(T.Model.constraints, numel(S.Model.constraints) - 1);
        end

        function testShaftOutline(tc)
            % half the outline of a stepped shaft: radii and lengths set one by one, in
            % any order, give the outline of those numbers
            x = [0 40 40 90 90 120];
            y = [15 15 22 22 12 12];
            p = [x(1) 0; x.' y.'; x(end) 0; x(1) 0];
            [S, id] = lines([p(1:end - 1, :), p(2:end, :)]);
            S.apply('constrain', struct('type', 'auto', 'ids', id));
            axis = id(end);                             % from its far end to the origin
            want = [2 17.5; 4 25; 6 10];
            for k = 1:3
                e = id(want(k, 1));
                q = S.get(e).geom.p(1, :);
                d = S.add('dim', struct('p', [0 0; q], 'at', [-20 5], 'dir', 90, 'ref', [axis 2; e 1]));
                tc.verifyEmpty(S.apply('drive', struct('id', d, 'value', want(k, 2))));
            end
            long = [2 35; 4 60; 6 28.5];
            for k = 1:3
                e = id(long(k, 1));
                q = S.get(e).geom.p;
                d = S.add('dim', struct('p', q, 'at', q(1, :) + [0 10], 'ref', [e 1; e 2]));
                tc.verifyEmpty(S.apply('drive', struct('id', d, 'value', long(k, 2))));
            end
            verifyHolds(tc, S);
            box = gbd.sketch.geom.extent(S.Model, find(ismember([S.Model.entities.id], id)));
            tc.verifyEqual(box(3) - box(1), 123.5, 'AbsTol', 1e-8);
            tc.verifyEqual(box(4) - box(2), 25, 'AbsTol', 1e-8);
            for k = 1:6
                e = S.get(id(k)).geom.p;
                tc.verifyEqual(e(2, :), S.get(id(k + 1)).geom.p(1, :), 'AbsTol', tc.NEAR);
            end
        end

        function testSpeedOfALinkedDrawing(tc)
            % 60 tied steps: a length changed in the first moves all that follow
            n = 60;
            x = repelem(10 * (0:n / 2), 2);
            y = repmat([0 5 5 0], 1, ceil(n / 4) + 1);
            p = [x(1:n + 1).', y(1:n + 1).'];
            keep = [true; vecnorm(diff(p), 2, 2) > 0];
            p = p(keep, :);
            [S, id] = lines([p(1:end - 1, :), p(2:end, :)]);
            S.apply('constrain', struct('type', 'auto', 'ids', id));
            k = find(diff(p(:, 1)) > 0, 1);
            d = S.add('dim', struct('p', p(k:k + 1, :), 'at', p(k, :) + [0 9], 'ref', [id(k) 1; id(k) 2]));
            t = tic;
            tc.verifyEmpty(S.apply('drive', struct('id', d, 'value', 17)));
            t = toc(t);
            tc.log(1, sprintf('%d lines, %d constraints: %.2f s', numel(id), numel(S.Model.constraints), t));
            tc.verifyLessThan(t, 30);              % only a runaway trips it
            verifyHolds(tc, S);
        end
    end
end

function [S, id] = lines(L)
% A sketch with the lines [x0 y0 x1 y1], one to a row, and their ids.
S = gbd.sketch.Sketch();
id = zeros(1, size(L, 1));
for k = 1:size(L, 1)
    id(k) = S.add('line', struct('p', [L(k, 1:2); L(k, 3:4)]));
end
end

function tie(tc, S, type, refs)
msg = S.apply('constrain', struct('type', type, 'refs', refs));
tc.assertEmpty(msg, type);
end

function w = way(S, id)
w = diff(S.get(id).geom.p);
end

function c = cross1(a, b)
c = a(1) * b(2) - a(2) * b(1);
end

function verifyHolds(tc, S)
tc.verifyLessThan(max(gbd.sketch.geom.misses(S.Model)), 1e-8);
end

function verifyBox(tc, S, id, w, h)
% The four lines are the rectangle w x h from the origin.
p = [0 0; w 0; w h; 0 h; 0 0];
for k = 1:4
    tc.verifyEqual(S.get(id(k)).geom.p, p(k:k + 1, :), 'AbsTol', tc.NEAR);
end
end
