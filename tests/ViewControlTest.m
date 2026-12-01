classdef ViewControlTest < matlab.unittest.TestCase
%VIEWCONTROLTEST The mouse control of the 3-D view of the app window (GearboxDesigner).
%   The handlers of the view are called with synthetic pointer positions (figure
%   pixels) and wheel counts. A left drag rotates by a constant angle per pixel of the
%   drag from where it started, whatever the number of motion events, its elevation
%   clamped; the wheel zooms by a constant factor per notch toward the drawing's
%   centre, within its clamp; a right drag (shift + left and the middle button too)
%   pans, the drawing following the pointer; a double-click and the button reset the
%   view, as a new design does. Rotating and panning keep the view angle and the
%   camera's distance to its target. The fitted view keeps every vertex drawn inside
%   the axes at any orientation (checked with MATLAB's own projection of the axes), and
%   a drawing made while the tab has never been shown gets the camera of one made in
%   view. Nothing happens outside the axes, on another tab or without a drawing. A
%   motion event that arrives while a frame is drawn is dropped and the release draws
%   the last position, while no wheel notch is lost. The figure's own callbacks drive
%   the same handlers with its CurrentPoint and SelectionType. The default
%   interactions of the axes are off; the hint and the button follow the language.
%   One hidden window, shared by the tests, shows the M4 case
%   (archCase('M4', 9000, 1500)) at the start of each test; the study is drawn where a
%   test says so. Both cases are run once for the class.

    properties
        App         % the hidden window, shared by the tests
        M4          % gbd.run(archCase('M4', 9000, 1500))
        Study       % gbd.run(gbd.lib.studyCase())
        Frame       % the window's own ViewFrameFcn
    end

    properties (TestParameter)
        design = {'M4', 'study'}
    end

    methods (TestClassSetup)
        function openWindow(tc)
            tc.M4 = gbd.run(archCase('M4', 9000, 1500));
            tc.Study = gbd.run(gbd.lib.studyCase());
            tc.assertTrue(tc.M4.ok && tc.Study.ok);
            tc.App = GearboxDesigner('Visible', 'off');
            tc.addTeardown(@delete, tc.App);
            tc.Frame = tc.App.ViewFrameFcn;
            enterStudy(tc.App);
        end
    end

    methods (TestMethodSetup)
        function showTheM4Case(tc)
            tc.App.ViewFrameFcn = tc.Frame;
            show(tc.App, tc.M4);
        end
    end

    methods (Test)
        function testDefaultInteractivityOff(tc)
            % the app's own handlers replace the default interactions of the axes (and
            % of the axes holding the legend); the figure calls them on a press, a
            % release and the wheel, and on a motion only during a drag
            app = tc.App;
            tc.verifyEqual(char(app.ViewAxes.InteractionContainer.Enabled), 'off');
            tc.verifyEqual(char(app.ViewAxes.Toolbar.Visible), 'off');
            lg = findall(app.UIFigure, 'Type', 'legend');
            tc.assertNumElements(lg, 1);
            tc.verifyEqual(char(lg.Axes.InteractionContainer.Enabled), 'off');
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
        end

        function testRotationFollowsTheDragFromItsStart(tc)
            % a constant angle per pixel from the start of the drag: right turns the
            % azimuth back and down raises the elevation (the near side follows the
            % pointer); one big motion event or many small ones give the same camera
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
            app = tc.App;
            ax = app.ViewAxes;
            tc.verifyEqual(app.VIEW_ELEVATION, 89);
            v0 = viewOf(ax);
            c = centreOf(ax);
            viewPress(app, c, 'normal');
            viewMove(app, c + [0 -1000]);
            verifyView(tc, ax, [v0(1) 89]);
            viewMove(app, c + [0 1000]);
            verifyView(tc, ax, [v0(1) -89]);
            viewMove(app, c + [0 -100]);
            verifyView(tc, ax, [v0(1) v0(2) + 100 * app.VIEW_GAIN]);
            viewRelease(app, c + [0 -100]);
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

        function testDrawingStaysInsideTheView(tc, design)
            % at the default view and turned to other orientations, every vertex of the
            % surfaces and patches drawn projects inside the axes (MATLAB's projection)
            app = tc.App;
            if strcmp(design, 'study')
                show(app, tc.Study);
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
                    verifyInside(tc, ax, sprintf('%s, view(%g, %g)', design, az, el));
                end
            end
        end

        function testNothingHappensOutsideTheAxesOrWithoutADrawing(tc)
            app = tc.App;
            ax = app.ViewAxes;
            c = centreOf(ax);
            p = getpixelposition(ax, true);
            outside = [p(1) - 40, c(2)];                    % left of the axes: the inputs
            before = cameraOf(ax);
            for kind = {'normal', 'alt', 'extend', 'open'}
                viewPress(app, outside, kind{1});
                viewMove(app, outside + [100 50]);
                viewRelease(app, outside + [100 50]);
            end
            viewScroll(app, outside, -3);
            tc.verifyEqual(cameraOf(ax), before);
            tc.verifyEmpty(app.UIFigure.WindowButtonMotionFcn);
            % a double-click outside the axes resets nothing
            viewPress(app, c, 'normal');
            viewMove(app, c + [40 0]);
            viewRelease(app, c + [40 0]);
            turned = cameraOf(ax);
            tc.assertNotEqual(turned.View, before.View);
            viewPress(app, outside, 'open');
            tc.verifyEqual(cameraOf(ax), turned);
            % another tab, over the place of the axes
            app.TabGroup.SelectedTab = app.SummaryTab;
            viewPress(app, c, 'normal');
            viewMove(app, c + [60 0]);
            viewRelease(app, c + [60 0]);
            viewScroll(app, c, -2);
            viewPress(app, c, 'open');
            tc.verifyEqual(cameraOf(ax), turned);
            tc.verifyEmpty(app.UIFigure.WindowButtonMotionFcn);
            % a window without a drawing
            fresh = GearboxDesigner('Visible', 'off');
            tc.addTeardown(@delete, fresh);
            fresh.TabGroup.SelectedTab = fresh.ViewTab;
            drawnow;
            fx = fresh.ViewAxes;
            fc = centreOf(fx);
            empty = cameraOf(fx);
            for kind = {'normal', 'alt', 'open'}
                viewPress(fresh, fc, kind{1});
                viewMove(fresh, fc + [80 30]);
                viewRelease(fresh, fc + [80 30]);
            end
            viewScroll(fresh, fc, -2);
            resetView(fresh);
            tc.verifyEqual(cameraOf(fx), empty);
            tc.verifyEmpty(fresh.UIFigure.WindowButtonMotionFcn);
            tc.verifyEqual(char(fresh.ViewResetButton.Enable), 'off');
        end

        function testWheelZoomsByAFactorPerNotch(tc)
            % a notch away from the user zooms in, one toward the user out, by 1.15 on
            % the view angle, between a tenth and three times the fitted angle; toward
            % the drawing's centre, which keeps its place on the screen after a pan
            app = tc.App;
            ax = app.ViewAxes;
            z = app.VIEW_ZOOM;
            tc.verifyEqual(z, 1.15);
            tc.verifyEqual(app.VIEW_ZOOM_RANGE, [0.1 3]);
            c = centreOf(ax);
            a0 = ax.CameraViewAngle;                        % the fitted angle
            t0 = ax.CameraTarget;
            d0 = norm(ax.CameraPosition - t0);
            viewScroll(app, c, -1);
            tc.verifyEqual(ax.CameraViewAngle, a0 / z, 'RelTol', 1e-12);
            viewScroll(app, c, 1);
            tc.verifyEqual(ax.CameraViewAngle, a0, 'RelTol', 1e-12);
            viewScroll(app, c, 2);
            tc.verifyEqual(ax.CameraViewAngle, a0 * z ^ 2, 'RelTol', 1e-12);
            viewScroll(app, c, -3);
            tc.verifyEqual(ax.CameraViewAngle, a0 / z, 'RelTol', 1e-12);
            tc.verifyEqual(ax.CameraTarget, t0, 'AbsTol', 1e-9 * d0);
            tc.verifyEqual(norm(ax.CameraPosition - ax.CameraTarget), d0, 'RelTol', 1e-12);
            viewScroll(app, c, -100);
            tc.verifyEqual(ax.CameraViewAngle, a0 / 10, 'RelTol', 1e-12);
            viewScroll(app, c, -1);
            tc.verifyEqual(ax.CameraViewAngle, a0 / 10, 'RelTol', 1e-12);
            viewScroll(app, c, 200);
            tc.verifyEqual(ax.CameraViewAngle, 3 * a0, 'RelTol', 1e-12);
            resetView(app);
            viewPress(app, c, 'alt');
            viewMove(app, c + [60 -35]);
            viewRelease(app, c + [60 -35]);
            drawnow;
            p1 = project(ax, t0.');
            for n = [-2 3 -4]
                viewScroll(app, c, n);
                drawnow;
                tc.verifyEqual(project(ax, t0.'), p1, 'AbsTol', 0.5, sprintf('%d notches', n));
            end
        end

        function testRightDragPans(tc)
            % the drawing follows the pointer: every point moves on the screen by the
            % drag; the camera target moves, the view, its angle and the distance stay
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
        end

        function testResetByDoubleClickButtonAndNewDesign(tc)
            % a double-click on the drawing, the button and a new design shown give the
            % default view (35, 18) with the fitted angle and target again
            app = tc.App;
            ax = app.ViewAxes;
            c = centreOf(ax);
            fitted = cameraOf(ax);
            tc.verifyEqual(fitted.View, [35 18], 'AbsTol', 1e-9);
            tc.verifyEqual(char(app.ViewResetButton.Enable), 'on');
            turnZoomAndPan(app, c);
            tc.assertGreaterThan(norm(ax.CameraPosition - fitted.CameraPosition), 0);
            viewPress(app, c, 'normal');                    % the first press of the double-click
            viewRelease(app, c);
            viewPress(app, c, 'open');
            viewRelease(app, c);
            verifyCamera(tc, cameraOf(ax), fitted, 'double-click');
            turnZoomAndPan(app, c);
            press(app.ViewResetButton);
            verifyCamera(tc, cameraOf(ax), fitted, 'button');
            turnZoomAndPan(app, c);
            show(app, tc.M4);
            verifyCamera(tc, cameraOf(ax), fitted, 'new design');
        end

        function testFitDoesNotDependOnTheTab(tc)
            % the fitted camera comes from the drawing alone: a design drawn while
            % another tab is selected, in a window of another size and aspect (a tall
            % axes instead of a wide one), gets the camera of one drawn in view, keeps it
            % when the tab is shown and stays inside its axes. (A hidden window lays out
            % every tab, so the size stands in for an axes not laid out yet.)
            app = tc.App;
            inView = cameraOf(app.ViewAxes);
            other = GearboxDesigner('Visible', 'off');
            tc.addTeardown(@delete, other);
            other.UIFigure.Position(3:4) = [1100 900];
            enterStudy(other);
            other.RunFcn = @(~) tc.M4;
            compute(other);
            tc.assertNotEqual(other.TabGroup.SelectedTab, other.ViewTab);
            verifyCamera(tc, cameraOf(other.ViewAxes), inView, 'drawn with another tab selected');
            other.TabGroup.SelectedTab = other.ViewTab;
            drawnow;
            a = other.ViewAxes.InnerPosition(3:4);
            b = app.ViewAxes.InnerPosition(3:4);
            tc.assertTrue(a(1) < a(2) && b(1) > b(2), sprintf('axes %s and %s', mat2str(a), mat2str(b)));
            verifyCamera(tc, cameraOf(other.ViewAxes), inView, 'then shown');
            verifyInside(tc, other.ViewAxes, 'drawn with another tab selected, then shown');
        end

        function testMotionDuringAFrameIsDropped(tc)
            % a motion event that arrives while a frame is drawn is dropped, not queued;
            % the release draws the last position; a wheel notch is never lost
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
    end
end

% ---------------------------------------------------------------- helpers

function show(app, res)
% res shown in app (a run that returns it), the 3-D tab selected and laid out.
app.RunFcn = @(~) res;
app.TabGroup.SelectedTab = app.ViewTab;
compute(app);
drawnow;
end

function c = centreOf(ax)
% The centre of the axes ax in figure pixels, as the figure's CurrentPoint gives it.
p = getpixelposition(ax, true);
c = p(1:2) + p(3:4) / 2;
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

function turnZoomAndPan(app, c)
viewPress(app, c, 'normal');
viewMove(app, c + [70 -30]);
viewRelease(app, c + [70 -30]);
viewScroll(app, c, -3);
viewPress(app, c, 'alt');
viewMove(app, c + [20 15]);
viewRelease(app, c + [20 15]);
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

function px = project(ax, P)
% Pixels of the points P (3 x n, data) in the viewer of ax, by MATLAB's own transforms.
px = matlab.graphics.chart.internal.convertDataSpaceCoordsToViewerCoords(ax, P);
end

function verifyInside(tc, ax, what)
% Every vertex drawn in ax projects inside its viewport (the camera's, in pixels).
drawnow;
cam = matlab.graphics.internal.getSpatialTransforms(ax);
vp = cam.Viewport;
tc.assertEqual(char(vp.Units), 'pixels');
vp = vp.Position;
px = project(ax, drawnVertices(ax));
tc.assertNotEmpty(px, what);
lo = min(px, [], 2).';
hi = max(px, [], 2).';
tc.verifyGreaterThanOrEqual(lo, vp(1:2) - 0.5, what);
tc.verifyLessThanOrEqual(hi, vp(1:2) + vp(3:4) + 0.5, what);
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
