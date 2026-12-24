classdef SketchPageTest < matlab.unittest.TestCase
    %SKETCHPAGETEST The drawing workspace (gbd.tools.cad.SketchPage, gbd.sketch.Desk) in a
    %   hidden window with the stand-in of the shell (StubContext).
    %
    %   Most tests use the page's own methods: tool, click, command, key, receive. A click
    %   without a type looks for snap points itself, as the canvas does. testMouseInTheView
    %   loads the view and moves a mouse in it, so the canvas, its messages and the page are
    %   tested together. The expected numbers come from the geometry itself.

    properties (Constant)
        EXACT = 1e-9
    end

    methods (Test)
        % ---- opening
        function testCatalogListsSketchTool(tc)
            T = gbd.tools.catalog();
            e = T(strcmp({T.id}, 'cad.sketch'));
            tc.assertNumElements(e, 1);
            tc.verifyEqual(e.title_tr, 'Çizim çalışma alanı');
            tc.verifyEqual(e.title_en, 'Drawing workspace');
            tc.verifyEqual(func2str(e.build), 'gbd.tools.cad.SketchPage');
        end

        function testOpensEmptyWithoutADesign(tc)
            [P, ctx] = openPage(tc);
            tc.verifyEmpty(ctx.Result);
            M = P.Desk.S.Model;
            tc.verifyEmpty(M.entities);
            tc.verifyEqual({M.layers.name}, {'KESIM', 'OLCU', 'YAZI', 'YARDIMCI'});
            tc.verifyEqual(P.State.tool, 'select');
            tc.verifyFalse(P.State.changed);
            tc.verifyEmpty(toolInputs(ctx, 'cad.sketch'), 'an empty sheet leaves nothing in the project');
            tc.verifyEmpty(ctx.Errors);
            tc.verifyTrue(isfile(P.View.HTMLSource));
        end

        function testViewIsMadeWhenThePageOpens(tc)
            % the shell builds a page in a hidden panel and shows it afterwards; the drawing
            % works before, and the view gets the whole of it
            fig = uifigure('Visible', 'off');
            tc.addTeardown(@() delete(fig));
            panel = uipanel(uigridlayout(fig, [1 1]), 'BorderType', 'none', 'Visible', 'off');
            P = gbd.tools.cad.SketchPage(panel, StubContext());
            tc.verifyEmpty(P.View);
            typed(P, {'l', '0;0', '10;0', ''});
            panel.Visible = 'on';
            shown(P, true);
            tc.verifyClass(P.View, 'matlab.ui.control.HTML');
            v = P.View;
            shown(P, false);
            shown(P, true);
            tc.verifyTrue(P.View == v, 'one view for the life of the page');
            receive(P, 'ready');
            d = P.picture().Drawing;
            tc.verifyTrue(d.whole);
            tc.verifyNumElements(d.ids, 1);
            showDrawing(P, P.Desk.S.Model, 'Flanş');
            tc.verifyEqual(P.State.file, 'Flanş');
        end

        % ---- drawing
        function testLineByCommandLine(tc)
            P = openPage(tc);
            typed(P, {'l', '0,0', '@100,0'});
            key(P, 'escape');
            e = P.Desk.S.Model.entities;
            tc.assertNumElements(e, 1);
            tc.verifyEqual(e.type, 'line');
            tc.verifyEqual(e.geom.p, [0 0; 100 0], 'AbsTol', tc.EXACT);
            tc.verifyEqual(e.layer, 'KESIM');
            tc.verifyEqual(P.State.tool, 'line', 'Esc drops the points first, the tool stays');
        end

        function testWaysToTypeAPoint(tc)
            % absolute, from the last point, by length and angle, a number towards the cursor
            P = openPage(tc);
            typed(P, {'çizgi', '12,5;30', '@10;-2,5', '@20<90'});
            command(P, '15', [22.5 47.5] + [-3 -4]);        % towards (-3, -4) / 5
            e = P.Desk.S.Model.entities;
            tc.assertNumElements(e, 3);
            tc.verifyEqual(e(1).geom.p, [12.5 30; 22.5 27.5], 'AbsTol', tc.EXACT);
            tc.verifyEqual(e(2).geom.p(2, :), [22.5 47.5], 'AbsTol', tc.EXACT);
            tc.verifyEqual(e(3).geom.p(2, :), [22.5 47.5] + 15 * [-0.6 -0.8], 'AbsTol', tc.EXACT);
        end

        function testToolbarAndCommandSameResult(tc)
            P = openPage(tc);
            tool(P, 'circle');
            click(P, [30 20], struct('type', ''));
            click(P, [30 45], struct('type', ''));
            typed(P, {'daire', '30;20', '25'});
            e = P.Desk.S.Model.entities;
            tc.assertNumElements(e, 2);
            tc.verifyEqual({e.type}, {'circle', 'circle'});
            tc.verifyEqual([e(1).geom.p, e(1).geom.r], [30 20 25], 'AbsTol', tc.EXACT);
            tc.verifyEqual(e(2).geom, e(1).geom);
        end

        function testShapes(tc)
            P = openPage(tc);
            typed(P, {'rec', '0;0', '@40;30'});
            typed(P, {'pol', '6', '100;0', '20'});
            setting(P, 'arc', 'three');
            typed(P, {'a', '0;100', '10;110', '20;100'});
            setting(P, 'arc', 'centre');
            typed(P, {'a', '50;100', '60;100', '50;200'});
            setting(P, 'circle', 'three');
            typed(P, {'c', '95;100', '100;105', '105;100'});
            typed(P, {'spl', '0;200', '20;220', '40;200', ''});
            typed(P, {'po', '7;8'});
            e = P.Desk.S.Model.entities;
            tc.assertEqual({e.type}, {'polyline', 'polyline', 'arc', 'arc', 'circle', 'polyline', 'point'});
            tc.verifyEqual(e(1).geom.p, [0 0; 40 0; 40 30; 0 30], 'AbsTol', tc.EXACT);
            tc.verifyTrue(e(1).geom.closed);
            tc.verifySize(e(2).geom.p, [6 2]);
            tc.verifyEqual(vecnorm(e(2).geom.p - [100 0], 2, 2), 20 * ones(6, 1), 'AbsTol', tc.EXACT);
            tc.verifyEqual([e(3).geom.p, e(3).geom.r, e(3).geom.a0, e(3).geom.a1], [10 100 10 0 180], 'AbsTol', tc.EXACT);
            tc.verifyEqual([e(4).geom.p, e(4).geom.r, e(4).geom.a0, e(4).geom.a1], [50 100 10 0 90], 'AbsTol', tc.EXACT);
            tc.verifyEqual([e(5).geom.p, e(5).geom.r], [100 100 5], 'AbsTol', tc.EXACT);
            tc.verifyEqual(e(6).geom.p([1 end], :), [0 200; 40 200], 'AbsTol', tc.EXACT);
        end

        function testOrthoForcesAxis(tc)
            P = openPage(tc);
            receive(P, 'switch', struct('name', 'Ortho', 'on', true));
            tool(P, 'line');
            click(P, [0 0], struct('type', ''));
            click(P, [50 7], struct('type', ''));
            tc.verifyEqual(P.Desk.S.Model.entities.geom.p, [0 0; 50 0], 'AbsTol', tc.EXACT);
            click(P, [53 40], struct('type', ''));
            tc.verifyEqual(P.Desk.S.Model.entities(2).geom.p(2, :), [50 40], 'AbsTol', tc.EXACT);
            % a snapped point and a typed one come before Ortho
            click(P, [0 0], struct('type', 'endpoint'));
            tc.verifyEqual(P.Desk.S.Model.entities(3).geom.p(2, :), [0 0], 'AbsTol', tc.EXACT);
            command(P, '@10;3');
            tc.verifyEqual(P.Desk.S.Model.entities(4).geom.p(2, :), [10 3], 'AbsTol', tc.EXACT);
        end

        function testSnapGivesTheExactPoint(tc)
            % a click near an end, a middle and a centre; with F3 off the cursor itself
            P = openPage(tc);
            typed(P, {'l', '0;0', '100;0', ''});
            typed(P, {'c', '50;60', '10'});
            tool(P, 'line');
            click(P, [99.4 0.3]);
            click(P, [50.4 59.5]);
            click(P, [50.2 0.4]);
            e = P.Desk.S.Model.entities;
            tc.verifyEqual(e(3).geom.p, [100 0; 50 60], 'AbsTol', tc.EXACT);
            tc.verifyEqual(e(4).geom.p(2, :), [50 0], 'AbsTol', tc.EXACT);
            receive(P, 'switch', struct('name', 'Snap', 'on', false));
            click(P, [0.4 0.3]);
            tc.verifyEqual(P.Desk.S.Model.entities(5).geom.p(2, :), [0.4 0.3], 'AbsTol', tc.EXACT);
        end

        function testEscapeGoesStepByStep(tc)
            P = openPage(tc);
            typed(P, {'l', '0;0', '10;0', ''});
            receive(P, 'everything');
            tool(P, 'mirror');
            click(P, [0 5], struct('type', ''));
            tc.verifySize(P.Desk.Points, [1 2]);
            key(P, 'escape');
            tc.verifyEmpty(P.Desk.Points);
            tc.verifyNumElements(P.Desk.S.Selection, 1);
            tc.verifyEqual(P.State.tool, 'mirror');
            key(P, 'escape');
            tc.verifyEmpty(P.Desk.S.Selection);
            tc.verifyEqual(P.State.tool, 'mirror');
            key(P, 'escape');
            tc.verifyEqual(P.State.tool, 'select');
            key(P, 'enter');
            tc.verifyEqual(P.State.tool, 'mirror', 'Enter takes the last tool again');
        end

        function testUndoWhileDrawing(tc)
            % a line of the chain goes with its point; the next line starts at the one before
            P = openPage(tc);
            typed(P, {'l', '0;0', '10;0', '10;10', 'u', '20;5', 'cl'});
            e = P.Desk.S.Model.entities;
            tc.assertNumElements(e, 3);
            tc.verifyEqual(e(2).geom.p, [10 0; 20 5], 'AbsTol', tc.EXACT);
            tc.verifyEqual(e(3).geom.p, [20 5; 0 0], 'AbsTol', tc.EXACT);
            for k = 1:3
                tool(P, 'undo');
            end
            tc.verifyEmpty(P.Desk.S.Model.entities, 'a line and its constraints are one step');
            tool(P, 'undo');
            tc.verifyEqual(P.State.note.tone, 'error');
            for k = 1:3
                tool(P, 'redo');
            end
            tc.verifyEqual(P.Desk.S.Model.entities, e);
        end

        function testPolylineKeepsItsPointsWhenTheToolChanges(tc)
            P = openPage(tc);
            typed(P, {'pl', '0;0', '10;0', '10;10', 'c'});
            tc.verifyEqual(P.Desk.S.Model.entities.geom.p, [0 0; 10 0; 10 10], 'AbsTol', tc.EXACT);
            typed(P, {'pl', '30;0', '40;0', '40;10', '30;0'});
            tc.verifyTrue(P.Desk.S.Model.entities(2).geom.closed, 'back on the first point closes it');
        end

        % ---- constraints and driving dimensions
        function testArcsInsideAPolyline(tc)
            % a slot: straight, tangent arc, straight, arc back to the start. One object
            P = openPage(tc);
            typed(P, {'pl', '0;0', '40;0'});
            command(P, 'yay');
            tc.verifyEqual(P.State.tool, 'polyline', 'the polyline goes on');
            tc.verifySubstring(P.State.ask, 'Yayın bittiği');
            typed(P, {'40;20', 'çizgi', '0;20', 'yay', '0;0'});
            e = P.Desk.S.Model.entities;
            tc.assertNumElements(e, 1);
            tc.verifyEqual([e.geom.p, e.geom.b], [0 0 0; 40 0 1; 40 20 0; 0 20 1], 'AbsTol', tc.EXACT);
            tc.verifyTrue(e.geom.closed);
            tc.verifyEqual(gbd.sketch.geom.info(P.Desk.S.Model, e.id).area, 800 + 100 * pi, 'RelTol', 1e-12);
            % the first piece has no direction before it: a point the arc goes through is asked for
            typed(P, {'pl', '100;0'});
            setting(P, 'piece', 'tangent');
            tc.verifySubstring(P.State.ask, 'üzerinden');
            typed(P, {'110;10', '120;0'});
            tc.verifyEqual(P.Desk.Bulges, -1, 'AbsTol', tc.EXACT);
            tc.verifyEqual(P.State.view.way, 270, 'AbsTol', 1e-6);
            command(P, '130;-10');                          % a quarter on, to the right again
            tc.verifyEqual(P.Desk.Bulges(2), tand(22.5), 'AbsTol', tc.EXACT);
            tool(P, 'undo');
            tc.verifyEqual({size(P.Desk.Points, 1), numel(P.Desk.Bulges)}, {2, 1});
            command(P, '120;30');                           % straight back
            tc.verifyEqual(P.Desk.Note.tone, 'error');
            tc.verifySize(P.Desk.Points, [2 2]);
            typed(P, {'cl'});                               % an arc and its chord
            e = P.Desk.S.Model.entities(2);
            tc.verifyEqual({e.geom.b.', e.geom.closed}, {[-1 0], true}, 'AbsTol', tc.EXACT);
            % through three points at any time, and the next polyline starts straight
            typed(P, {'pl', '0;50', '10;50'});
            setting(P, 'piece', 'three');
            typed(P, {'20;60', '10;70', ''});
            tc.verifyEqual(P.Desk.S.Model.entities(3).geom.b, [0; 1; 0], 'AbsTol', tc.EXACT);
            tool(P, 'polyline');
            tc.verifyEqual(P.Desk.Opt.piece, 'line');
        end

        function testHatchFillsAndFollows(tc)
            % lines that cross at the corners, a hole and an island; the hatch follows them
            P = openPage(tc);
            typed(P, {'l', '-5;0', '105;0', '', '100;-5', '100;65', '', '105;60', '-5;60', '', '0;65', '0;-5', ''});
            typed(P, {'c', '30;30', '10', '30;30', '4'});
            setting(P, 'height', 3.5);
            tool(P, 'hatch');
            click(P, [80 30]);
            tc.verifyEmpty(P.Desk.Note);
            M = P.Desk.S.Model;
            h = M.entities(end);
            tc.verifyEqual({h.type, h.layer, max(h.geom.loop)}, {'hatch', 'TARAMA', 2});
            area = @() gbd.sketch.geom.info(P.Desk.S.Model, h.id).area;
            tc.verifyEqual(area(), 6000 - 100 * pi, 'RelTol', 1e-9);
            % its lines: 45 degrees, 3 mm apart, together the area
            p = gbd.sketch.prims(M, h, 'tr');
            long = sum(arrayfun(@(q) norm(diff(q.p)), p));
            tc.verifyEqual(3 * long, area(), 'RelTol', 0.01);
            d = p(1).p(2, :) - p(1).p(1, :);
            tc.verifyEqual(mod(atan2d(d(2), d(1)), 180), 45, 'AbsTol', 1e-9);
            click(P, [30 30]);                              % the island
            tc.verifyEqual(gbd.sketch.geom.info(P.Desk.S.Model, P.Desk.S.Model.entities(end).id).area, 16 * pi, 'RelTol', 1e-9);
            click(P, [36 30]);                              % the ring around it
            tc.verifyEqual(gbd.sketch.geom.info(P.Desk.S.Model, P.Desk.S.Model.entities(end).id).area, 84 * pi, 'RelTol', 1e-9);
            click(P, [-3 -3]);
            tc.verifyEqual(P.Desk.Note.tone, 'error');
            tc.verifySubstring(P.Desk.Note.tr, 'kapalı bir alan');
            key(P, 'escape');
            % the hole grows, moves away and goes; the outline opens
            hole = P.Desk.S.Model.entities(strcmp({P.Desk.S.Model.entities.type}, 'circle'));
            P.Desk.S.modify(hole(1).id, struct('geom', struct('r', 20)));
            tc.verifyEqual(area(), 6000 - 400 * pi, 'RelTol', 1e-9);
            P.Desk.S.apply('move', struct('ids', hole(1).id, 'by', [40 0]));     % onto the point that was clicked
            tc.verifyEqual(area(), 6000 - 400 * pi, 'RelTol', 1e-9, 'the small circle is tied to its centre and goes along');
            P.Desk.S.remove(hole(1).id);
            tc.verifyEqual(area(), 6000 - 16 * pi, 'RelTol', 1e-9, 'the small circle is the hole now');
            before = area();
            P.Desk.S.remove(P.Desk.S.Model.entities(1).id);
            tc.verifyEqual(area(), before, 'RelTol', 1e-9, 'an open outline leaves the hatch as it was');
            % a click beside the outline takes the line, not the hatch that ends on it
            tool(P, 'undo');
            key(P, 'escape');
            id = gbd.sketch.geom.pick(P.Desk.S.Model, [50 59.9], 1);
            tc.verifyEqual(P.Desk.S.get(id).type, 'line');
            % its fields
            P.Desk.S.select(h.id);
            receive(P, 'property', struct('key', 'gap', 'value', '2'));
            receive(P, 'property', struct('key', 'pattern', 'value', 'cross'));
            receive(P, 'property', struct('key', 'slant', 'value', '30'));
            h = P.Desk.S.get(h.id);
            tc.verifyEqual({h.geom.gap, h.geom.angle, h.props.pattern}, {2, 30, 'cross'});
        end

        function testHatchAtTouchingArcs(tc)
            % areas whose corners are tangent points: between a line and two circles on it, and
            % a slot of lines and half circles
            P = openPage(tc);
            typed(P, {'l', '-50;0', '50;0', '', 'c', '-10;10', '10', '10;10', '10'});
            tool(P, 'hatch');
            click(P, [0 1]);
            e = P.Desk.S.Model.entities(end);
            tc.assertEqual(e.type, 'hatch');
            tc.verifyEqual(gbd.sketch.geom.info(P.Desk.S.Model, e.id).area, 200 - 50 * pi, 'RelTol', 1e-6);
            typed(P, {'pl', '100;0', '140;0', 'yay', '140;20', 'l', '100;20', 'yay', '100;0'});
            tool(P, 'hatch');
            click(P, [145 10]);
            e = P.Desk.S.Model.entities(end);
            tc.verifyEqual(gbd.sketch.geom.info(P.Desk.S.Model, e.id).area, 800 + 100 * pi, 'RelTol', 1e-9);
        end

        function testArrays(tc)
            % rows and columns, and around a centre; each one step of undo
            P = openPage(tc);
            typed(P, {'c', '10;5', '2', ''});
            key(P, 'escape');
            tool(P, 'everything');
            tool(P, 'array_rect');
            for s = {'columns', '3'; 'rows', '2'; 'stepx', '15'; 'stepy', '-10'}.'
                setting(P, s{:});
            end
            tc.verifyEqual(P.State.view.grid, [3 2 15 -10]);
            key(P, 'enter');
            E = P.Desk.S.Model.entities;
            tc.assertNumElements(E, 6);
            at = sortrows(cell2mat(arrayfun(@(e) e.geom.p, E, 'UniformOutput', false).'));
            tc.verifyEqual(at, sortrows([10 5; 25 5; 40 5; 10 -5; 25 -5; 40 -5]), 'AbsTol', tc.EXACT);
            tool(P, 'undo');
            tc.verifyNumElements(P.Desk.S.Model.entities, 1);
            % the step shown with the mouse
            tool(P, 'everything');
            tool(P, 'array_rect');
            typed(P, {'0;0', '20;30'});
            tc.verifyEqual(max(cell2mat(arrayfun(@(e) e.geom.p, P.Desk.S.Model.entities, 'UniformOutput', false).')), [50 35], 'AbsTol', tc.EXACT);
            tool(P, 'undo');
            % eight holes on a circle; a part of a turn has its last copy at its end
            tool(P, 'everything');
            tool(P, 'array_polar');
            setting(P, 'count', '8');
            command(P, '0;5');
            p = cell2mat(arrayfun(@(e) e.geom.p, P.Desk.S.Model.entities, 'UniformOutput', false).');
            tc.verifyEqual(vecnorm(p - [0 5], 2, 2), 10 * ones(8, 1), 'AbsTol', tc.EXACT);
            tc.verifyEqual(sort(mod(round(atan2d(p(:, 2) - 5, p(:, 1)), 6), 360)).', 0:45:315, 'AbsTol', 1e-6);
            tool(P, 'undo');
            tool(P, 'everything');
            tool(P, 'array_polar');
            setting(P, 'count', '3');
            setting(P, 'sweep', '90');
            command(P, '0;5');
            tc.verifyEqual(P.Desk.S.Model.entities(end).geom.p, [0 15], 'AbsTol', tc.EXACT);
            tool(P, 'undo');
            % copies that keep their look: a rectangle stays level
            typed(P, {'rec', '20;-2', '30;2'});
            P.Desk.S.select(P.Desk.S.Model.entities(end).id);
            tool(P, 'array_polar');
            setting(P, 'count', '4');
            setting(P, 'sweep', '360');
            setting(P, 'follow', false);
            command(P, '0;0');
            q = P.Desk.S.Model.entities(end).geom.p;
            tc.verifyEqual([max(q) - min(q), mean(q)], [10 4 0 -25], 'AbsTol', tc.EXACT);
            % too many, or none
            P.Desk.S.select(P.Desk.S.Model.entities(1).id);
            tool(P, 'array_rect');
            setting(P, 'columns', '0');
            tc.verifyEqual(P.Desk.Note.tone, 'error');
            setting(P, 'columns', '200');
            setting(P, 'rows', '200');
            key(P, 'enter');
            tc.verifySubstring(P.Desk.Note.tr, '40.000');
        end

        function testWhatIsDrawnIsTied(tc)
            % a rectangle, a dimension on its lower side, driven to another value: it stays a
            % rectangle, and the line drawn from its corner follows
            P = openPage(tc);
            typed(P, {'rec', '0;0', '@40;30'});
            tool(P, 'line');
            click(P, [39.8 29.9]);
            click(P, [80 50], struct('type', ''));
            key(P, 'escape');
            tool(P, 'dim');
            click(P, [15 0.1]);
            click(P, [20 -12]);
            d = P.Desk.S.Model.entities(end);
            tc.assertEqual(d.type, 'dim');
            tc.verifyEqual(gbd.sketch.measure(d), 40, 'AbsTol', tc.EXACT);
            receive(P, 'dimension', struct('id', d.id, 'how', 'drive', 'value', '55,5'));
            e = P.Desk.S.Model.entities;
            r = e(1).geom.p;
            tc.verifyEqual(max(r) - min(r), [55.5 30], 'AbsTol', 1e-6);
            tc.verifyEqual(sum(ismembertol(round(r(:, 1), 6), [min(r(:, 1)), max(r(:, 1))], 1e-6)), 4);
            tc.verifyEqual(min(vecnorm(r - e(2).geom.p(1, :), 2, 2)), 0, 'AbsTol', 1e-6);
            tool(P, 'undo');
            tc.verifyEqual(gbd.sketch.measure(P.Desk.S.Model.entities(end)), 40, 'AbsTol', tc.EXACT);
            % with the switch off nothing is tied
            Q = openPage(tc);
            receive(Q, 'switch', struct('name', 'Auto', 'on', false));
            typed(Q, {'rec', '0;0', '@40;30'});
            tc.verifyEmpty(Q.Desk.S.Model.constraints);
        end

        function testConstraintsByClicks(tc)
            P = openPage(tc);
            receive(P, 'switch', struct('name', 'Auto', 'on', false));
            typed(P, {'l', '0;0', '50;0', ''});
            typed(P, {'l', '0;20', '50;26', ''});
            tool(P, 'constrain_parallel');
            click(P, [20 0]);
            tc.verifyEqual(P.State.picks, {P.Desk.S.Model.entities(1).id});
            click(P, [25 23]);
            e = P.Desk.S.Model.entities;
            d = diff(e(2).geom.p);
            tc.verifyEqual(d(2), 0, 'AbsTol', 1e-7);
            click(P, [25 90]);
            tc.verifyEqual(P.State.note.tone, 'error', 'nothing under the cursor');
            key(P, 'escape');
            click(P, [20 0]);
            tc.verifyNumElements(P.State.ties, 1);
            tc.verifyEqual(P.State.ties{1}.type, 'parallel');
            receive(P, 'untie', struct('id', P.State.ties{1}.id));
            tc.verifyEmpty(P.Desk.S.Model.constraints);
        end

        % ---- editing
        function testEditToolsByClicks(tc)
            P = openPage(tc);
            receive(P, 'switch', struct('name', 'Auto', 'on', false));
            typed(P, {'l', '0;0', '100;0', ''});
            typed(P, {'l', '30;-10', '30;50', ''});
            tool(P, 'trim');
            click(P, [60 0.2]);                             % the part clicked on stays
            tc.verifyEqual(sort(P.Desk.S.Model.entities(1).geom.p(:, 1)).', [30 100], 'AbsTol', tc.EXACT);
            tool(P, 'undo');
            tool(P, 'trim');
            click(P, [60 0.2], struct('add', true));        % with Shift it goes
            tc.verifyEqual(sort(P.Desk.S.Model.entities(1).geom.p(:, 1)).', [0 30], 'AbsTol', tc.EXACT);
            tool(P, 'undo');
            typed(P, {'f', '8'});
            tc.verifyEqual(P.Desk.Opt.radius, 8);
            click(P, [60 0]);
            click(P, [30 30]);
            a = P.Desk.S.Model.entities(3);
            tc.verifyEqual(a.type, 'arc');
            tc.verifyEqual([a.geom.p, a.geom.r], [38 8 8], 'AbsTol', 1e-9);
            typed(P, {'o', '5'});
            click(P, [70 0]);
            click(P, [70 20], struct('type', ''));
            tc.verifyEqual(P.Desk.S.Model.entities(4).geom.p(:, 2), [5; 5], 'AbsTol', tc.EXACT);
            typed(P, {'l', '200;-20', '200;60', ''});
            tool(P, 'extend');
            click(P, [95 5]);
            tc.verifyEqual(max(P.Desk.S.Model.entities(4).geom.p(:, 1)), 200, 'AbsTol', tc.EXACT);
            tool(P, 'split');
            click(P, [150 5]);
            tc.verifyNumElements(P.Desk.S.Model.entities, 6);
            tc.verifyEmpty(P.State.note);
        end

        function testChamferOfARectangle(tc)
            P = openPage(tc);
            typed(P, {'rec', '0;0', '40;30'});
            typed(P, {'ch', '2'});
            setting(P, 'slope', '45');
            click(P, [20 0]);
            click(P, [40 15]);
            tc.verifySize(P.Desk.S.Model.entities.geom.p, [5 2]);
            I = gbd.sketch.geom.info(P.Desk.S.Model, P.Desk.S.Model.entities.id);
            tc.verifyEqual(I.area, 1200 - 2, 'AbsTol', 1e-9);
        end

        function testMoveCopyRotateMirrorScale(tc)
            P = openPage(tc);
            receive(P, 'switch', struct('name', 'Auto', 'on', false));
            typed(P, {'l', '0;0', '10;0', ''});
            tool(P, 'move');
            tc.verifyEqual(P.State.wants, 'select', 'nothing is selected yet');
            key(P, 'enter');
            tc.verifyEqual(P.State.note.tone, 'error');
            click(P, [5 0]);
            key(P, 'enter');
            typed(P, {'0;0', '@5;7'});
            ends = @(k) P.Desk.S.Model.entities(k).geom.p;
            tc.verifyEqual(ends(1), [5 7; 15 7], 'AbsTol', tc.EXACT);
            typed(P, {'co', '0;0', '0;10', '0;20', ''});    % the selection stays: two copies
            tc.verifyEqual(ends(2), [5 17; 15 17], 'AbsTol', tc.EXACT);
            tc.verifyEqual(ends(3), [5 27; 15 27], 'AbsTol', tc.EXACT);
            typed(P, {'ro', '5;7', '90'});
            tc.verifyEqual(ends(1), [5 7; 5 17], 'AbsTol', tc.EXACT);
            typed(P, {'mi', '0;0', '0;1'});
            tc.verifyEqual(ends(4), [-5 7; -5 17], 'AbsTol', tc.EXACT);
            typed(P, {'sc', '5;7', '0,5'});
            tc.verifyEqual(ends(1), [5 7; 5 12], 'AbsTol', tc.EXACT);
            receive(P, 'shift', struct('dx', '-5', 'dy', '1,5'));
            tc.verifyEqual(ends(1), [0 8.5; 0 13.5], 'AbsTol', tc.EXACT);
            key(P, 'delete');
            tc.verifyNumElements(P.Desk.S.Model.entities, 3);
            receive(P, 'shift', struct('dx', '1', 'dy', '1'));
            tc.verifyEqual(P.State.note.tone, 'error');
        end

        function testCopiesAroundACentre(tc)
            % the bolt circle of a flange: eight holes in one step
            P = openPage(tc);
            typed(P, {'c', '85;0', '7'});
            receive(P, 'everything');
            tool(P, 'rotate');
            setting(P, 'copies', '7');
            typed(P, {'0;0', '45'});
            e = P.Desk.S.Model.entities;
            tc.assertNumElements(e, 8);
            c = arrayfun(@(k) complex(k.geom.p(1), k.geom.p(2)), e);
            tc.verifyEqual(abs(c), 85 * ones(1, 8), 'AbsTol', tc.EXACT);
            tc.verifyEqual(sort(mod(round(angle(c) * 180 / pi, 6), 360)), 0:45:315, 'AbsTol', 1e-6);
            tool(P, 'undo');
            tc.verifyNumElements(P.Desk.S.Model.entities, 1);
        end

        function testSelectionByBoxAndClicks(tc)
            P = openPage(tc);
            typed(P, {'l', '0;0', '10;0', ''});
            typed(P, {'l', '5;5', '30;5', ''});
            key(P, 'escape');
            box = @(crossing) struct('box', [-1 20 -1 10], 'crossing', crossing, 'add', false);
            receive(P, 'box', box(false));
            tc.verifyNumElements(P.State.sel, 1, 'wholly inside');
            receive(P, 'box', box(true));
            tc.verifyNumElements(P.State.sel, 2, 'touched as well');
            click(P, [20 5]);
            tc.verifyEqual(P.State.sel, {P.Desk.S.Model.entities(2).id});
            click(P, [5 0], struct('add', true));
            tc.verifyNumElements(P.State.sel, 2);
            click(P, [200 200]);
            tc.verifyEmpty(P.State.sel);
        end

        function testPointsOfAnEntityAreDragged(tc)
            P = openPage(tc);
            receive(P, 'switch', struct('name', 'Auto', 'on', false));
            typed(P, {'l', '0;0', '10;0', ''});
            typed(P, {'c', '50;0', '10'});
            receive(P, 'everything');
            tc.verifyNumElements(P.State.grips, 2 + 5);
            id = [P.Desk.S.Model.entities.id];
            receive(P, 'drag', struct('id', id(1), 'n', 2, 'p', [20 5], 'type', ''));
            tc.verifyEqual(P.Desk.S.Model.entities(1).geom.p, [0 0; 20 5], 'AbsTol', tc.EXACT);
            receive(P, 'drag', struct('id', id(2), 'n', 3, 'p', [50 14], 'type', ''));
            tc.verifyEqual(P.Desk.S.Model.entities(2).geom.r, 14, 'AbsTol', tc.EXACT);
        end

        function testBlocks(tc)
            P = openPage(tc);
            tool(P, 'insert');
            tc.verifyEqual(P.State.note.tone, 'error', 'there is no block yet');
            typed(P, {'c', '0;0', '5'});
            receive(P, 'everything');
            tool(P, 'block');
            setting(P, 'name', 'Delik');
            command(P, '0;0');
            tc.verifyEqual(P.Desk.S.Model.blocks.name, 'Delik');
            tool(P, 'insert');
            command(P, '40;0');
            e = P.Desk.S.Model.entities;
            tc.verifyEqual({e.type}, {'block', 'block'});
            d = P.picture().Drawing;
            tc.verifyEqual(d.P(5:7), [40 0 5], 'AbsTol', tc.EXACT);
        end

        % ---- dimensions and signs
        function testDimensionShowsMeasuredValue(tc)
            for lang = {'tr', 'en'}
                P = openPage(tc, lang{1});
                typed(P, {'l', '0;0', '100;0', ''});
                typed(P, {'l', '0;50', '30;90', ''});
                tool(P, 'dim_linear');
                click(P, [50 0], struct('type', '', 'hit', P.Desk.S.Model.entities(1).id));
                click(P, [50 -15]);
                tc.verifyEqual(texts(P), {'100'});
                typed(P, {'dal', '0;50', '30;90', '0;80'});
                typed(P, {'dli', '0;0', '30;0,5', '15;20'});
                tc.verifyEqual(texts(P), {'100', '50', '30'});
                typed(P, {'dal', '0;0', '1;1', '0;5'});
                want = '1,414';
                if strcmp(lang{1}, 'en')
                    want = '1.414';
                end
                s = texts(P);
                tc.verifyEqual(s{end}, want);
                tc.verifyEqual(P.Desk.S.Model.entities(end).layer, 'OLCU');
            end
        end

        function testSmartDimension(tc)
            % one tool: a circle its diameter, an arc its radius, two lines their angle or
            % distance, two points their distance on the side where it is put
            P = openPage(tc);
            receive(P, 'switch', struct('name', 'Auto', 'on', false));
            typed(P, {'c', '0;0', '10'});
            tool(P, 'dim');
            click(P, 10 * [cosd(30) sind(30)]);
            click(P, [20 20]);
            typed(P, {'a', '50;0', '60;10', '70;0'});
            tool(P, 'dim');
            click(P, [60 0] + 10 * [cosd(60) sind(60)]);
            click(P, [75 15]);
            typed(P, {'l', '100;0', '150;0', ''});
            typed(P, {'l', '100;0', '130;30', ''});
            typed(P, {'l', '100;-20', '150;-20', ''});
            tool(P, 'dim');
            click(P, [130 0]);
            click(P, [120 20]);                             % the second line: the angle
            click(P, [125 8]);
            click(P, [130 0]);
            click(P, [130 -20]);                            % a parallel one: the distance
            tc.verifyEqual(P.State.wants, 'place');
            click(P, [160 -10]);
            tc.verifyEqual(texts(P), {'Ø20', 'R10', '45°', '20'});
            tc.verifyEqual(gbd.sketch.Desk.facing([0 0; 30 10], [15 40]), 'linear');
            [~, dir] = gbd.sketch.Desk.facing([0 0; 30 10], [50 5]);
            tc.verifyEqual(dir, 90);
            tc.verifyEqual(gbd.sketch.Desk.facing([0 0; 30 10], [15 5]), 'aligned');
        end

        function testRadiusTouchesItsArc(tc)
            % a fillet dimensioned from the side of its centre: the arrow stands on the arc,
            % also after the text was dragged
            P = openPage(tc);
            typed(P, {'pl', '0;50', '0;0', '50;0', ''});
            typed(P, {'f', '10'});
            click(P, [0 30]);
            click(P, [30 0]);
            tool(P, 'dim_radius');
            click(P, [10 10] - 10 * [cosd(45) sind(45)]);
            click(P, [30 30]);
            d = P.Desk.S.Model.entities(2);
            touch = [10 10] - 10 * [cosd(45) sind(45)];
            tc.verifyEqual(d.geom.p, [10 10; touch], 'AbsTol', 1e-9);
            q = gbd.sketch.prims(P.Desk.S.Model, d, 'tr');
            tc.verifyEqual(q(1).p(1, :), touch, 'AbsTol', 1e-9, 'the tip of the arrow');
            receive(P, 'drag', struct('id', d.id, 'n', 1, 'p', [10 40], 'type', ''));
            d = P.Desk.S.Model.entities(2);
            tc.verifyEqual(d.geom.p(2, :), [10 0], 'AbsTol', 1e-9);
            tc.verifyEqual(gbd.sketch.measure(d), 10, 'AbsTol', 1e-9);
        end

        function testDimensionFollowsAndTakesAnotherText(tc)
            P = openPage(tc);
            typed(P, {'l', '0;0', '100;0', ''});
            typed(P, {'dli'});
            click(P, [0.2 0.1]);
            click(P, [99.8 0.1]);
            click(P, [50 -15]);
            click1 = P.Desk.S.Model.entities(1).id;
            P.Desk.S.select(click1);
            receive(P, 'property', struct('key', 'length', 'value', '80'));
            tc.verifyEqual(texts(P), {'80'});
            id = P.Desk.S.Model.entities(2).id;
            receive(P, 'dimension', struct('id', id, 'how', 'text', 'value', '80 h7'));
            tc.verifyEqual(texts(P), {'80 h7'});
            receive(P, 'dimension', struct('id', id, 'how', 'text', 'value', ''));
            tc.verifyEqual(texts(P), {'80'});
            receive(P, 'dimension', struct('id', id, 'how', 'drive', 'value', 'x'));
            tc.verifyEqual(P.State.note.tone, 'error');
        end

        function testTextsAndSigns(tc)
            P = openPage(tc);
            tool(P, 'text');
            click(P, [10 10], struct('type', ''));
            tc.verifyEqual(P.State.wants, 'text');
            command(P, '');
            tc.verifyEqual(P.State.note.tone, 'error', 'an empty text');
            command(P, '8 x Ø14, l');                       % not a command
            typed(P, {'le', '0;0', '20;20', 'R8'});
            tool(P, 'gdt');
            setting(P, 'characteristic', 'circular_runout');
            setting(P, 'zone', 'width');
            setting(P, 'tolerance', '0,02');
            setting(P, 'datums', 'a, b');
            typed(P, {'50;0', '70;20'});
            typed(P, {'dat', '0;0', '0;-20'});
            tc.verifyEqual(P.Desk.Opt.letter, 'B', 'the next letter is ready');
            typed(P, {'su', '30;0'});
            e = P.Desk.S.Model.entities;
            tc.assertEqual({e.type}, {'text', 'leader', 'gdt', 'datum', 'surface'});
            tc.verifyEqual(e(1).props.text, '8 x Ø14, l');
            tc.verifyEqual(e(1).layer, 'YAZI');
            tc.verifyEqual(e(2).props.text, 'R8');
            tc.verifyEqual(e(3).props.datums, {'A', 'B'});
            tc.verifyEqual(e(3).geom.leader(1, :), [50 0], 'AbsTol', tc.EXACT);
            tc.verifyEqual(e(4).geom.dir, -90);
            % a frame against its rule: refused with the reason, the first point stays
            tool(P, 'gdt');
            setting(P, 'characteristic', 'flatness');
            typed(P, {'50;0', '70;60'});
            tc.verifyEqual(P.State.note.tone, 'error');
            tc.verifyNumElements(P.Desk.S.Model.entities, 5);
            tc.verifySize(P.Desk.Points, [1 2]);
        end

        function testMeasureAddsNothing(tc)
            P = openPage(tc);
            typed(P, {'li', '0;0', '30;40'});
            tc.verifySubstring(P.State.note.text, '50 mm');
            tc.verifyEmpty(P.Desk.S.Model.entities);
        end

        % ---- layers and properties
        function testLayerHideAndLock(tc)
            P = openPage(tc);
            typed(P, {'l', '0;0', '10;0', ''});
            set1 = @(field, v) receive(P, 'layer', struct('do', 'set', 'name', 'KESIM', 'field', field, 'value', v));
            set1('locked', true);
            click1 = @() click(P, [5 0]);
            key(P, 'escape');
            click1();
            key(P, 'delete');
            tc.verifyNumElements(P.Desk.S.Model.entities, 1);
            tc.verifySubstring(P.State.note.text, 'Kesim');
            typed(P, {'l', '0;5', '10;5', ''});
            tc.verifyNumElements(P.Desk.S.Model.entities, 1, 'nothing is drawn on a locked layer');
            set1('locked', false);
            set1('visible', false);
            key(P, 'escape');
            key(P, 'escape');
            click1();
            tc.verifyEmpty(P.State.sel, 'a hidden line is not found');
            receive(P, 'layer', struct('do', 'add', 'name', 'Göbek 1'));
            tc.verifyEqual(P.Desk.S.Model.current, 'GOBEK_1');
            y = P.State.layers{end};
            tc.verifyEqual({y.title, y.current, y.fixed}, {'Göbek 1', true, false});
            receive(P, 'layer', struct('do', 'set', 'name', 'GOBEK_1', 'field', 'color', 'value', '5'));
            tc.verifyEqual(P.Desk.S.Model.layers(end).color, 5);
            typed(P, {'l', '0;5', '10;5', ''});
            tc.verifyEqual(P.Desk.S.Model.entities(2).layer, 'GOBEK_1');
            receive(P, 'layer', struct('do', 'remove', 'name', 'GOBEK_1'));
            tc.verifyEqual(P.State.note.tone, 'error');
        end

        function testPropertiesPanelEditsEntity(tc)
            P = openPage(tc);
            typed(P, {'c', '10;20', '15'});
            key(P, 'escape');
            click(P, [25 20]);
            f = fieldOf(P, 'r');
            tc.verifyEqual({f.kind, f.value}, {'number', '15'});
            receive(P, 'property', struct('key', 'r', 'value', '12,5'));
            tc.verifyEqual(P.Desk.S.Model.entities.geom.r, 12.5);
            tc.verifyEqual(fieldOf(P, 'd').value, '25');
            tc.verifyEqual(str2double(strrep(fieldOf(P, 'area').value, ',', '.')), round(pi * 12.5 ^ 2, 3), 'AbsTol', 1e-6);
            tool(P, 'undo');
            tc.verifyEqual(P.Desk.S.Model.entities.geom.r, 15);
            receive(P, 'property', struct('key', 'r', 'value', 'geniş'));
            tc.verifyEqual(P.State.note.tone, 'error');
            tc.verifyEqual(P.Desk.S.Model.entities.geom.r, 15);
            receive(P, 'property', struct('key', 'layer', 'value', 'YARDIMCI'));
            tc.verifyEqual(P.Desk.S.Model.entities.layer, 'YARDIMCI');
        end

        function testEveryFieldOfThePropertiesWorks(tc)
            % the value a field shows, sent back, is taken for every type of entity
            P = everyType(tc);
            for id = [P.Desk.S.Model.entities.id]
                P.Desk.S.select(id);
                receive(P, 'escape');
                P.Desk.S.select(id);
                receive(P, 'modes', struct('modes', {P.Desk.Modes}));
                L = P.State.fields;
                tc.verifyGreaterThan(numel(L), 2);
                for k = 1:numel(L)
                    if any(strcmp(L{k}.kind, {'shown', 'flag'}))
                        continue
                    end
                    P.Desk.S.select(id);
                    receive(P, 'property', struct('key', L{k}.key, 'value', L{k}.value));
                    tc.verifyEmpty(P.State.note, [P.Desk.S.get(id).type ' ' L{k}.key]);
                end
            end
            tc.verifyEmpty(P.Ctx.Errors);
        end

        % ---- files and the project
        function testSaveAndOpen(tc)
            folder = tempname;
            mkdir(folder);
            tc.addTeardown(@() rmdir(folder, 's'));
            P = everyType(tc);
            ctx = P.Ctx;
            M = P.Desk.S.Model;
            saveDrawing(P);
            tc.verifyEqual(ctx.SaveAsked.ext, '.rgbsketch');
            tc.verifyTrue(P.State.changed, 'the user gave up: nothing is saved');
            ctx.SaveFile = fullfile(folder, 'flanş');       % the name is completed
            tool(P, 'save');
            file = [ctx.SaveFile '.rgbsketch'];
            tc.assertTrue(isfile(file));
            tc.verifyFalse(P.State.changed);
            tc.verifyEqual(P.State.file, 'flanş');
            tc.verifySubstring(P.State.note.text, 'flanş.rgbsketch');
            ctx.SaveAsked = [];
            typed(P, {'po', '1;1'});
            tool(P, 'save');
            tc.verifyEmpty(ctx.SaveAsked, 'the second time it knows its file');

            [Q, ctx] = openPage(tc);
            ctx.OpenFile = file;
            tool(Q, 'open');
            N = Q.Desk.S.Model;
            tc.verifyNumElements(N.entities, numel(M.entities) + 1);
            tc.verifyEqual(N.entities(1:end - 1), M.entities);
            tc.verifyEqual(N.layers, M.layers);
            tc.verifyFalse(Q.State.changed);

            % a file that is no drawing: said on the page, the drawing stays
            bad = fullfile(folder, 'boş.rgbsketch');
            gbd.io.writeAtomic(bad, 'no drawing');
            ctx.OpenFile = bad;
            tool(Q, 'open');
            tc.verifyEqual(Q.State.note.tone, 'error');
            tc.verifyEqual(Q.Desk.S.Model, N);
            % a folder that is not there
            ctx.SaveFile = fullfile(folder, 'yok', 'a.rgbsketch');
            tool(Q, 'saveas');
            tc.verifyEqual(Q.State.note.tone, 'error');
            tc.verifyEmpty(ctx.Errors);
        end

        function testNewAsksBeforeItDropsADrawing(tc)
            [P, ctx] = openPage(tc);
            typed(P, {'l', '0;0', '10;0', ''});
            ctx.Confirm = false;
            tool(P, 'new');
            tc.verifyNumElements(P.Desk.S.Model.entities, 1);
            ctx.Confirm = true;
            tool(P, 'new');
            tc.verifyEmpty(P.Desk.S.Model.entities);
            tc.verifyEmpty(toolInputs(ctx, 'cad.sketch'));
        end

        function testProjectKeepsTheDrawing(tc)
            [P, ctx] = openPage(tc);
            typed(P, {'rec', '0;0', '10;5'});
            S = toolInputs(ctx, 'cad.sketch');
            tc.verifyClass(S.drawing, 'char');
            text = gbd.project.encode(struct('tools', containers.Map({'cad.sketch'}, {struct('inputs', S)})));
            back = gbd.project.decode(text, 'tr');
            Q = openPage(tc);
            setInputs(Q, back.tools('cad.sketch').inputs);
            tc.verifyEqual(Q.Desk.S.Model, P.Desk.S.Model);
            setInputs(Q, []);
            tc.verifyEmpty(Q.Desk.S.Model.entities);
        end

        % ---- what the view gets
        function testOnlyTheChangeIsSent(tc)
            P = openPage(tc);
            typed(P, {'l', '0;0', '10;0', ''});
            typed(P, {'l', '0;5', '10;5', ''});
            d = P.picture().Drawing;
            tc.verifyFalse(d.whole);
            tc.verifyEqual(d.ids, P.Desk.S.Model.entities(2).id);
            tc.verifyEqual(d.P(1:4), [0 5 10 5], 'AbsTol', tc.EXACT);
            receive(P, 'everything');
            key(P, 'delete');
            d = P.picture().Drawing;
            tc.verifyNumElements(d.gone, 2);
            tc.verifyEmpty(d.ids);
        end

        function testThousandsOfEntitiesStayFluid(tc)
            % 3000 lines: the answer to a click and to a setting. The limit is generous, for
            % slow test machines; the times are printed.
            P = openPage(tc);
            n = 3000;
            [c, r] = ind2sub([60 50], 1:n);
            E = arrayfun(@(k) struct('type', 'line', 'geom', struct('p', [c(k) r(k); c(k) + 0.8, r(k) + 0.5] * 10), ...
                'props', struct(), 'layer', 'KESIM'), 1:n);
            M = gbd.sketch.apply(gbd.sketch.empty(), 'add', struct('entities', E));
            showDrawing(P, M, '');
            t = tic;
            typed(P, {'l', '0;0', '700;3'});
            one = toc(t) / 3;
            t = tic;
            receive(P, 'switch', struct('name', 'Ortho', 'on', true));
            two = toc(t);
            fprintf('3000 entities: a point %.0f ms, a switch %.0f ms\n', 1000 * one, 1000 * two);
            tc.verifyLessThan(one, 1.5);
            tc.verifyLessThan(two, 0.3);
        end

        function testManyHatchesMoveAtOnce(tc)
            % 200 hatched squares moved and copied: no outline is looked for again
            P = openPage(tc);
            n = 200;
            E = struct('type', {}, 'geom', {});
            for k = 1:n
                p = [20 * mod(k, 20), 20 * floor(k / 20)] + [0 0; 10 0; 10 10; 0 10];
                E(end + 1) = struct('type', 'polyline', 'geom', struct('p', p, 'closed', true)); %#ok<AGROW>
            end
            [M, ~, made] = gbd.sketch.apply(gbd.sketch.empty(), 'add', struct('entities', E));
            for k = 1:n
                E(k) = struct('type', 'hatch', 'geom', struct('p', E(k).geom.p, 'at', mean(E(k).geom.p), 'from', made(k)));
            end
            [M, msg] = gbd.sketch.apply(M, 'add', struct('entities', E));
            tc.assertEmpty(msg);
            showDrawing(P, M, '');
            tool(P, 'everything');
            t = tic;
            receive(P, 'shift', struct('dx', '5', 'dy', '0'));
            receive(P, 'shift', struct('dx', '0', 'dy', '500', 'copy', true));
            seconds = toc(t);
            fprintf('%d hatches moved and copied in %.1f s\n', n, seconds);
            tc.verifyLessThan(seconds, 15);
            N = P.Desk.S.Model;
            tc.verifyNumElements(N.entities, 4 * n);
            tc.verifyEqual(N.entities(n + 1).geom.p, M.entities(n + 1).geom.p + [5 0], 'AbsTol', tc.EXACT);
            h = N.entities(end);
            tc.verifyTrue(any([N.entities.id] == h.geom.from) && h.geom.from > max([M.entities.id]), 'a copy follows its own square');
        end

        function testMouseInTheView(tc)
            % the real view: a line drawn with the mouse, its end snapped by the canvas, a
            % line typed with the keys, the selection by a rectangle
            P = openPage(tc);
            awaitView(P, 60);
            tc.assertTrue(P.Ready, 'the view did not load');
            wait1(0.5);
            tool(P, 'line');
            wait1(0.3);
            press(P, [10 10]);
            press(P, [60.3 9.8]);                           % on the grid: exactly (60, 10)
            until(@() numel(P.Desk.S.Model.entities) == 1);
            e = P.Desk.S.Model.entities;
            tc.assertNumElements(e, 1);
            tc.verifyEqual(e.geom.p, [10 10; 60 10], 'AbsTol', 1e-6);
            send1(P, 'Key', struct('key', 'Escape'));
            until(@() isempty(P.Desk.Points));
            press(P, [60.4 10.3]);                          % near the end
            press(P, [80 60]);
            until(@() numel(P.Desk.S.Model.entities) == 2);
            tc.assertNumElements(P.Desk.S.Model.entities, 2);
            tc.verifyEqual(P.Desk.S.Model.entities(2).geom.p(1, :), [60 10], 'AbsTol', 1e-9);
            for k = 1:2
                send1(P, 'Key', struct('key', 'Escape'));
                wait1(0.3);
            end
            tc.verifyEqual(P.State.tool, 'select');
            mouse(P, 'move', [0 0]);
            mouse(P, 'down', [0 0]);
            mouse(P, 'move', [90 70]);
            mouse(P, 'up', [90 70]);
            until(@() numel(P.Desk.S.Selection) == 2);
            tc.verifyNumElements(P.Desk.S.Selection, 2);
            send1(P, 'Key', struct('key', 'Delete'));
            until(@() isempty(P.Desk.S.Model.entities));
            tc.verifyEmpty(P.Desk.S.Model.entities);
            send1(P, 'Key', struct('key', 'z', 'ctrl', true));
            until(@() numel(P.Desk.S.Model.entities) == 2);
            tc.verifyNumElements(P.Desk.S.Model.entities, 2);
            % every tool with a line to the cursor, over the drawing: no error in the view
            typed(P, {'rec', '100;0', '130;30', 'h', '110;10'});
            before = P.Desk.S.Model;
            for name = {'polyline', 'arcs', 'curve', 'rectangle', 'polygon', 'circle', 'arc', 'rotate', 'mirror', ...
                    'copy', 'array_rect', 'array_polar', 'hatch', 'dim', 'dim_angle', 'gdt', 'leader', 'text'}
                showDrawing(P, before, '');                 % an array of an array of it all would grow without end
                tool(P, 'everything');
                if strcmp(name{1}, 'arcs')
                    tool(P, 'polyline');
                    setting(P, 'piece', 'tangent');
                else
                    tool(P, name{1});
                end
                for q = [20 20; 35 10; 50 40].'
                    mouse(P, 'move', q.' + [3 3]);
                    press(P, q.');
                end
                mouse(P, 'wheel', [30 30], struct('delta', 60));
                wait1(0.1);
                key(P, 'escape');
                key(P, 'escape');
                key(P, 'escape');
            end
            wait1(0.5);
            found = cellfun(@(e) e.message, P.Ctx.Errors, 'UniformOutput', false);
            tc.verifyEmpty(found, strjoin(found, newline));
        end

        % ---- the paper and the ways out
        function testPaperPanel(tc)
            [P, ctx] = openPage(tc);
            typed(P, {'rec', '0;0', '400;200'});
            f = fields(P);
            tc.verifyEqual({f.size.value, f.scale.value, f.upright.value}, {'A4', '1', 'lying'});
            setPaper(P, 'size', 'A3');
            setPaper(P, 'fitscale', '');
            tc.verifyEqual(P.Desk.S.Model.paper.scale, 0.5);
            tc.verifySubstring(P.Desk.Note.tr, '1:2');
            tc.verifyEqual({P.State.paper.w, P.State.paper.h, P.State.paper.text}, {420, 297, '1:2'});
            tc.verifyTrue(P.picture().Drawing.whole, 'the texts are drawn anew for the scale');
            setPaper(P, 'upright', 'standing');
            tc.verifyEqual([P.State.paper.w, P.State.paper.h], [297 420]);
            setPaper(P, 'title', ' Kapak ');
            tc.verifyEqual(P.Desk.S.Model.paper.title, 'Kapak');
            setPaper(P, 'frame', false);
            tc.verifyFalse(isfield(fields(P), 'title'), 'without a title block it has no texts');
            tc.verifyEmpty(P.State.paper.block);
            tool(P, 'undo');
            tc.verifyTrue(P.Desk.S.Model.paper.frame, 'a step of undo like any other');
            % the width of a layer
            receive(P, 'layer', struct('do', 'set', 'name', 'KESIM', 'field', 'width', 'value', '0,7'));
            tc.verifyEqual(P.Desk.S.Model.layers(1).width, 0.7);
            receive(P, 'layer', struct('do', 'set', 'name', 'KESIM', 'field', 'width', 'value', '9'));
            tc.verifyEqual(P.Desk.Note.tone, 'error');
            tc.verifyEmpty(ctx.Errors);
        end

        function testOutputsOfThePage(tc)
            [P, ctx] = openPage(tc, 'tr', struct('printers', @() {'HP', 'Microsoft Print to PDF'}, 'print', @print1, 'catia', @catia));
            f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            names = P.outputs();
            for name = names(:, 1).'                        % an empty drawing
                output(P, name{1});
                if strcmp(name{1}, 'catpart')
                    continue                                % what CATIA says about it is its own
                end
                tc.verifyEqual(P.Desk.Note.tone, 'error', name{1});
                tc.verifySubstring(P.Desk.Note.tr, 'Çizim boş');
            end
            typed(P, {'rec', '0;0', '400;200'});            % too large for its paper
            for name = {'pdf', 'png', 'print', 'catdrawing'}
                ctx.SaveAsked = [];
                output(P, name{1});
                tc.verifySubstring(P.Desk.Note.tr, 'sığmıyor');
                tc.verifySubstring(P.Desk.Note.tr, 'Ölçeği 1:2 yap ya da A2 kâğıt seç.');
                tc.verifyEmpty(ctx.SaveAsked, 'no file is asked for');
            end
            setPaper(P, 'fitscale', '');
            setPaper(P, 'title', 'Kapak: ön/arka');
            for kind = {'pdf', 'png', 'dxf'}
                ctx.SaveFile = '';
                output(P, kind{1});                         % given up
                tc.verifyEqual(ctx.SaveAsked.name, ['Kapak_ ön_arka.' kind{1}]);
                file = fullfile(f.Folder, ['Çıktı.' kind{1}]);
                ctx.SaveFile = erase(file, ['.' kind{1}]);  % typed without the ending
                output(P, kind{1});
                tc.verifyTrue(isfile(file));
                tc.verifyEqual(P.Desk.Note.tone, 'info', P.Desk.Note.tr);
                tc.verifySubstring(P.Desk.Note.tr, ['Çıktı.' kind{1}]);
                tc.verifyEmpty(notationLeaks(P.Desk.Note.en));
            end
            ctx.SaveFile = fullfile(f.Folder, 'nowhere', 'a.pdf');
            output(P, 'pdf');
            tc.verifySubstring(P.Desk.Note.tr, 'yazılamadı');
            output(P, 'print');                             % the view shows the printers
            tc.verifyEqual({P.Offered.op, P.Offered.items{1}.id}, {'print', 'HP'});
            printOn(P, 'HP');
            tc.verifySubstring(P.Desk.Note.tr, '“HP” yazıcısında A4 kâğıt yok');
            ctx.SaveFile = fullfile(f.Folder, 'b.pdf');
            printOn(P, 'Microsoft Print to PDF');           % the file is asked for by the app
            tc.verifySubstring(P.Desk.Note.tr, 'gönderildi: A4 kâğıt, ölçek 1:2');
            tc.verifyTrue(isfile(ctx.SaveFile));
            said = {'done', '2 çizgi'; 'done', 'eski halini'; 'off', 'DXF kaydet'; 'nothing', 'Eskize gidecek'; 'timeout', '600 saniye'; ...
                'failed', '“Draw” adımında'; 'differs', '3 parça'};
            for k = 1:size(said, 1)
                state = said{k, 1};
                ctx.SaveFile = fullfile(f.Folder, 'a.CATPart');
                output(P, 'catpart');
                tc.verifySubstring(P.Desk.Note.tr, said{k, 2});
                ctx.SaveFile = fullfile(f.Folder, 'a.CATDrawing');
                output(P, 'catdrawing');
                tc.verifySubstring(P.Desk.Note.tr, said{k, 2});
            end
            tc.verifyEmpty(cellfun(@(e) e.message, ctx.Errors, 'UniformOutput', false));

            function [how, why] = print1(~, printer, file)
                [how, why] = deal('no_paper', '');
                if strcmp(printer, 'Microsoft Print to PDF')
                    how = 'printed';
                    fclose(fopen(file, 'w'));
                end
            end

            function r = catia(~, ~, ~, ~)
                r = struct('state', 'nothing', 'tr', 'CATIA kapalı.', 'en', 'CATIA is closed.', 'step', 'Draw', 'text', 'x', ...
                    'curves', 2, 'length', 10, 'want', [3 10], 'texts', 1, 'opened', 'old');
                if exist('state', 'var')
                    r.state = state;
                end
                if strcmp(r.state, 'timeout')
                    r.text = 600;
                end
            end
        end

        function testOpenDxf(tc)
            [P, ctx] = openPage(tc);
            ctx.OpenFile = fullfile(fileparts(mfilename('fullpath')), 'fixtures', 'sketch', 'ezdxf.dxf');
            tool(P, 'opendxf');
            tc.verifyEqual(P.Desk.Note.tone, 'info', P.Desk.Note.tr);
            for part = {'ezdxf.dxf açıldı', 'inç', '2 eğri', '3DFACE (1)'}
                tc.verifySubstring(P.Desk.Note.tr, part{1});
            end
            tc.verifyEqual(P.State.file, 'ezdxf');
            tc.verifyFalse(P.State.changed);
            n = numel(P.Desk.S.Model.entities);
            circle = P.Desk.S.Model.entities(strcmp({P.Desk.S.Model.entities.type}, 'circle'));
            P.Desk.S.select(circle(1).id);                  % and it can be edited
            receive(P, 'property', struct('key', 'r', 'value', '30'));
            tc.verifyEqual(P.Desk.S.get(circle(1).id).geom.r, 30);
            ctx.OpenFile = [mfilename('fullpath') '.m'];
            tool(P, 'opendxf');
            tc.verifyEqual(P.Desk.Note.tone, 'error');
            tc.verifyNumElements(P.Desk.S.Model.entities, n, 'the drawing stays');
            tc.verifyEmpty(ctx.Errors);
        end

        function testUnexpectedErrorGoesToTheShell(tc)
            [P, ctx] = openPage(tc);
            typed(P, {'l', '0;0', '10;0', ''});
            receive(P, 'option', struct('name', 'nothing', 'value', 1));
            tc.verifyNumElements(ctx.Errors, 1);
            tc.verifyNumElements(P.Desk.S.Model.entities, 1);
        end

        % ---- texts
        function testLanguageSwitchRelabels(tc)
            [P, ctx] = openPage(tc);
            typed(P, {'l', '0;0', '1,5;0', ''});
            typed(P, {'dal', '0;0', '1,5;0', '0;3'});
            tc.verifyEqual(texts(P), {'1,5'});
            tc.verifyEqual(P.State.title, 'Hizalı ölçü');
            ctx.Lang = 'en';
            relabel(P);
            tc.verifyEqual(texts(P), {'1.5'});
            tc.verifyEqual(P.State.title, 'Aligned dimension');
            S = P.picture().Setup;
            tc.verifyEqual(S.lang, 'en');
            tc.verifyEqual(S.ribbon{2}.title, 'Draw');
            tc.verifyTrue(P.picture().Drawing.whole);
        end

        function testEveryStageOfEveryToolHasItsSentence(tc)
            % every tool of the ribbon and of the command line, taken through its stages
            P = everyType(tc);
            R = gbd.tools.cad.SketchPage.RIBBON;
            C = gbd.sketch.commands();
            names = setdiff([R{:, 2}, R{:, 3}, C(:, 1).'], {'new', 'open', 'save', 'saveas', 'undo', 'redo'});
            before = P.Desk.S.Model;
            for lang = {'tr', 'en'}
                P.Ctx.Lang = lang{1};
                for name = names
                    for how = {'centre', 'three'}
                        setInputs(P, struct('drawing', gbd.sketch.encode(before)));
                        P.Desk.option('circle', how{1});
                        P.Desk.option('arc', how{1});
                        tool(P, name{1});
                        for p = [0 0; 31 0; 60 25; 7 90].'
                            shown1 = P.State;
                            tc.verifyNotEmpty(shown1.ask);
                            tc.verifyEmpty(notationLeaks(shown1.ask), shown1.ask);
                            click(P, p.', struct('tol', 200));
                        end
                    end
                end
            end
            tc.verifyEmpty(P.Ctx.Errors);
        end

        function testNoRawUnderscoreOnPage(tc)
            P = openPage(tc);
            for lang = {'tr', 'en'}
                P.Ctx.Lang = lang{1};
                relabel(P);
                S = P.picture().Setup;
                all1 = struct2cell(S.text);
                for g = S.ribbon
                    all1{end + 1, 1} = g{1}.title; %#ok<AGROW>
                    for t = g{1}.tools
                        all1 = [all1; {t{1}.title; t{1}.tip}]; %#ok<AGROW>
                        tc.verifyNotEqual(t{1}.title, t{1}.tip);
                    end
                end
                for s = all1.'
                    tc.verifyEmpty(notationLeaks(s{1}), s{1});
                end
            end
        end
    end
end

% ==================================================================== helpers
function [P, ctx] = openPage(tc, lang, opts)
% The page in a hidden window with a stand-in of the shell.
fig = uifigure('Visible', 'off', 'Position', [50 50 1150 700]);
tc.addTeardown(@() delete(fig));
g = uigridlayout(fig, [1 1], 'Padding', [0 0 0 0]);
panel = uipanel(g, 'BorderType', 'none');
ctx = StubContext();
if nargin > 1
    ctx.Lang = lang;
end
if nargin < 3
    opts = struct();
end
P = gbd.tools.cad.SketchPage(panel, ctx, opts);
end

function f = fields(P)
% The lines of the paper panel by their keys.
L = [P.State.paperFields{:}];
f = cell2struct(num2cell(L(:)), {L.key}, 1);
end

function typed(P, lines)
% Lines typed one after the other.
for s = lines
    command(P, s{1});
end
end

function setting(P, name, value)
receive(P, 'option', struct('name', name, 'value', value));
end

function s = texts(P)
% The texts of the dimensions as the view shows them.
E = P.Desk.S.Model.entities;
E = E(strcmp({E.type}, 'dim'));
s = arrayfun(@(e) strrep(gbd.sketch.dimText(e, P.Ctx.Lang), ' ', ''), E, 'UniformOutput', false);
s = strrep(s, '80h7', '80 h7');
end

function f = fieldOf(P, key)
L = [P.State.fields{:}];
f = L(strcmp({L.key}, key));
end

function P = everyType(tc)
% A page with an entity of every type.
P = openPage(tc);
typed(P, {'l', '0;0', '60;0', ''});
typed(P, {'rec', '0;20', '30;40'});
typed(P, {'c', '60;60', '12'});
typed(P, {'a', '100;0', '110;10', '120;0'});
typed(P, {'po', '5;50'});
typed(P, {'t', '0;80', 'Flanş'});
typed(P, {'le', '60;72', '80;90', 'R12'});
typed(P, {'dli', '0;0', '60;0', '30;-10'});
tool(P, 'gdt');
typed(P, {'30;30', '50;30'});
typed(P, {'dat', '20;0', '20;-15'});
typed(P, {'su', '40;0'});
receive(P, 'escape');
typed(P, {'h', '10;30'});
P.Desk.S.select(P.Desk.S.Model.entities(5).id);
tool(P, 'block');
command(P, '5;50');
P.Desk.S.select([]);
key(P, 'escape');
E = P.Desk.S.Model.entities;
tc.assertNumElements(unique({E.type}), 12);
end

function press(P, p)
mouse(P, 'move', p);
mouse(P, 'down', p);
mouse(P, 'up', p);
wait1(0.25);
end

function send1(P, name, data)
sendEventToHTMLSource(P.View, name, jsonencode(data));
end

function until(done)
% Waits until done() holds, 10 seconds at most.
t = tic;
while ~done() && toc(t) < 10
    pause(0.05);
end
end

function wait1(s)
pause(s);
end
