classdef ViewControlTest < matlab.unittest.TestCase
%VIEWCONTROLTEST The mouse control of the 3-D view of the app window (GearboxDesigner).
%   The handlers of the view are called with synthetic pointer positions (figure
%   pixels), wheel counts of ±1 (R2023b sends one per browser wheel event) and times
%   from a clock the tests set (ViewClockFcn). A left drag rotates by a constant angle
%   per pixel of the drag from where it started, whatever the number of motion events,
%   around the drawing's centre, even after a pan; past the elevation clamp the drag
%   goes on from the clamp, so the way back turns at once. A wheel event zooms by 1.15
%   on the view angle when it comes 100 ms or more after the last one, by a part of it
%   when sooner, toward the cursor, within the clamps. A right drag (shift + left and
%   the middle button too) pans, the drawing following the pointer, a wheel during the
%   pan included. A double-click, also one whose second press is a few pixels off, the
%   button and a new design reset the view. Rotating and panning keep the view angle
%   and the camera's distance to its target, and the lights keep their place to the
%   camera. The fitted view is the smallest sphere around everything drawn, filling
%   the smaller side of the axes: every vertex stays inside the axes at any orientation
%   (MATLAB's own projection) and the drawing fills it nearly at the orientation where
%   it is widest; the camera does not depend on the tool open, the window's size or its
%   aspect. Nothing happens outside the axes (the hint and the button just above it
%   included), on another tool, without a drawing or after a failed run; a new design
%   or a failed run ends a drag; the message of the empty view stays centred after a
%   moved camera. A motion event that arrives while a frame is drawn is dropped and the
%   release draws the last position, while no wheel event is lost; closing the window
%   during a frame raises nothing. The figure's own callbacks drive the same handlers
%   with its CurrentPoint and SelectionType. The default interactions of both axes are
%   off and the legend takes no mouse; it lives in the overlay axes with the look of
%   the parts. The layout keeps the header out of the grid of the axes, which sits in a
%   borderless panel. The hint shows only with a drawing and follows the language. The
%   play button and the speed list stand beside the hint, the note under them; the motion
%   is tested by its angles (advance, no timer: the window is hidden), not by its frame
%   rate.
%   One hidden window, shared by the tests, shows the M4 case
%   (archCase('M4', 9000, 1500)) at the start of each test; the study, an M2 design (its
%   two planetary stages, the lower-speed case of M2Test) and a failed M4 run (no tooth
%   set with five planets) are drawn where a test says so. The four cases are run once
%   for the class.
%   The projection checks use R2023b internals: InteractionContainer.Enabled,
%   matlab.graphics.chart.internal.convertDataSpaceCoordsToViewerCoords and
%   matlab.graphics.internal.getSpatialTransforms.

    properties
        App         % the hidden window, shared by the tests
        M4          % designCase('M4')
        Study       % designCase('M1')
        M2          % the lower-speed case of M2 (M2Test): two planetary stages on the axis
        Failed      % gbd.run(archCase('M4', 14250, 1500, 'planet_counts', 5)): no design
        Frame       % the window's own ViewFrameFcn
        Clock       % the window's own ViewClockFcn
    end

    properties (TestParameter)
        design = {'M4', 'study', 'M2'}
    end

    methods (TestClassSetup)
        function openWindow(tc)
            tc.M4 = designCase('M4');
            tc.Study = designCase('M1');
            tc.M2 = gbd.run(archCase('M2', 15000, 1000, 'P_TO_kW', 559.3, 'P_MC_kW', 559.3, 'D_prop_m', 2.362, ...
                'n_cruise_pct', 85));
            tc.Failed = gbd.run(archCase('M4', 14250, 1500, 'planet_counts', 5));
            tc.assertTrue(tc.M4.ok && tc.Study.ok && tc.M2.ok && ~tc.Failed.ok);
            tc.App = GearboxDesigner('Visible', 'off');
            tc.addTeardown(@delete, tc.App);
            tc.Frame = tc.App.ViewFrameFcn;
            tc.Clock = tc.App.ViewClockFcn;
            enterStudy(tc.App);
        end
    end

    methods (TestMethodSetup)
        function showTheM4Case(tc)
            % a clock that moves on a second at every reading: every wheel event is a
            % whole step and no two presses make a double-click, unless a test sets
            % its own clock
            app = tc.App;
            app.ViewFrameFcn = tc.Frame;
            app.ViewClockFcn = ticking();
            if ~isComputeEnabled(app)                       % after clearAll
                enterStudy(app);
            end
            show(app, tc.M4);
        end
    end

    methods (Test)
        function testDefaultInteractivityOff(tc)
            % the app's own handlers replace the default interactions of both axes; the
            % legend takes no mouse (no menu, no item clicks), lives in the overlay, not
            % in the axes of the drawing, and shows each part with its colour and
            % transparency; the figure calls the handlers on a press, a release and the
            % wheel, and on a motion only during a drag; frames are drawn with drawnow
            % limitrate; the clock gives seconds
            app = tc.App;
            tc.verifyEqual(char(app.ViewAxes.InteractionContainer.Enabled), 'off');
            tc.verifyEqual(char(app.ViewAxes.Toolbar.Visible), 'off');
            lg = findall(app.UIFigure, 'Type', 'legend');
            tc.assertNumElements(lg, 1);
            tc.verifyEqual(char(lg.Axes.InteractionContainer.Enabled), 'off');
            tc.verifyNotEqual(lg.Axes, app.ViewAxes);
            tc.verifyEqual(char(lg.PickableParts), 'none');
            tc.verifyEqual(char(lg.HitTest), 'off');
            tc.verifyEmpty(lg.ContextMenu);
            tc.verifyEmpty(lg.ItemHitFcn);
            fig = figure('Visible', 'off');
            tc.addTeardown(@close, fig);
            p = gbd.viz.drawM4(axes(fig), tc.M4.R.best);
            proxies = lg.PlotChildren;
            tc.assertNumElements(proxies, numel(p.h));
            for k = 1:numel(p.h)
                tc.verifyEqual(proxies(k).FaceColor, p.h(k).FaceColor, p.parts{k});
                tc.verifyEqual(proxies(k).FaceAlpha, p.h(k).FaceAlpha, p.parts{k});
                tc.verifyEqual(proxies(k).Parent, lg.Axes, p.parts{k});
            end
            tc.verifyTrue(all(arrayfun(@(h) all(isnan(h.XData(:))), findobj(lg.Axes, 'Type', 'surface'))));
            fig = app.UIFigure;
            tc.verifyNotEmpty(fig.WindowButtonDownFcn);
            tc.verifyNotEmpty(fig.WindowButtonUpFcn);
            tc.verifyNotEmpty(fig.WindowScrollWheelFcn);
            tc.verifyEmpty(fig.WindowButtonMotionFcn);
            c = centreOf(app.ViewAxes);
            viewPress(app, c, 'normal');
            tc.verifyNotEmpty(fig.WindowButtonMotionFcn);
            viewRelease(app, c);
            tc.verifyEmpty(fig.WindowButtonMotionFcn);
            tc.verifySubstring(func2str(tc.Frame), 'limitrate');
            t0 = tc.Clock();
            pause(0.2);
            tc.verifyEqual(tc.Clock() - t0, 0.2, 'AbsTol', 0.15);
        end

        function testLayoutKeepsTheHeaderOutOfTheGridOfTheAxes(tc)
            % the page's grid has two rows, 'fit' and '1x': the header grid (caption,
            % hint and button) alone in the first, a borderless panel alone in the
            % second; the axes and the overlay of its legend share one cell of the
            % panel's grid. (In R2023b a second 'fit' row above a uiaxes in one grid is
            % drawn in the middle of the axes, and the drawing paints over the whole
            % grid of its axes when zoomed: the panel keeps it in its cell.)
            app = tc.App;
            g = pageRoot(app, 'design.view').Children;
            tc.assertNumElements(g, 1);
            tc.verifyEqual(g.RowHeight, {'fit', '1x'});
            head = app.ViewHint.Parent;
            tc.verifyEqual(head.Parent, g);
            tc.verifyEqual(app.ViewCaption.Parent, head);
            tc.verifyEqual(app.ViewResetButton.Parent, head);
            tc.verifyNotEqual(head, app.ViewAxes.Parent);
            rows = arrayfun(@(h) h.Layout.Row, g.Children);
            tc.verifyEqual(sort(rows(:)).', [1 2]);
            tc.verifyEqual(head.Layout.Row, 1);
            panel = g.Children(rows == 2);
            tc.verifyClass(panel, 'matlab.ui.container.Panel');
            tc.verifyEqual(char(panel.BorderType), 'none');
            tc.verifyEmpty(findobj(g.Children, 'flat', 'Type', 'axes'));
            tc.verifyEqual(app.ViewAxes.Parent.Parent, panel);
            lg = findall(app.UIFigure, 'Type', 'legend');
            tc.assertNumElements(lg, 1);
            tc.verifyEqual(lg.Axes.Parent, app.ViewAxes.Parent);
            tc.verifyEqual([lg.Axes.Layout.Row, lg.Axes.Layout.Column], ...
                [app.ViewAxes.Layout.Row, app.ViewAxes.Layout.Column]);
            % the hint wraps in a narrow window and shows only with a drawing
            tc.verifyEqual(char(app.ViewHint.WordWrap), 'on');
            tc.verifyEqual(char(app.ViewHint.Visible), 'on');
        end

        function testRotationFollowsTheDragFromItsStart(tc)
            % a constant angle per pixel from the start of the drag: right turns the
            % azimuth back and down raises the elevation (the near side follows the
            % pointer); one big motion event or many small ones give the same camera
            % while the elevation stays within its clamp (past it the drag goes on from
            % the clamp: testElevationClamped)
            app = tc.App;
            ax = app.ViewAxes;
            g = app.VIEW_GAIN;
            tc.verifyEqual(g, 0.4);
            v0 = viewOf(ax);
            tc.verifyEqual(v0, [35 18], 'AbsTol', 1e-9);
            c = centreOf(ax);
            viewPress(app, c, 'normal');
            viewMove(app, c + [50 -20]);
            verifyView(tc, ax, v0 + [-50 20] * g);
            viewMove(app, c + [-30 10]);                    % back across the start
            verifyView(tc, ax, v0 + [30 -10] * g);
            viewMove(app, c + [-500 10]);                   % beyond the axes: still the drag
            verifyView(tc, ax, v0 + [500 -10] * g);
            viewRelease(app, c + [-30 10]);
            verifyView(tc, ax, v0 + [30 -10] * g);
            viewMove(app, c + [100 0]);                     % no drag after the release
            verifyView(tc, ax, v0 + [30 -10] * g);
            resetView(app);
            one = dragCamera(app, c, c + [120 45], 1);
            resetView(app);
            many = dragCamera(app, c, c + [120 45], 60);
            tc.verifyEqual(many, one, 'AbsTol', 1e-9);
            verifyView(tc, ax, v0 + [-120 -45] * g);
        end

        function testElevationClamped(tc)
            % the elevation stops at ±89°; the drag goes on from there, so the way back
            % turns the view at once, without dead travel
            app = tc.App;
            ax = app.ViewAxes;
            g = app.VIEW_GAIN;
            tc.verifyEqual(app.VIEW_ELEVATION, 89);
            v0 = viewOf(ax);
            c = centreOf(ax);
            viewPress(app, c, 'normal');
            viewMove(app, c + [0 -1000]);
            verifyView(tc, ax, [v0(1) 89]);
            viewMove(app, c + [0 -990]);                    % 10 px back up
            verifyView(tc, ax, [v0(1) 89 - 10 * g]);
            viewMove(app, c + [0 1000]);
            verifyView(tc, ax, [v0(1) -89]);
            viewMove(app, c + [20 990]);                    % 10 px back down
            verifyView(tc, ax, [v0(1) - 20 * g, -89 + 10 * g]);
            viewRelease(app, c + [20 990]);
            verifyView(tc, ax, [v0(1) - 20 * g, -89 + 10 * g]);
        end

        function testRotationAfterAPanKeepsTheCentre(tc)
            % at rest the camera looks at the centre of the smallest sphere around every
            % point drawn (the labels' anchors too), VIEW_DISTANCE radii away, with the
            % angle at which the sphere with VIEW_MARGIN room fills the axes; a drag
            % after a pan turns the drawing around that centre, which keeps its panned
            % place on the screen, its view angle and distance unchanged
            app = tc.App;
            ax = app.ViewAxes;
            fitted = cameraOf(ax);
            P = allDrawnPoints(ax);
            t0 = fitted.CameraTarget;
            r = max(vecnorm(P - t0.', 2, 1));
            for e = reshape(dirs26(), 3, [])                % no nearby centre is closer
                tc.verifyGreaterThan(max(vecnorm(P - t0.' - 1e-3 * r * e, 2, 1)), r * (1 - 1e-5), mat2str(e.'));
            end
            d0 = norm(fitted.CameraPosition - t0);
            tc.verifyEqual(d0, 20 * r, 'RelTol', 1e-9);
            tc.verifyEqual(fitted.CameraViewAngle, 2 * atand(1.04 / 20), 'RelTol', 1e-12);
            c = centreOf(ax);
            viewPress(app, c, 'alt');
            viewMove(app, c + [80 -40]);
            viewRelease(app, c + [80 -40]);
            drawnow;
            u0 = project(ax, t0.');
            tc.verifyEqual(u0, viewportCentre(ax) + [80; -40], 'AbsTol', 0.5);
            viewPress(app, c, 'normal');
            for k = 1:4
                viewMove(app, c + k * [15 6]);
            end
            viewRelease(app, c + [60 24]);
            drawnow;
            verifyView(tc, ax, [35 18] + [-60 -24] * app.VIEW_GAIN);
            tc.verifyEqual(project(ax, t0.'), u0, 'AbsTol', 0.5);
            tc.verifyEqual(ax.CameraViewAngle, fitted.CameraViewAngle, 'RelTol', 1e-12);
            tc.verifyEqual(norm(ax.CameraPosition - ax.CameraTarget), d0, 'RelTol', 1e-12);
        end

        function testRotatingAndPanningKeepTheSize(tc)
            % many drag steps change neither the view angle nor the distance from the
            % camera to its target: the drawing keeps its size
            app = tc.App;
            ax = app.ViewAxes;
            a0 = ax.CameraViewAngle;
            d0 = norm(ax.CameraPosition - ax.CameraTarget);
            c = centreOf(ax);
            for kind = {'normal', 'alt'}
                viewPress(app, c, kind{1});
                for k = 1:150
                    viewMove(app, c + 3 * k * [cos(k / 9), sin(k / 7)]);
                    tc.assertEqual(ax.CameraViewAngle, a0, 'RelTol', 1e-12, kind{1});
                    tc.assertEqual(norm(ax.CameraPosition - ax.CameraTarget), d0, 'RelTol', 1e-12, kind{1});
                end
                viewRelease(app, c + [17 -9]);
                tc.verifyEqual(ax.CameraViewAngle, a0, 'RelTol', 1e-12, kind{1});
                tc.verifyEqual(norm(ax.CameraPosition - ax.CameraTarget), d0, 'RelTol', 1e-12, kind{1});
            end
        end

        function testLightsMoveWithTheCamera(tc)
            % the lights keep their place to the camera (the headlight at the camera)
            % while it turns, zooms and pans, so a turned drawing is lit as at rest
            app = tc.App;
            ax = app.ViewAxes;
            q0 = lightsSeenByTheCamera(ax);
            tc.assertNumElements(q0, 6);                    % two lights
            tc.verifyTrue(any(vecnorm(q0 - [0; 0; 1], 2, 1) < 1e-9), 'a headlight');
            c = centreOf(ax);
            turnZoomAndPan(app, c);
            viewPress(app, c, 'normal');
            viewMove(app, c + [400 -60]);                   % a half turn and more
            tc.verifyEqual(lightsSeenByTheCamera(ax), q0, 'AbsTol', 1e-9);
            viewRelease(app, c + [400 -60]);
            tc.verifyEqual(lightsSeenByTheCamera(ax), q0, 'AbsTol', 1e-9);
        end

        function testDrawingStaysInsideTheView(tc, design)
            % at the default view and turned to other orientations, every vertex of the
            % surfaces and patches drawn projects inside the axes (MATLAB's projection);
            % at the orientation where the study is widest it fills nearly the smaller
            % side of the axes, so the fit is not looser than the sphere needs
            app = tc.App;
            if strcmp(design, 'study')
                show(app, tc.Study);
            elseif strcmp(design, 'M2')
                show(app, tc.M2);
            end
            ax = app.ViewAxes;
            g = app.VIEW_GAIN;
            c = centreOf(ax);
            v0 = viewOf(ax);
            verifyInside(tc, ax, [design ', default view']);
            for az = [0 90 180]
                for el = [0 60]
                    resetView(app);
                    to = c + [v0(1) - az, v0(2) - el] / g;
                    viewPress(app, c, 'normal');
                    viewMove(app, to);
                    viewRelease(app, to);
                    verifyView(tc, ax, [az el]);
                    span = verifyInside(tc, ax, sprintf('%s, view(%g, %g)', design, az, el));
                    if strcmp(design, 'study') && az == 90 && el == 60
                        tc.verifyGreaterThan(span, 0.9, 'the study at view(90, 60)');
                    end
                end
            end
        end

        function testNothingHappensOutsideTheAxesOrWithoutADrawing(tc)
            app = tc.App;
            ax = app.ViewAxes;
            c = centreOf(ax);
            p = getpixelposition(ax, true);
            before = cameraOf(ax);
            % beside the axes (the inputs), on the hint and the button just above it,
            % below it: no press, drag, wheel or double-click acts
            b = getpixelposition(app.ViewResetButton, true);
            h = getpixelposition(app.ViewHint, true);
            places = [p(1) - 40, c(2); b(1:2) + b(3:4) / 2; h(1:2) + [20, h(4) / 2]; ...
                c(1), p(2) + p(4) + 10; c(1), p(2) - 4];
            for k = 1:size(places, 1)
                at = places(k, :);
                for kind = {'normal', 'alt', 'extend', 'open'}
                    viewPress(app, at, kind{1});
                    viewMove(app, at + [100 50]);
                    viewRelease(app, at + [100 50]);
                end
                viewScroll(app, at, -1);
                tc.verifyEqual(cameraOf(ax), before, mat2str(at));
                tc.verifyEmpty(app.UIFigure.WindowButtonMotionFcn, mat2str(at));
            end
            % a press whose release never came ends at the next press, even outside
            viewPress(app, c, 'normal');
            viewPress(app, places(1, :), 'normal');
            tc.verifyEmpty(app.UIFigure.WindowButtonMotionFcn);
            viewMove(app, c + [60 0]);
            viewRelease(app, c + [60 0]);
            tc.verifyEqual(cameraOf(ax), before);
            % a double-click outside the axes resets nothing
            viewPress(app, c, 'normal');
            viewMove(app, c + [40 0]);
            viewRelease(app, c + [40 0]);
            turned = cameraOf(ax);
            tc.assertNotEqual(turned.View, before.View);
            viewPress(app, places(1, :), 'open');
            tc.verifyEqual(cameraOf(ax), turned);
            % another tool, over the place of the axes
            openTool(app, 'design.result');
            viewPress(app, c, 'normal');
            viewMove(app, c + [60 0]);
            viewRelease(app, c + [60 0]);
            viewScroll(app, c, -1);
            viewPress(app, c, 'open');
            tc.verifyEqual(cameraOf(ax), turned);
            tc.verifyEmpty(app.UIFigure.WindowButtonMotionFcn);
            % after a failed run: no drag, the button off, the hint hidden
            show(app, tc.Failed);
            failed = cameraOf(ax);
            viewPress(app, c, 'normal');
            viewMove(app, c + [80 30]);
            viewRelease(app, c + [80 30]);
            viewScroll(app, c, -1);
            viewPress(app, c, 'open');
            tc.verifyEqual(cameraOf(ax), failed);
            tc.verifyEmpty(app.UIFigure.WindowButtonMotionFcn);
            tc.verifyEqual(char(app.ViewResetButton.Enable), 'off');
            tc.verifyEqual(char(app.ViewHint.Visible), 'off');
            % a window without a drawing
            fresh = GearboxDesigner('Visible', 'off');
            tc.addTeardown(@delete, fresh);
            openTool(fresh, 'design.view');
            drawnow;
            fx = fresh.ViewAxes;
            fc = centreOf(fx);
            empty = cameraOf(fx);
            for kind = {'normal', 'alt', 'open'}
                viewPress(fresh, fc, kind{1});
                viewMove(fresh, fc + [80 30]);
                viewRelease(fresh, fc + [80 30]);
            end
            viewScroll(fresh, fc, -1);
            resetView(fresh);
            tc.verifyEqual(cameraOf(fx), empty);
            tc.verifyEmpty(fresh.UIFigure.WindowButtonMotionFcn);
            tc.verifyEqual(char(fresh.ViewResetButton.Enable), 'off');
            tc.verifyEqual(char(fresh.ViewHint.Visible), 'off');
        end

        function testMessageOfTheEmptyViewStaysCentred(tc)
            % after a drawing turned, zoomed and panned, the message of a failed run,
            % then the one of a cleared window, stands in the middle of the axes, as in
            % a fresh window
            app = tc.App;
            ax = app.ViewAxes;
            c = centreOf(ax);
            turnZoomAndPan(app, c);
            for k = 1:6
                viewScroll(app, c, -1);
            end
            show(app, tc.Failed);
            verifyCentred(tc, ax, gbd.ui.str('ui_view_failed', 'tr'));
            confirm = app.ConfirmFcn;
            tc.addTeardown(@setConfirm, app, confirm);
            app.ConfirmFcn = @(varargin) varargin{5}{1};
            clearAll(app);
            drawnow;
            verifyCentred(tc, ax, gbd.ui.str('ui_view_none', 'tr'));
        end

        function testWheelStepsByTime(tc)
            % R2023b sends ±1 for every browser wheel event and merges pending ones: an
            % event 100 ms or more after the last one zooms by 1.15 on the view angle
            % (a notch of a wheel turned notch by notch), a sooner one by 1.15^(dt/0.1),
            % so a fast spin or a touchpad zooms at most about 1.15^10 a second; away
            % from the user (-1) in. Between a tenth and three times the fitted angle.
            % With the cursor at the view's centre, the target stays.
            app = tc.App;
            ax = app.ViewAxes;
            z = app.VIEW_ZOOM;
            tc.verifyEqual(z, 1.15);
            tc.verifyEqual(app.VIEW_ZOOM_TIME, 0.1);
            tc.verifyEqual(app.VIEW_ZOOM_RANGE, [0.1 3]);
            clock = containers.Map({'t'}, {100});
            app.ViewClockFcn = @() clock('t');
            m = viewportCentreInFigure(ax);
            a0 = ax.CameraViewAngle;                        % the fitted angle
            t0 = ax.CameraTarget;
            d0 = norm(ax.CameraPosition - t0);
            for k = 1:3                                     % 200 ms apart: whole steps
                clock('t') = 100 + 0.2 * k;
                viewScroll(app, m, -1);
                tc.verifyEqual(ax.CameraViewAngle, a0 / z ^ k, 'RelTol', 1e-12, sprintf('step %d', k));
            end
            clock('t') = clock('t') + 0.2;
            viewScroll(app, m, 1);
            tc.verifyEqual(ax.CameraViewAngle, a0 / z ^ 2, 'RelTol', 1e-12);
            % a burst 10 ms apart after a pause: a whole step, then a tenth of one each
            a1 = ax.CameraViewAngle;
            clock('t') = clock('t') + 0.5;
            for k = 0:9
                viewScroll(app, m, 1);
                clock('t') = clock('t') + 0.01;
            end
            tc.verifyEqual(ax.CameraViewAngle, a1 * z ^ 1.9, 'RelTol', 1e-9);
            % a second of events 10 ms apart: at most 1.15^(1 + 99/10)
            resetView(app);
            clock('t') = clock('t') + 1;
            for k = 1:100
                viewScroll(app, m, -1);
                clock('t') = clock('t') + 0.01;
            end
            tc.verifyEqual(ax.CameraViewAngle, a0 / z ^ 10.9, 'RelTol', 1e-9);
            tc.verifyEqual(ax.CameraTarget, t0, 'AbsTol', 1e-6 * d0);
            tc.verifyEqual(norm(ax.CameraPosition - ax.CameraTarget), d0, 'RelTol', 1e-12);
            % the clamps
            for k = 1:100
                clock('t') = clock('t') + 0.2;
                viewScroll(app, m, -1);
            end
            tc.verifyEqual(ax.CameraViewAngle, a0 / 10, 'RelTol', 1e-12);
            for k = 1:100
                clock('t') = clock('t') + 0.2;
                viewScroll(app, m, 1);
            end
            tc.verifyEqual(ax.CameraViewAngle, 3 * a0, 'RelTol', 1e-12);
        end

        function testWheelZoomsTowardTheCursor(tc)
            % after a pan, the point under the cursor keeps its pixel while the wheel
            % zooms in and out (the convention of CAD viewers)
            app = tc.App;
            ax = app.ViewAxes;
            z = app.VIEW_ZOOM;
            c = centreOf(ax);
            viewPress(app, c, 'alt');
            viewMove(app, c + [60 -35]);
            viewRelease(app, c + [60 -35]);
            drawnow;
            V = drawnVertices(ax);
            px = project(ax, V);
            want = viewportCentre(ax) + [150; -90];
            [~, k] = min(vecnorm(px - want, 2, 1));        % the vertex drawn nearest to it
            u = px(:, k);
            m = u.' + viewerToFigure(ax);
            a0 = ax.CameraViewAngle;
            for n = [-1 -1 -1 1]
                viewScroll(app, m, n);
                drawnow;
                tc.verifyEqual(project(ax, V(:, k)), u, 'AbsTol', 0.5, sprintf('%d', n));
            end
            tc.verifyEqual(ax.CameraViewAngle, a0 / z ^ 2, 'RelTol', 1e-12);
        end

        function testRightDragPans(tc)
            % the drawing follows the pointer: every point moves on the screen by the
            % drag, a wheel event during the pan included; the camera target moves, the
            % view, its angle and the distance stay
            app = tc.App;
            ax = app.ViewAxes;
            c = centreOf(ax);
            before = cameraOf(ax);
            d0 = norm(before.CameraPosition - before.CameraTarget);
            V = drawnVertices(ax);
            P = [before.CameraTarget.', V(:, [1 end])];
            drawnow;
            p0 = project(ax, P);
            viewPress(app, c, 'alt');
            for to = [40 25; -10 5; 120 -70].'
                viewMove(app, c + to.');
                drawnow;
                tc.verifyEqual(project(ax, P), p0 + to, 'AbsTol', 0.5, mat2str(to.'));
            end
            viewRelease(app, c + [120 -70]);
            tc.verifyGreaterThan(norm(ax.CameraTarget - before.CameraTarget), 0);
            tc.verifyEqual(viewOf(ax), before.View, 'AbsTol', 1e-9);
            tc.verifyEqual(ax.CameraViewAngle, before.CameraViewAngle, 'RelTol', 1e-12);
            tc.verifyEqual(norm(ax.CameraPosition - ax.CameraTarget), d0, 'RelTol', 1e-12);
            % shift + left (or the middle button) pans as well
            resetView(app);
            viewPress(app, c, 'extend');
            viewMove(app, c + [-25 15]);
            viewRelease(app, c + [-25 15]);
            drawnow;
            tc.verifyEqual(project(ax, P), p0 + [-25; 15], 'AbsTol', 0.5);
            % a wheel event during a pan begun off the drawing's centre: the zoom keeps
            % the point under the cursor, then the drawing follows the pointer again
            resetView(app);
            drawnow;
            s = c + [150 -80];
            viewPress(app, s, 'alt');
            viewMove(app, s + [30 20]);
            a0 = ax.CameraViewAngle;
            viewScroll(app, s + [30 20], -1);
            a1 = ax.CameraViewAngle;
            viewMove(app, s + [60 50]);
            viewRelease(app, s + [60 50]);
            drawnow;
            cursor = (s + [30 20] - viewerToFigure(ax)).';
            k = tand(a0 / 2) / tand(a1 / 2);                % how far pixels move apart
            tc.verifyEqual(project(ax, P), cursor + (p0 + [30; 20] - cursor) * k + [30; 30], 'AbsTol', 0.5);
        end

        function testResetByDoubleClickButtonAndNewDesign(tc)
            % a double-click on the drawing (SelectionType 'open', or a second left
            % press within 0.5 s and 4 px of a first one that did not drag), the button
            % and a new design shown give the default view (35, 18) with the fitted
            % angle and target again; a new design also ends a drag going on
            app = tc.App;
            ax = app.ViewAxes;
            c = centreOf(ax);
            fitted = cameraOf(ax);
            tc.verifyEqual(fitted.View, [35 18], 'AbsTol', 1e-9);
            tc.verifyEqual(char(app.ViewResetButton.Enable), 'on');
            tc.verifyEqual(app.VIEW_DOUBLE_CLICK, [0.5 4]);
            clock = containers.Map({'t'}, {10});
            app.ViewClockFcn = @() clock('t');
            turnZoomAndPan(app, c, clock);
            tc.assertGreaterThan(norm(ax.CameraPosition - fitted.CameraPosition), 0);
            viewPress(app, c, 'normal');                    % the first press of the double-click
            viewRelease(app, c);
            viewPress(app, c, 'open');
            viewRelease(app, c);
            verifyCamera(tc, cameraOf(ax), fitted, 'double-click');
            % the second press 2 px off: SelectionType 'normal', a double-click still
            turnZoomAndPan(app, c, clock);
            clock('t') = 20;
            viewPress(app, c, 'normal');
            viewMove(app, c + [1 0]);
            viewRelease(app, c + [1 0]);
            clock('t') = 20.3;
            viewPress(app, c + [2 1], 'normal');
            verifyCamera(tc, cameraOf(ax), fitted, 'double-click 2 px off');
            tc.verifyEmpty(app.UIFigure.WindowButtonMotionFcn);
            % not a double-click: a first press that dragged, a second one too late
            turnZoomAndPan(app, c, clock);
            clock('t') = 30;
            viewPress(app, c, 'normal');
            viewMove(app, c + [10 0]);
            viewMove(app, c + [1 0]);
            viewRelease(app, c + [1 0]);
            clock('t') = 30.2;
            viewPress(app, c + [2 0], 'normal');
            viewRelease(app, c + [2 0]);
            tc.verifyGreaterThan(norm(ax.CameraPosition - fitted.CameraPosition), 0, 'after a drag');
            clock('t') = 40;
            viewPress(app, c, 'normal');
            viewRelease(app, c);
            clock('t') = 40.6;
            viewPress(app, c, 'normal');
            viewRelease(app, c);
            tc.verifyGreaterThan(norm(ax.CameraPosition - fitted.CameraPosition), 0, 'too late');
            % the button
            press(app.ViewResetButton);
            verifyCamera(tc, cameraOf(ax), fitted, 'button');
            % a new design, shown during a drag, which it ends
            turnZoomAndPan(app, c, clock);
            viewPress(app, c, 'normal');
            viewMove(app, c + [30 0]);
            show(app, tc.M4);
            verifyCamera(tc, cameraOf(ax), fitted, 'new design');
            tc.verifyEmpty(app.UIFigure.WindowButtonMotionFcn);
            viewMove(app, c + [90 0]);
            viewRelease(app, c + [90 0]);
            verifyCamera(tc, cameraOf(ax), fitted, 'after the new design');
            % a failed run shown during a drag ends it too
            viewPress(app, c, 'normal');
            show(app, tc.Failed);
            tc.verifyEmpty(app.UIFigure.WindowButtonMotionFcn);
        end

        function testFitDoesNotDependOnTheTab(tc)
            % the fitted camera comes from the drawing alone: a design drawn while
            % another tool is open, in a window of another size and aspect (a tall
            % axes instead of a wide one), gets the camera of one drawn in view, keeps it
            % when the tool is opened and when the window is resized, and stays inside its
            % axes. (A hidden window lays out every page, so the size stands in for an
            % axes not laid out yet.) Closing the window during a frame raises nothing.
            app = tc.App;
            inView = cameraOf(app.ViewAxes);
            other = GearboxDesigner('Visible', 'off');
            tc.addTeardown(@delete, other);
            other.UIFigure.Position(3:4) = [800 900];                      % the menu takes 260 px
            enterStudy(other);
            other.RunFcn = @(~) tc.M4;
            compute(other);
            tc.assertNotEqual(currentTool(other), 'design.view');
            verifyCamera(tc, cameraOf(other.ViewAxes), inView, 'drawn with another tool open');
            openTool(other, 'design.view');
            drawnow;
            born = [390 290];                    % of an axes the browser has not laid out yet
            waited = tic();
            while isequal(round(other.ViewAxes.InnerPosition(3:4)), born) && toc(waited) < 100
                pause(0.25);
            end
            a = other.ViewAxes.InnerPosition(3:4);
            b = app.ViewAxes.InnerPosition(3:4);
            tc.assertTrue(a(1) < a(2) && b(1) > b(2), sprintf('axes %s and %s', mat2str(a), mat2str(b)));
            verifyCamera(tc, cameraOf(other.ViewAxes), inView, 'then shown');
            verifyInside(tc, other.ViewAxes, 'drawn with another tool open, then shown');
            other.UIFigure.Position(3:4) = [1400 600];
            drawnow;
            verifyCamera(tc, cameraOf(other.ViewAxes), inView, 'then resized');
            verifyInside(tc, other.ViewAxes, 'then resized');
            % the window closed while a frame of a rotation is drawn
            c = centreOf(other.ViewAxes);
            viewPress(other, c, 'normal');
            other.ViewFrameFcn = @() delete(other);
            tc.verifyWarningFree(@() viewMove(other, c + [10 0]));
            tc.verifyFalse(isvalid(other));
        end

        function testMotionDuringAFrameIsDropped(tc)
            % a motion event that arrives while a frame is drawn is dropped, not queued;
            % the release draws the last position; a wheel event is never lost
            app = tc.App;
            ax = app.ViewAxes;
            g = app.VIEW_GAIN;
            c = centreOf(ax);
            v0 = viewOf(ax);
            viewPress(app, c, 'normal');
            app.ViewFrameFcn = once(@() viewMove(app, c + [80 0]));
            viewMove(app, c + [20 0]);
            verifyView(tc, ax, v0 + [-20 0] * g);
            app.ViewFrameFcn = @() [];
            viewRelease(app, c + [80 0]);
            verifyView(tc, ax, v0 + [-80 0] * g);
            resetView(app);
            a0 = ax.CameraViewAngle;
            viewPress(app, c, 'normal');
            app.ViewFrameFcn = once(@() viewScroll(app, c + [10 0], -1));
            viewMove(app, c + [10 0]);
            tc.verifyEqual(ax.CameraViewAngle, a0 / app.VIEW_ZOOM, 'RelTol', 1e-12);
            viewRelease(app, c + [10 0]);
            verifyView(tc, ax, v0 + [-10 0] * g);
            tc.verifyEqual(ax.CameraViewAngle, a0 / app.VIEW_ZOOM, 'RelTol', 1e-12);
        end

        function testFigureCallbacksDriveTheHandlers(tc)
            % the figure's callbacks read its pointer when they run (the latest
            % position) and its SelectionType: left rotates, right pans, a double-click
            % resets; the wheel zooms by its scroll count
            app = tc.App;
            ax = app.ViewAxes;
            fig = app.UIFigure;
            g = app.VIEW_GAIN;
            c = centreOf(ax);
            fitted = cameraOf(ax);
            v0 = fitted.View;
            fig.CurrentPoint = c;
            fig.SelectionType = 'normal';
            fig.WindowButtonDownFcn(fig, []);
            fig.CurrentPoint = c + [30 0];
            fig.WindowButtonMotionFcn(fig, []);
            verifyView(tc, ax, v0 + [-30 0] * g);
            fig.CurrentPoint = c + [45 -10];
            fig.WindowButtonUpFcn(fig, []);
            verifyView(tc, ax, v0 + [-45 10] * g);
            tc.verifyEmpty(fig.WindowButtonMotionFcn);
            a0 = ax.CameraViewAngle;
            fig.WindowScrollWheelFcn(fig, struct('VerticalScrollCount', 1));
            tc.verifyEqual(ax.CameraViewAngle, a0 * app.VIEW_ZOOM, 'RelTol', 1e-12);
            t0 = ax.CameraTarget;
            fig.CurrentPoint = c;
            fig.SelectionType = 'alt';
            fig.WindowButtonDownFcn(fig, []);
            fig.CurrentPoint = c + [10 10];
            fig.WindowButtonMotionFcn(fig, []);
            fig.WindowButtonUpFcn(fig, []);
            tc.verifyGreaterThan(norm(ax.CameraTarget - t0), 0);
            fig.SelectionType = 'open';
            fig.WindowButtonDownFcn(fig, []);
            fig.WindowButtonUpFcn(fig, []);
            verifyCamera(tc, cameraOf(ax), fitted, 'double-click');
        end

        function testHintAndButtonFollowTheLanguage(tc)
            % one line of the mouse actions under the caption, the reset button on its
            % right, in the language of the interface
            app = tc.App;
            tc.addTeardown(@setLanguage, app, 'tr');
            for lang = {'tr', 'en'}
                setLanguage(app, lang{1});
                tc.verifyEqual(app.ViewHint.Text, gbd.ui.str('ui_view_hint', lang{1}), lang{1});
                tc.verifyEqual(app.ViewResetButton.Text, gbd.ui.str('ui_view_reset', lang{1}), lang{1});
            end
            tc.verifyEqual(app.ViewHint.Parent, app.ViewCaption.Parent);
            tc.verifyEqual(app.ViewHint.Layout.Row, app.ViewCaption.Layout.Row + 1);
            tc.verifyEqual(app.ViewResetButton.Layout.Row, app.ViewHint.Layout.Row);
        end

        function testPlayPauseAndSpeed(tc)
            % the play button and the speed list in the header, beside the hint, with
            % the note under them; at 1x the input shaft turns half a turn a second (a
            % turn in 2 s), at 2x a whole one; a pause stops the motion; a new result
            % starts a new animator from the drawing as drawn; a hidden window starts no
            % timer; opening another tool stops the playing; the texts follow the
            % language
            app = tc.App;
            P = toolPage(app, 'design.view');
            tc.addTeardown(@pause, P);
            tc.addTeardown(@setLanguage, app, 'tr');
            head = app.ViewHint.Parent;
            tc.verifyEqual([P.PlayButton.Parent, P.SpeedDropDown.Parent, P.MotionNote.Parent], ...
                [head, head, head]);
            tc.verifyEqual([P.PlayButton.Layout.Row, P.SpeedDropDown.Layout.Row], ...
                repmat(app.ViewHint.Layout.Row, 1, 2));
            tc.verifyGreaterThan(P.MotionNote.Layout.Row, app.ViewHint.Layout.Row);
            tc.verifyEqual(P.PlayButton.Text, gbd.ui.str('design_view_play', 'tr'));
            tc.verifyEqual(P.MotionNote.Text, gbd.ui.str('design_view_motion_note', 'tr'));
            tc.verifyEqual(P.SpeedDropDown.ItemsData, [0.25 0.5 1 2 4]);
            tc.verifyEqual(P.SpeedDropDown.Items, {'0,25×', '0,5×', '1×', '2×', '4×'});
            tc.verifyEqual(P.SpeedDropDown.Value, 1);
            A = P.Animator;
            tc.assertNotEmpty(A);
            k = find(strcmp({A.Motion.role}, 'input'), 1);
            tc.assertNotEmpty(k);
            % before any play the drawing is as drawn and advancing does nothing
            advance(P, 1);
            tc.verifyEmpty(A.Transforms);
            play(P);
            tc.verifyTrue(P.Playing);
            tc.verifyEmpty(P.Timer);                                   % a hidden window
            tc.verifyEqual(P.PlayButton.Text, gbd.ui.str('design_view_pause', 'tr'));
            advance(P, 1);
            tc.verifyEqual(A.Theta, pi, 'AbsTol', 1e-12);
            tc.verifyEqual(inputAngle(A, k), pi, 'AbsTol', 1e-9);
            P.SpeedDropDown.Value = 2;
            advance(P, 1);
            tc.verifyEqual(A.Theta, 3 * pi, 'AbsTol', 1e-12);          % a whole turn more
            pause(P);
            tc.verifyFalse(P.Playing);
            tc.verifyEqual(P.PlayButton.Text, gbd.ui.str('design_view_play', 'tr'));
            advance(P, 1);
            tc.verifyEqual(A.Theta, 3 * pi, 'AbsTol', 1e-12);
            % the button toggles
            press(P.PlayButton);
            tc.verifyTrue(P.Playing);
            press(P.PlayButton);
            tc.verifyFalse(P.Playing);
            % a new result: a new animator, from the drawing as drawn
            P.SpeedDropDown.Value = 1;
            play(P);
            show(app, tc.Study);
            tc.verifyFalse(isvalid(A));
            tc.verifyEqual(P.Animator.Theta, 0);
            tc.verifyEmpty(P.Animator.Transforms);
            tc.verifyTrue(P.Playing);
            advance(P, 0.5);
            tc.verifyEqual(P.Animator.Theta, pi / 2, 'AbsTol', 1e-12);
            % another tool stops the playing
            openTool(app, 'design.result');
            tc.verifyFalse(P.Playing);
            tc.verifyEqual(P.PlayButton.Text, gbd.ui.str('design_view_play', 'tr'));
            openTool(app, 'design.view');
            % a failed run: nothing to play
            show(app, tc.Failed);
            tc.verifyEmpty(P.Animator);
            tc.verifyEqual(char(P.PlayButton.Enable), 'off');
            play(P);
            tc.verifyFalse(P.Playing);
            show(app, tc.M4);
            tc.verifyEqual(char(P.PlayButton.Enable), 'on');
            % the language
            setLanguage(app, 'en');
            tc.verifyEqual(P.PlayButton.Text, gbd.ui.str('design_view_play', 'en'));
            tc.verifyEqual(P.MotionNote.Text, gbd.ui.str('design_view_motion_note', 'en'));
            tc.verifyEqual(P.SpeedDropDown.Items, {'0.25×', '0.5×', '1×', '2×', '4×'});
            tc.verifyEqual(P.SpeedDropDown.Value, 1);
        end
    end
end

function a = inputAngle(A, k)
% The angle of the k-th hgtransform of the animator A about the x axis, in [0, 2 pi).
M = A.Transforms(k).Matrix;
a = mod(atan2(M(3, 2), M(2, 2)), 2 * pi);
end

% ---------------------------------------------------------------- helpers

function show(app, res)
% res shown in app (a run that returns it), the 3-D view open and laid out.
app.RunFcn = @(~) res;
openTool(app, 'design.view');
compute(app);
drawnow;
end

function f = ticking()
% A clock that moves on a second at every reading.
state = containers.Map({'t'}, {0});
f = @() tick(state);
end

function t = tick(state)
t = state('t') + 1;
state('t') = t;
end

function c = centreOf(ax)
% The centre of the axes ax in figure pixels, as the figure's CurrentPoint gives it.
p = getpixelposition(ax, true);
c = p(1:2) + p(3:4) / 2;
end

function off = viewerToFigure(ax)
% What turns a pixel of the viewer of ax (MATLAB's projection) into figure pixels: the
% viewer's origin is that of the container of ax.
p = getpixelposition(ax, true);
off = p(1:2) - ax.Position(1:2);
end

function m = viewportCentreInFigure(ax)
m = viewportCentre(ax).' + viewerToFigure(ax);
end

function s = cameraOf(ax)
s = struct('View', viewOf(ax), 'CameraPosition', ax.CameraPosition, 'CameraTarget', ax.CameraTarget, ...
    'CameraUpVector', ax.CameraUpVector, 'CameraViewAngle', ax.CameraViewAngle);
end

function verifyCamera(tc, s, ref, what)
tol = 1e-9 * norm(ref.CameraPosition - ref.CameraTarget);
tc.verifyEqual(s.View, ref.View, 'AbsTol', 1e-9, what);
tc.verifyEqual(s.CameraViewAngle, ref.CameraViewAngle, 'RelTol', 1e-12, what);
tc.verifyEqual(s.CameraTarget, ref.CameraTarget, 'AbsTol', tol, what);
tc.verifyEqual(s.CameraPosition, ref.CameraPosition, 'AbsTol', tol, what);
end

function verifyView(tc, ax, v)
% The view of the camera of ax (viewOf) is v, the azimuth within a whole turn.
d = viewOf(ax) - v;
d(1) = mod(d(1) + 180, 360) - 180;
tc.verifyEqual(d, [0 0], 'AbsTol', 1e-6, sprintf('view %s, expected %s', mat2str(viewOf(ax), 6), mat2str(v, 6)));
end

function v = viewOf(ax)
% [az el] of the camera of ax as view defines them: the direction from the target to
% the camera, in data units divided by the data aspect ratio, its azimuth from the
% negative y axis counterclockwise and its elevation. (The View property of an axes
% whose camera is set does not always give it exactly.)
d = (ax.CameraPosition - ax.CameraTarget) ./ ax.DataAspectRatio;
v = [atan2d(d(1), -d(2)), asind(d(3) / norm(d))];
end

function q = lightsSeenByTheCamera(ax)
% Where each light of ax stands to the camera: its offset from the target in units of
% the camera's distance, along the right, the up and the back of the camera (3 x n,
% the lights in the order of their handles' numbers); the direction for a light at
% infinity.
dar = ax.DataAspectRatio;
back = (ax.CameraPosition - ax.CameraTarget) ./ dar;
d = norm(back);
back = back / d;
right = cross([0 0 1], back);
right = right / norm(right);
up = cross(back, right);
L = findobj(ax, 'Type', 'light');
[~, order] = sort(double(L));
q = zeros(3, numel(L));
for k = 1:numel(L)
    h = L(order(k));
    w = h.Position ./ dar;
    if strcmp(h.Style, 'local')
        w = (w - ax.CameraTarget ./ dar) / d;
    else
        w = w / norm(w);
    end
    q(:, k) = [w * right.'; w * up.'; w * back.'];
end
end

function s = dragCamera(app, from, to, n)
% The camera after a left drag from from to to in n motion events, along a path that
% wanders between them.
viewPress(app, from, 'normal');
for k = 1:n - 1
    viewMove(app, from + (to - from) * k / n + [7 * sin(k), 5 * cos(2 * k)]);
end
viewMove(app, to);
viewRelease(app, to);
s = cameraOf(app.ViewAxes);
end

function turnZoomAndPan(app, c, clock)
% A turn, three wheel events in and a pan from c; with clock (a map holding the time
% 't' the window reads), a second passes before each press and wheel event.
if nargin < 3
    clock = containers.Map({'t'}, {0});
end
for step = {@() viewPress(app, c, 'normal'), @() viewMove(app, c + [70 -30]), ...
        @() viewRelease(app, c + [70 -30]), @() viewScroll(app, c, -1), @() viewScroll(app, c, -1), ...
        @() viewScroll(app, c, -1), @() viewPress(app, c, 'alt'), @() viewMove(app, c + [20 15]), ...
        @() viewRelease(app, c + [20 15])}
    clock('t') = clock('t') + 1;
    step{1}();
end
end

function V = drawnVertices(ax)
% Every vertex of the surfaces and patches in ax, 3 x n.
V = zeros(3, 0);
for h = reshape(findobj(ax, 'Type', 'surface'), 1, [])
    V = [V, [h.XData(:).'; h.YData(:).'; h.ZData(:).']]; %#ok<AGROW>
end
for h = reshape(findobj(ax, 'Type', 'patch'), 1, [])
    V = [V, h.Vertices.']; %#ok<AGROW>
end
end

function P = allDrawnPoints(ax)
% The vertices drawn in ax and the anchors of its texts placed in data units, 3 x n.
P = drawnVertices(ax);
for h = reshape(findobj(ax, 'Type', 'text'), 1, [])
    if strcmp(h.Units, 'data')
        P = [P, h.Position(:)]; %#ok<AGROW>
    end
end
end

function E = dirs26()
% The 26 directions to the neighbours of a cube's centre, unit vectors, 3 x 26.
[x, y, z] = ndgrid(-1:1);
E = [x(:), y(:), z(:)].';
E = E(:, any(E, 1));
E = E ./ vecnorm(E, 2, 1);
end

function px = project(ax, P)
% Pixels of the points P (3 x n, data) in the viewer of ax, by MATLAB's own transforms
% (R2023b internals).
px = matlab.graphics.chart.internal.convertDataSpaceCoordsToViewerCoords(ax, P);
end

function vp = viewportOf(ax)
% The viewport of the camera of ax in the viewer's pixels (R2023b internals).
drawnow;
cam = matlab.graphics.internal.getSpatialTransforms(ax);
vp = cam.Viewport;
assert(strcmp(char(vp.Units), 'pixels'));
vp = vp.Position;
end

function c = viewportCentre(ax)
vp = viewportOf(ax);
c = (vp(1:2) + vp(3:4) / 2).';
end

function span = verifyInside(tc, ax, what)
% Every vertex drawn in ax projects inside its viewport; span is the larger side of
% their box over the smaller side of the viewport.
vp = viewportOf(ax);
px = project(ax, drawnVertices(ax));
tc.assertNotEmpty(px, what);
lo = min(px, [], 2).';
hi = max(px, [], 2).';
tc.verifyGreaterThanOrEqual(lo, vp(1:2) - 0.5, what);
tc.verifyLessThanOrEqual(hi, vp(1:2) + vp(3:4) + 0.5, what);
span = max(hi - lo) / min(vp(3:4));
end

function verifyCentred(tc, ax, message)
% The text message of the empty view stands at the centre of the viewport of ax.
h = findobj(ax, 'Type', 'text', 'String', message);
tc.assertNumElements(h, 1, message);
units = h.Units;
h.Units = 'data';
at = h.Position(:);
h.Units = units;
if numel(at) < 3
    at(3) = 0;
end
tc.verifyEqual(project(ax, at), viewportCentre(ax), 'AbsTol', 1, message);
end

function f = once(g)
% A function that calls g the first time it is called and does nothing after.
state = containers.Map({'done'}, {false});
f = @() callOnce(g, state);
end

function callOnce(g, state)
if ~state('done')
    state('done') = true; %#ok<NASGU> a handle: the map keeps it
    g();
end
end

function press(h)
h.ButtonPushedFcn(h, []);
end

function setConfirm(app, f)
app.ConfirmFcn = f;
end
