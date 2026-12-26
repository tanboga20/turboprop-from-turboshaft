classdef ViewPage < gbd.tools.Page
%VIEWPAGE The page of the tool 3D view and motion (3B görünüm ve hareket), design.view.
%   P = gbd.tools.design.ViewPage(parent, ctx) is the page of design.view in parent, the
%   panel the shell gives it, with ctx the shell (GearboxDesigner). The shell builds it
%   at its first opening or at the first design result it shows, whichever comes first,
%   then shows every result with render.
%
%   The selected design of the result shown, drawn by the draw of its architecture in
%   the catalog of the run (res.catalog, gbd.arch.byCode), with a legend of its parts
%   (gbd.viz.partTexts) and the labels of the power flow at the points the drawing
%   gives; above it the caption (the line of the design's description and its mass, the
%   stale mark before it while the result is stale), the line of the mouse actions and
%   "Görünümü sıfırla", both shown with a drawing only. Without a design a sentence in
%   the middle of the axes: no run yet, or a run without a design.
%
%   The view has its own mouse control in place of the default interactions of its
%   axes, over the axes, while its tool is open and a drawing is shown: a left drag
%   rotates the camera around the drawing's centre by VIEW_GAIN degrees per pixel of the
%   drag from where it started (azimuth with the horizontal drag, elevation with the
%   vertical one; the near side follows the pointer; at ±VIEW_ELEVATION the elevation
%   stops and the drag goes on from there), a right drag (shift + left and the middle
%   button too) pans so that the drawing follows the pointer, the wheel zooms toward
%   the cursor (away from the user in) and a double-click or "Görünümü sıfırla" gives
%   the default view again, as a new design does: the drawing's own view (35, 18 for M1
%   and M4), the smallest sphere around everything drawn filling the smaller side of
%   the axes, so no part leaves the view at any orientation. R2023b sends ±1 for every
%   browser wheel event, so a wheel event zooms by VIEW_ZOOM on the view angle when it
%   comes VIEW_ZOOM_TIME or more after the last one, by a part of it when sooner,
%   between VIEW_ZOOM_RANGE times the fitted angle. A double-click is also a second left
%   press within VIEW_DOUBLE_CLICK seconds and pixels of a first one that did not drag.
%   Rotating and panning keep the view angle and the camera's distance, so the drawing
%   keeps its size; the lights keep their place to the camera. A motion event that
%   arrives while a frame is drawn is dropped, the release drawing the last position.
%   The shell's figure passes its mouse events to the page through the shell's hooks
%   (viewPress, viewRelease, viewScroll); during a drag the figure calls viewMove of
%   the page. The page draws a frame with the shell's hidden ViewFrameFcn and reads the
%   time with its hidden ViewClockFcn (tests replace them).
%
%   Beside the hint, "Oynat" plays the motion of the drawing (the field motion of the
%   catalog's drawings) with a gbd.viz.Animator: the gears turn at their true ratios,
%   kinematics only, slowed down so that at 1x the input shaft makes a turn in
%   TURN_TIME seconds; the list beside it sets the speed (SPEEDS), and a note under the
%   line says so. A timer draws MOTION_RATE frames a second, in a visible window only;
%   it stops when the page is left (shown(P, false)) and when the window closes. A new
%   drawing gets a new animator, from the drawing as drawn, and goes on playing; a
%   result without a design, or a drawing without a motion (a draw that gives none),
%   stops the playing and leaves the button off.
%
%   Besides the methods of gbd.tools.Page:
%     render(P, res, stale)   the drawing of res ([] for none) with its fitted camera,
%                             its caption stale when stale; a drag going on ends
%     relabel(P)              the caption, legend, labels, hint and button in the
%                             language of the interface
%     designChanged(P)        the caption follows the staleness of the result
%                             (designStale)
%     shown(P, isShown)       leaving the tool ends a drag going on
%     viewPress(P, pos, kind) the mouse handlers: pos the pointer [x y] in figure
%     viewMove(P, pos)        pixels, kind its SelectionType ('normal' rotates, 'alt'
%     viewRelease(P, pos)     and 'extend' pan, 'open' resets), count the wheel's
%     viewScroll(P, pos, count)   VerticalScrollCount (±1 in R2023b)
%     resetView(P)            "Görünümü sıfırla": the default view of the drawing shown
%                             (nothing without one)
%     play(P), pause(P)       the motion played or paused ("Oynat" / "Duraklat"); play
%                             does nothing without a drawing
%     advance(P, dt)          the motion moved on by dt seconds at the speed chosen,
%                             while it plays (the timer's step; tests call it alone)

    properties (Constant)
        VIEW_GAIN = 0.4         % rotation, degrees per pixel of drag
        VIEW_ZOOM = 1.15        % zoom per wheel step, on the view angle
        VIEW_ZOOM_TIME = 0.1    % a wheel event this long after the last one, seconds,
                                % makes a whole step; a sooner one the part dt/0.1
        VIEW_ZOOM_RANGE = [0.1 3]   % view angle, times the fitted one
        VIEW_ELEVATION = 89     % largest elevation either way, degrees
        VIEW_DOUBLE_CLICK = [0.5 4] % a second left press within these seconds and pixels
                                % of a first one that dragged no farther: a double-click
        SPEEDS = [0.25 0.5 1 2 4]   % speeds of the motion (1: a turn in TURN_TIME)
        TURN_TIME = 2           % at 1x the input shaft turns once in this many seconds
        MOTION_RATE = 30        % frames a second of a playing motion
    end

    properties (SetAccess = private)
        ViewAxes                % uiaxes of the drawing
        ViewCaption             % the line of the design shown and its mass
        ViewHint                % the mouse actions, under the caption
        ViewResetButton         % "Görünümü sıfırla": the default view of the drawing
        PlayButton              % "Oynat" / "Duraklat": plays or pauses the motion
        SpeedDropDown           % the speed of the motion (SPEEDS)
        MotionNote              % the note under the line: slowed down, kinematics only
        Animator = []           % gbd.viz.Animator of the drawing shown, [] for none
        Playing = false         % the motion plays
        Timer = []              % the timer of the playing motion, [] when none runs
    end

    properties (Access = private)
        Overlay                 % transparent 2-D axes over the drawing holding its legend
        Legend = []             % the legend of the parts, [] without a drawing
        Labels = gobjects(1, 0) % the labels of the power flow, or the sentence without one
        Parts = []              % the parts and counts of the drawing
        Cam = []                % the camera of the drawing shown (fittedCamera), [] for none
        Drag = []               % the drag going on: mode, start pixel, camera at its
                                % start, world units per pixel; [] for none
        Busy = false            % a frame of a drag is being drawn
        WheelTime = -Inf        % time of the last wheel event over the view
        LastPress = []          % the last left press on the view: time, pixel and how
                                % far its drag went; [] after any other press
        Res = []                % the result shown, [] for none
        Stale = false           % its inputs changed after its run
        TickStart = []          % tic of the timer's start
        TickLast = 0            % seconds from it at the timer's last step
    end

    properties (Constant, Access = private)
        VIEW_MARGIN = 1.04      % room around the sphere of a fitted view
        VIEW_DISTANCE = 20      % the camera, sphere radii away
    end

    methods
        function P = ViewPage(parent, ctx)
            % The caption, the line of the mouse actions with the reset button, then a
            % borderless panel holding the axes and, over it in the same cell, the
            % transparent axes of its legend. Two quirks of R2023b set this layout: a
            % second 'fit' row above a uiaxes in one grid is drawn in the middle of the
            % axes, so the caption and the line share one grid in the 'fit' row; and a
            % zoomed or panned drawing paints over the whole grid of its axes, so the
            % axes sit in a panel, which keeps the drawing in its cell.
            P@gbd.tools.Page(parent, ctx, 'design.view');
            g = uigridlayout(parent, [2 1], 'RowHeight', {'fit', '1x'}, ...
                'Padding', [14 10 14 6], 'RowSpacing', 4, 'BackgroundColor', P.WHITE);
            head = place(uigridlayout(g, [3 4], 'RowHeight', {'fit', 'fit', 'fit'}, ...
                'ColumnWidth', {'1x', 'fit', 'fit', 'fit'}, 'Padding', [0 0 0 0], 'RowSpacing', 4, ...
                'ColumnSpacing', 10, 'BackgroundColor', P.WHITE), 1, 1);
            P.ViewCaption = place(uilabel(head, 'Text', '', 'WordWrap', 'on', 'FontSize', 12.5, ...
                'FontColor', P.MUTED), 1, [1 4]);
            P.ViewHint = place(uilabel(head, 'FontSize', 11.5, 'FontColor', P.FAINT, ...
                'WordWrap', 'on', 'Visible', 'off'), 2, 1);     % shown with a drawing
            bindText(P, P.ViewHint, 'Text', 'ui_view_hint');
            P.PlayButton = place(uibutton(head, 'Enable', 'off', ...
                'ButtonPushedFcn', @(~, ~) togglePlay(P)), 2, 2);
            bind(P, P.PlayButton, 'Text', @(lang) playText(P, lang));
            P.SpeedDropDown = place(uidropdown(head, 'Items', speedItems(P.SPEEDS, 'tr'), ...
                'ItemsData', P.SPEEDS, 'Value', 1), 2, 3);
            bind(P, P.SpeedDropDown, 'Items', @(lang) speedItems(P.SPEEDS, lang));
            bindText(P, P.SpeedDropDown, 'Tooltip', 'design_view_speed_tip');
            P.ViewResetButton = place(uibutton(head, 'Enable', 'off', ...
                'ButtonPushedFcn', @(~, ~) resetView(P)), 2, 4);
            bindText(P, P.ViewResetButton, 'Text', 'ui_view_reset');
            P.MotionNote = place(uilabel(head, 'FontSize', 11.5, 'FontColor', P.FAINT, ...
                'WordWrap', 'on', 'Visible', 'off'), 3, [1 4]);    % shown with a drawing
            bindText(P, P.MotionNote, 'Text', 'design_view_motion_note');
            panel = place(uipanel(g, 'BorderType', 'none', 'BackgroundColor', P.WHITE), 2, 1);
            cell = uigridlayout(panel, [1 1], 'Padding', [0 0 0 0], 'BackgroundColor', P.WHITE);
            P.ViewAxes = place(uiaxes(cell), 1, 1);
            P.Overlay = place(uiaxes(cell, 'Color', 'none', 'HitTest', 'off', ...
                'PickableParts', 'none'), 1, 1);
            for ax = [P.ViewAxes, P.Overlay]
                ax.Toolbar.Visible = 'off';
                disableDefaultInteractivity(ax);    % the page's own mouse control instead
                axis(ax, 'off');
            end
            render(P, [], false);
        end

        function render(P, res, stale)
            P.Res = res;
            P.Stale = stale;
            drawView(P, res);
            label(P);
        end

        function relabel(P)
            relabel@gbd.tools.Page(P);
            label(P);
        end

        function designChanged(P)
            % The result went stale (or came, or went): the caption follows.
            P.Stale = designStale(P.Ctx);
            label(P);
        end

        function shown(P, isShown)
            if ~isShown
                endDrag(P);
                pause(P);
            end
        end

        function play(P)
            % The motion plays, from where it stands; a timer steps it in a visible
            % window. Nothing without a drawing.
            if isempty(P.Animator)
                return
            end
            P.Playing = true;
            P.PlayButton.Text = playText(P, language(P.Ctx));
            fig = ancestor(P.Root, 'figure');
            if isempty(P.Timer) && strcmp(fig.Visible, 'on')
                P.TickStart = tic;
                P.TickLast = 0;
                P.Timer = timer('ExecutionMode', 'fixedRate', 'BusyMode', 'drop', ...
                    'Period', round(1000 / P.MOTION_RATE) / 1000, 'TimerFcn', @(~, ~) tick(P));
                start(P.Timer);
            end
        end

        function pause(P)
            % The motion stops where it stands; the timer goes.
            P.Playing = false;
            stopTimer(P);
            if isvalid(P.PlayButton)
                P.PlayButton.Text = playText(P, language(P.Ctx));
            end
        end

        function advance(P, dt)
            % The motion moved on by dt seconds while it plays: the input shaft turns by
            % 2 pi dt speed / TURN_TIME.
            if ~P.Playing || isempty(P.Animator)
                return
            end
            A = P.Animator;
            step(A, A.Theta + 2 * pi * P.SpeedDropDown.Value * dt / P.TURN_TIME);
        end

        function delete(P)
            stopTimer(P);
            delete(P.Animator);
        end

        function viewPress(P, pos, kind)
            % A button pressed at pos (figure pixels) with the SelectionType kind. Over
            % the view, its tool open and a drawing shown: 'normal' (left button) starts
            % a rotation, 'alt' (right button) and 'extend' (shift + left, middle button)
            % a pan, a double-click resets the view. R2023b gives 'open' only to a second
            % press on the very same pixel within 400 ms, so a second left press within
            % VIEW_DOUBLE_CLICK seconds and pixels of a first one whose drag went no
            % farther is a double-click too. Elsewhere nothing, so the other pages and
            % controls keep their mouse. A press ends a drag whose release never came.
            endDrag(P);
            last = P.LastPress;
            P.LastPress = [];
            if ~overView(P, pos)
                return
            end
            kind = char(kind);
            if strcmp(kind, 'normal')
                clock = P.Ctx.ViewClockFcn;
                t = clock();
                near = P.VIEW_DOUBLE_CLICK;
                if ~isempty(last) && t - last.time <= near(1) && norm(pos(1:2) - last.pos) <= near(2) ...
                        && last.travel <= near(2)
                    resetView(P);
                    return
                end
                P.LastPress = struct('time', t, 'pos', pos(1:2), 'travel', 0);
            elseif strcmp(kind, 'open')
                resetView(P);
                return
            end
            mode = 'pan';
            if strcmp(kind, 'normal')
                mode = 'rotate';
            end
            [~, scale] = viewPixel(P, pos);
            P.Drag = struct('mode', mode, 'start', pos(1:2), 'cam', P.Cam, 'scale', scale);
            fig = ancestor(P.Root, 'figure');
            fig.WindowButtonMotionFcn = @(f, ~) viewMove(P, f.CurrentPoint);
        end

        function viewMove(P, pos)
            % The pointer at pos during a drag (the figure passes its latest position):
            % the camera of the whole drag from its start to pos, then a frame. An event
            % that arrives while a frame is drawn is dropped, not queued: the next one,
            % or the release, carries the whole drag again. The frame may close the
            % window, and the page with it: then nothing is left to do.
            if isempty(P.Drag) || P.Busy
                return
            end
            P.Busy = true;
            try
                dragTo(P, pos);
                frame = P.Ctx.ViewFrameFcn;
                frame();
            catch err
                if isvalid(P)
                    P.Busy = false;
                end
                rethrow(err);
            end
            if isvalid(P)
                P.Busy = false;
            end
        end

        function viewRelease(P, pos)
            % The button released at pos: the drag ends there, drawn even when its last
            % motion event was dropped.
            if isempty(P.Drag)
                return
            end
            dragTo(P, pos);
            endDrag(P);
            frame = P.Ctx.ViewFrameFcn;
            frame();
        end

        function viewScroll(P, pos, count)
            % A wheel event at pos over the view. R2023b sends count = ±1 for every
            % browser wheel event, whatever its size, and merges the events that wait,
            % so the step follows the time since the last event, not a count of notches:
            % an event VIEW_ZOOM_TIME or more after the last one (a notch of a wheel
            % turned notch by notch) multiplies the view angle by VIEW_ZOOM^count, a
            % sooner one by the part dt/VIEW_ZOOM_TIME of that step, so a fast spin or a
            % touchpad zooms smoothly, at most about VIEW_ZOOM^10 a second. count < 0,
            % the wheel turned away from the user, zooms in; the angle stays within
            % VIEW_ZOOM_RANGE times the fitted one. It zooms toward the cursor: the
            % point under it keeps its pixel, the pan taking the shift. No event is
            % dropped; a drag going on goes on from here.
            if ~overView(P, pos) || count == 0
                return
            end
            clock = P.Ctx.ViewClockFcn;
            t = clock();
            share = min(max((t - P.WheelTime) / P.VIEW_ZOOM_TIME, 0), 1);
            P.WheelTime = t;
            c = P.Cam;
            angle = min(max(c.angle * P.VIEW_ZOOM ^ (count * share), P.VIEW_ZOOM_RANGE(1) * c.fit), ...
                P.VIEW_ZOOM_RANGE(2) * c.fit);
            ratio = tand(angle / 2) / tand(c.angle / 2);
            [offset, scale] = viewPixel(P, pos);
            c.pan = c.pan + offset * scale * (1 - ratio);
            c.angle = angle;
            P.Cam = c;
            if ~isempty(P.Drag)
                P.Drag.start = pos(1:2);
                P.Drag.cam = c;
                P.Drag.scale = scale * ratio;
            end
            applyCamera(P);
            frame = P.Ctx.ViewFrameFcn;
            frame();
        end

        function resetView(P)
            % "Görünümü sıfırla": the drawing shown from its default view, as fitted when
            % it was drawn (fittedCamera); nothing without a drawing.
            if isempty(P.Cam)
                return
            end
            endDrag(P);
            P.LastPress = [];
            c = P.Cam;
            c.az = c.home(1);
            c.el = c.home(2);
            c.angle = c.fit;
            c.pan = [0 0];
            P.Cam = c;
            applyCamera(P);
        end
    end

    methods (Access = private)
        function drawView(P, res)
            % The selected design of res drawn by the draw of its architecture
            % (gbd.arch.catalog), with a legend of its parts and the directions of the
            % power flow at the points the drawing gives, seen through its fitted camera
            % (fittedCamera), which the mouse then moves (viewPress). Every redraw starts
            % from automatic camera modes: without a design the axes is as a fresh one,
            % so its message stands in the middle whatever the last drawing's camera
            % was. The hint line and the reset button go with a drawing.
            ax = P.ViewAxes;
            delete(P.Animator);
            P.Animator = [];
            delete(P.Legend);
            P.Legend = [];
            cla(P.Overlay);
            P.Labels = gobjects(1, 0);
            P.Parts = [];
            endDrag(P);
            P.Cam = [];
            P.LastPress = [];
            P.WheelTime = -Inf;
            cla(ax);
            set(ax, 'CameraPositionMode', 'auto', 'CameraTargetMode', 'auto', ...
                'CameraUpVectorMode', 'auto', 'CameraViewAngleMode', 'auto');
            L = designOf(res);
            if isempty(L)
                set(ax, 'XLimMode', 'auto', 'YLimMode', 'auto', 'ZLimMode', 'auto', ...
                    'DataAspectRatioMode', 'auto', 'PlotBoxAspectRatioMode', 'auto');
                view(ax, 2);
                axis(ax, 'off');
                P.Labels = text(ax, 0.5, 0.5, '', 'Units', 'normalized', 'FontSize', 13, ...
                    'Color', P.FAINT, 'HorizontalAlignment', 'center');
            else
                a = gbd.arch.byCode(res.catalog, res.arch);
                p = a.draw(ax, L);                  % sets its own view and lights
                lights = lightsOf(ax);              % before the limits move its camera
                axis(ax, 'tight');
                P.Parts = struct('parts', {p.parts}, 'counts', p.counts);
                % the legend in the overlay: in the 3-D axes it is drawn again at every
                % change of the camera, a third of the cost of a frame of the example; it
                % takes no mouse (no menu, no item clicks), so a drag may start on it
                P.Legend = legend(P.Overlay, legendProxies(P.Overlay, p.h), ...
                    repmat({''}, 1, numel(p.h)), 'Location', 'northeast', 'FontSize', 11, 'Box', 'off');
                set(P.Legend, 'PickableParts', 'none', 'HitTest', 'off', 'ItemHitFcn', '', ...
                    'ContextMenu', []);
                gray = [0.35 0.38 0.44];
                P.Labels = [ ...
                    text(ax, p.input(1), p.input(2), p.input(3), '', 'HorizontalAlignment', 'center', ...
                        'VerticalAlignment', 'bottom', 'FontSize', 11, 'Color', gray), ...
                    text(ax, p.output(1), p.output(2), p.output(3), '', 'HorizontalAlignment', 'center', ...
                        'VerticalAlignment', 'top', 'FontSize', 11, 'Color', gray)];
                ax.DataAspectRatio = ax.DataAspectRatio;    % kept as drawn: the camera's space
                P.Cam = fittedCamera(P, lights);
                applyCamera(P);
                if isfield(p, 'motion') && ~isempty(p.motion)   % a drawing with no motion plays none
                    P.Animator = gbd.viz.Animator(ax, p.motion);
                end
            end
            if isempty(P.Animator)
                pause(P);
            end
            setIf(P.ViewResetButton, 'Enable', onOff(~isempty(P.Cam)));
            setIf(P.PlayButton, 'Enable', onOff(~isempty(P.Animator)));
            setIf(P.ViewHint, 'Visible', onOff(~isempty(P.Cam)));
            setIf(P.MotionNote, 'Visible', onOff(~isempty(P.Animator)));
        end

        function label(P)
            % Caption, legend and labels of the drawing of the result shown in the
            % language of the interface; no caption when it has no design or none is
            % drawn. The caption is the line of the design's description
            % (gbd.arch.catalog) and its mass, the stale mark before it while the
            % result is stale; the legend the text of each part drawn
            % (gbd.viz.partTexts).
            res = P.Res;
            lang = language(P.Ctx);
            T = gbd.ui.str(lang);
            L = designOf(res);
            if isempty(L) || isempty(P.Legend)
                setIf(P.ViewCaption, 'Text', '');
                if isempty(P.Legend) && ~isempty(P.Labels)
                    hint = T.ui_view_none;
                    if ~isempty(res)
                        hint = T.ui_view_failed;            % a run without a design
                    end
                    setIf(P.Labels(1), 'String', hint);
                end
                return
            end
            a = gbd.arch.byCode(res.catalog, res.arch);
            d = a.describe(L, lang);
            caption = sprintf(T.ui_view_caption, gbd.ui.prose(d.line, 'plain'), ...
                gbd.ui.fmt(gbd.arch.massOf(L), lang, 'Decimals', 2));
            color = P.MUTED;
            if P.Stale
                caption = [T.ui_stale_mark ' ' caption];
                color = P.AMBER;
            end
            setIf(P.ViewCaption, 'Text', caption);
            setIf(P.ViewCaption, 'FontColor', color);
            setIf(P.Legend, 'String', gbd.viz.partTexts(P.Parts, lang));
            setIf(P.Labels(1), 'String', T.fig_from_turbine);
            setIf(P.Labels(2), 'String', T.fig_to_propeller);
        end

        function c = fittedCamera(P, lights)
            % The default camera of the drawing just made, from the drawing alone. In
            % the camera's space (data units divided by the data aspect ratio), the
            % smallest sphere around every point drawn, the anchors of the labels
            % included (enclosingSphere), gives the centre the camera turns about and
            % looks at. The camera looks from the drawing's own view (its elevation
            % within ±VIEW_ELEVATION), VIEW_DISTANCE radii away, with the view angle at
            % which the sphere with VIEW_MARGIN room fills the smaller side of the axes
            % (an orthographic view angle spans that side, whatever the aspect). The
            % size of the axes plays no part, so a drawing made while its page is
            % hidden, or the axes not laid out, fits as one made in view; no part leaves
            % the view at any orientation. lights (lightsOf) are the drawing's lights
            % where they stand to its own camera; applyCamera keeps them there, so they
            % move with the camera.
            ax = P.ViewAxes;
            dar = ax.DataAspectRatio;
            [centre, r] = enclosingSphere(drawnPoints(ax) ./ dar);
            if ~(r > 0)
                r = 1;
            end
            v = ax.View;
            home = [v(1), min(max(v(2), -P.VIEW_ELEVATION), P.VIEW_ELEVATION)];
            fit = 2 * atand(P.VIEW_MARGIN / P.VIEW_DISTANCE);
            c = struct('centre', centre, 'dar', dar, 'dist', P.VIEW_DISTANCE * r, 'fit', fit, ...
                'home', home, 'az', home(1), 'el', home(2), 'angle', fit, 'pan', [0 0], ...
                'lights', lights);
        end

        function applyCamera(P)
            % The camera of Cam on the axes: its target the drawing's centre moved by the
            % pan (along the right and the up of the screen), the camera dist away from
            % it along the view (az, el), z up; all in the camera's space (data units
            % divided by the data aspect ratio). Each light keeps where it stands to the
            % camera: the headlight at the camera, as in CAD viewers, so a turned
            % drawing is lit as at rest.
            c = P.Cam;
            [back, right, up] = viewBasis(c.az, c.el);
            target = c.centre + c.pan(1) * right + c.pan(2) * up;
            set(P.ViewAxes, 'CameraTarget', target .* c.dar, ...
                'CameraPosition', (target + c.dist * back) .* c.dar, ...
                'CameraUpVector', [0 0 1], 'CameraViewAngle', c.angle);
            for k = 1:numel(c.lights)
                q = c.lights(k).q;
                w = q(1) * right + q(2) * up + q(3) * back;
                if c.lights(k).local
                    w = target + c.dist * w;
                end
                c.lights(k).h.Position = w .* c.dar;
            end
        end

        function dragTo(P, pos)
            % The camera of the drag going on with the pointer at pos: the camera at its
            % start turned (rotate) by VIEW_GAIN degrees per pixel of the way from the
            % start, or moved in the view plane (pan) so that the drawing follows the
            % pointer; the view angle as it is. At ±VIEW_ELEVATION the elevation stops
            % and the drag goes on from there, so the way back turns the view at once.
            % A rotation notes how far it went from its press (a double-click's first
            % press may not drag).
            d = P.Drag;
            c = P.Cam;
            way = pos(1:2) - d.start;
            if strcmp(d.mode, 'rotate')
                c.az = d.cam.az - P.VIEW_GAIN * way(1);
                c.el = d.cam.el - P.VIEW_GAIN * way(2);
                if abs(c.el) > P.VIEW_ELEVATION
                    c.el = sign(c.el) * P.VIEW_ELEVATION;
                    P.Drag.cam.el = c.el;
                    P.Drag.start(2) = pos(2);
                end
                if ~isempty(P.LastPress)
                    P.LastPress.travel = max(P.LastPress.travel, norm(pos(1:2) - P.LastPress.pos));
                end
            else
                c.pan = d.cam.pan - d.scale * way;
            end
            P.Cam = c;
            applyCamera(P);
        end

        function togglePlay(P)
            % "Oynat" / "Duraklat" pressed.
            if P.Playing
                pause(P);
            else
                play(P);
            end
        end

        function tick(P)
            % A step of the timer: the motion moved on by the time since the last step
            % (at most 0.2 s, so a stalled window does not jump), then a frame. An error
            % stops the motion and is reported.
            if ~isvalid(P) || ~P.Playing
                return
            end
            try
                t = toc(P.TickStart);
                dt = min(t - P.TickLast, 0.2);
                P.TickLast = t;
                advance(P, dt);
                frame = P.Ctx.ViewFrameFcn;
                frame();
            catch err
                if isvalid(P)
                    pause(P);
                    reportError(P.Ctx, err);
                end
            end
        end

        function stopTimer(P)
            % The timer of the motion stopped and deleted.
            t = P.Timer;
            P.Timer = [];
            if ~isempty(t) && isvalid(t)
                stop(t);
                delete(t);
            end
        end

        function s = playText(P, lang)
            % The text of the play button: what a press does.
            if P.Playing
                s = gbd.ui.str('design_view_pause', lang);
            else
                s = gbd.ui.str('design_view_play', lang);
            end
        end

        function endDrag(P)
            % No drag: the figure no longer calls the motion handler.
            P.Drag = [];
            fig = ancestor(P.Root, 'figure');
            if ~isempty(fig) && isvalid(fig) && ~isempty(fig.WindowButtonMotionFcn)
                fig.WindowButtonMotionFcn = '';
            end
        end

        function tf = overView(P, pos)
            % pos (figure pixels) lies over the view, its tool open and a drawing shown.
            tf = ~isempty(P.Cam) && strcmp(currentTool(P.Ctx), P.Id);
            if tf
                p = getpixelposition(P.ViewAxes, true);
                tf = all(pos(1:2) >= p(1:2) & pos(1:2) <= p(1:2) + p(3:4));
            end
        end

        function [offset, scale] = viewPixel(P, pos)
            % The offset of pos (figure pixels) from the centre of the camera's viewport
            % (the axes' InnerPosition), in pixels, and the world units per pixel of the
            % camera now (its view angle spans the smaller side of the viewport).
            ax = P.ViewAxes;
            box = getpixelposition(ax, true);
            inner = ax.InnerPosition;
            outer = ax.Position;
            offset = pos(1:2) - (box(1:2) + inner(1:2) - outer(1:2) + inner(3:4) / 2);
            c = P.Cam;
            scale = 2 * c.dist * tand(c.angle / 2) / min(inner(3:4));
        end
    end

    methods
        function B = document(P)
            % The report of the 3-D view.
            B = [];
            if isempty(exportWhy(P))
                B = gbd.report.pages.view(designResult(P.Ctx));
            end
        end

        function D = datasets(P)
            % Its numbers.
            D = [];
            if isempty(exportWhy(P))
                [~, D] = gbd.report.pages.view(designResult(P.Ctx));
            end
        end

        function id = exportWhy(P)
            % Why there is nothing to write now; '' when there is.
            id = designWhy(P, true);
        end
    end
end

% ================================================================ local functions

function L = designOf(res)
% The selected design of a run result; [] for none (no result, or a failed run).
L = [];
if ~isempty(res) && ~isempty(res.R) && isfield(res.R, 'best')
    L = res.R.best;
end
end

function P = drawnPoints(ax)
% Every point drawn in ax (n x 3, data units): the vertices of its surfaces, patches and
% lines and the anchors of its texts placed in data units; none with a NaN.
P = zeros(0, 3);
for h = reshape(findobj(ax, 'Type', 'surface'), 1, [])
    [x, y, z] = deal(h.XData, h.YData, h.ZData);
    if isvector(x) && ~isequal(size(x), size(z))
        [x, y] = meshgrid(x, y);
    end
    P = [P; x(:), y(:), z(:)]; %#ok<AGROW>
end
for h = reshape(findobj(ax, 'Type', 'patch'), 1, [])
    V = h.Vertices;
    V(:, end + 1:3) = 0;
    P = [P; V]; %#ok<AGROW>
end
for h = reshape(findobj(ax, 'Type', 'line'), 1, [])
    z = h.ZData;
    if isempty(z)
        z = zeros(size(h.XData));
    end
    P = [P; h.XData(:), h.YData(:), z(:)]; %#ok<AGROW>
end
for h = reshape(findobj(ax, 'Type', 'text'), 1, [])
    if strcmp(h.Units, 'data')
        q = h.Position;
        q(end + 1:3) = 0;
        P = [P; q]; %#ok<AGROW>
    end
end
P = P(all(isfinite(P), 2), :);
end

function [back, right, up] = viewBasis(az, el)
% Unit vectors of the view (az, el) of MATLAB (view) in the camera's space: from the
% target toward the camera, and the right and the up of the screen.
back = [sind(az) * cosd(el), -cosd(az) * cosd(el), sind(el)];
right = [cosd(az), sind(az), 0];
up = cross(right, -back);
end

function [c, r] = enclosingSphere(P)
% The smallest sphere around the points P (n x 3): its centre c and radius r. The search
% (fminsearch from the middle of their box, run again from where it stopped) looks at the
% vertices of their convex hull only, or at all points when no hull can be made; r is
% then the largest distance from c to any point, so the sphere holds every point
% whatever the search reached.
c = [0 0 0];
r = 0;
if isempty(P)
    return
end
c = (min(P, [], 1) + max(P, [], 1)) / 2;
H = P;
try
    H = P(unique(convhulln(P)), :);
catch                                       % flat, or too few points: all of them
end
far = @(x) max(sum((H - x) .^ 2, 2));
s = sqrt(far(c));
if s > 0
    opts = optimset('Display', 'off', 'TolX', 1e-7 * s, 'TolFun', 1e-10 * s ^ 2, ...
        'MaxFunEvals', 4000, 'MaxIter', 4000);
    for pass = 1:3
        c = fminsearch(far, c, opts);
    end
end
r = sqrt(max(sum((P - c) .^ 2, 2)));
end

function L = lightsOf(ax)
% The lights of ax where they stand to its camera, in the camera's space (data units
% divided by the data aspect ratio): for each its handle, whether it is local, and q, its
% offset from the camera's target along the right, the up and the back of the screen in
% units of the camera's distance (a local light; the headlight is [0 0 1]), or its
% direction along them (a light at infinity).
dar = ax.DataAspectRatio;
target = ax.CameraTarget ./ dar;
dist = norm(ax.CameraPosition ./ dar - target);
v = ax.View;
[back, right, up] = viewBasis(v(1), v(2));
L = struct('h', {}, 'local', {}, 'q', {});
for h = reshape(findobj(ax, 'Type', 'light'), 1, [])
    w = h.Position ./ dar;
    local = strcmp(h.Style, 'local');
    if local
        w = (w - target) / dist;
    else
        w = w / norm(w);
    end
    L(end + 1) = struct('h', h, 'local', local, 'q', [w * right.', w * up.', w * back.']); %#ok<AGROW>
end
end

function h = legendProxies(ax, parts)
% Copies of the objects parts in ax, without data: a legend of them shows the parts as
% they are drawn, and is not drawn again when the camera of the parts' axes moves.
h = gobjects(size(parts));
for k = 1:numel(parts)
    h(k) = copyobj(parts(k), ax);
    switch h(k).Type
        case 'patch'
            set(h(k), 'Faces', [], 'Vertices', []);
        case 'surface'
            set(h(k), 'XData', nan(2), 'YData', nan(2), 'ZData', nan(2), 'CData', nan(2));
        otherwise
            set(h(k), 'XData', NaN, 'YData', NaN, 'ZData', NaN);
    end
    h(k).Tag = '';
end
end

function c = speedItems(speeds, lang)
% The items of the speed list: each speed in the number format of lang, then '×'.
c = arrayfun(@(v) [gbd.ui.fmt(v, lang) '×'], speeds, 'UniformOutput', false);
end

function h = place(h, row, column)
h.Layout.Row = row;
h.Layout.Column = column;
end

function setIf(h, prop, value)
% Sets a property only when it changes (fewer redraws); an on/off state compares as text.
current = h.(prop);
if isa(current, 'matlab.lang.OnOffSwitchState')
    current = char(current);
end
if ~isequal(current, value)
    h.(prop) = value;
end
end

function s = onOff(tf)
if tf
    s = 'on';
else
    s = 'off';
end
end
