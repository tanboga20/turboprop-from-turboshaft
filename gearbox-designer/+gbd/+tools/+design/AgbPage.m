classdef AgbPage < gbd.tools.Page
%AGBPAGE The page of the tool Accessory gearbox (Aksesuar dişli kutusu), design.agb.
%   P = gbd.tools.design.AgbPage(parent, ctx) is the page of design.agb in parent, the panel the
%   shell gives it, with ctx the shell (or a stand-in).
%
%   From the top: what the box is; the choices (the shaft that drives it, how the engine turns,
%   the room there is, a longer search) and the button that calculates; whether it can run and
%   whether the result shown is outdated; the result in one line, with the reason and the next
%   step where it is not sufficient; how large the box is, what a flatter one costs, and what
%   became of the mass the reducer held for its accessories; the box from the front and cut open; the checks; tables of the
%   accessories with their pads and necks, of the gears, of the shafts and of the shafts that were
%   tried; what it does to the reducer; the warnings; the calculation steps, one under the
%   other, each opened with a click.
%
%   The calculation (gbd.agb.run) takes the design of the context, which it does not change, and the
%   list of the page Accessories (gbd.agb.listOf). It shows a progress dialog in a visible window,
%   which can stop it; the result before then stays. The result is kept in the context for the
%   session (setToolResult) and, where the shell offers it, beside the design (setAccessoryGearbox),
%   so that the torsion calculation sees it. The choices are the tool's inputs of the context
%   (setToolInputs): takeoff, rotation, tunnel_mm, R_max_mm, longer.
%
%   Besides the methods of gbd.tools.Page:
%     calculate(P)        the calculation, as the button does it
%     choose(P, S)        the choices, a struct with some of their fields, as a user enters them
%     setInputs(P, S)     the inputs of a project (the defaults for [])
%     B = result(P)       the result shown, [] before one

    properties (SetAccess = private)
        TakeoffDrop
        RotationDrop
        TunnelField
        RadiusField
        LongerBox
        RunButton
        AgainButton             % the reducer again with the room of this box (gbd.agb.again)
        RemoveButton            % the design without the box
        SizeButton              % the page that sizes the housing, where the reducer calculated again has lost its walls
        StateLabel              % why it cannot run, or that the result is outdated
        Headline
        Message
        Facts                   % the size of the box, its price in mass, the old allowance
        FrontAxes
        SectionAxes
        Tables                  % struct of gbd.tools.TextTable: checks, accessories, gears, shafts, tried
        ReducerLabel
        Warnings                % gbd.tools.WarningTable
        Steps                   % gbd.tools.HtmlPart
        Dialog = []
    end

    properties (Hidden)
        RunFcn = @gbd.agb.run   % what calculates (tests replace it)
        StopFcn = @() false     % stops the calculation besides the dialog (tests replace it)
    end

    properties (Access = private)
        B = []                  % the result shown
        Of = ''                 % the key of the design and the list it belongs to
        Busy = false
        Grid
        Parts                   % the components below the message, shown with a result
        Open = []               % whether they are shown now
    end

    properties (Constant, Access = private)
        BG = [0.957 0.965 0.976]
        ROTATIONS = {'', 'cw', 'ccw'}
        FIRST = 8                           % the first grid row that needs a result
        WAYS = 6                            % the row of the two buttons below the message
    end

    methods
        function P = AgbPage(parent, ctx)
            P@gbd.tools.Page(parent, ctx, 'design.agb');
            build(P);
            setInputs(P, toolInputs(ctx, P.Id));
        end

        function relabel(P)
            relabel@gbd.tools.Page(P);
            showChoices(P);
            showState(P);
            showResult(P);
        end

        function designChanged(P)
            showChoices(P);
            showState(P);
            if ~isempty(P.B) && strcmp(P.Of, keyNow(P))     % the same design calculated again
                attach(P);
            end
        end

        function shown(P, isShown)
            if isShown
                designChanged(P);
            end
        end

        function setInputs(P, S)
            full = struct('takeoff', 'auto', 'rotation', '', 'tunnel_mm', NaN, 'R_max_mm', NaN, 'longer', false);
            if isstruct(S)
                for f = reshape(intersect(fieldnames(S), fieldnames(full)), 1, [])
                    if ~isempty(S.(f{1}))
                        full.(f{1}) = S.(f{1});
                    end
                end
            end
            P.TakeoffDrop.UserData = char(full.takeoff);
            P.RotationDrop.UserData = char(full.rotation);
            P.TunnelField.UserData = double(full.tunnel_mm);
            P.RadiusField.UserData = double(full.R_max_mm);
            P.LongerBox.Value = logical(full.longer);
            kept = toolResult(P.Ctx, P.Id);
            if isstruct(kept) && isfield(kept, 'B')
                [P.B, P.Of] = deal(kept.B, kept.of);
            else
                [P.B, P.Of] = deal([], '');
            end
            showChoices(P);
            showState(P);
            showResult(P);
        end

        function choose(P, S)
            now = choices(P);
            for f = reshape(fieldnames(S), 1, [])
                now.(f{1}) = S.(f{1});
            end
            setToolInputs(P.Ctx, P.Id, now);
            P.TakeoffDrop.UserData = now.takeoff;
            P.RotationDrop.UserData = now.rotation;
            P.TunnelField.UserData = now.tunnel_mm;
            P.RadiusField.UserData = now.R_max_mm;
            P.LongerBox.Value = logical(now.longer);
            showChoices(P);
            showState(P);
        end

        function b = result(P)
            b = P.B;
        end

        function calculate(P)
            if P.Busy || strcmp(char(P.RunButton.Enable), 'off')
                return
            end
            work(P, @() deal(boxOf(P, designResult(P.Ctx)), ''));
        end

        function calculateAgain(P)
            % The reducer with the room of the box shown, then the box again (gbd.agb.again).
            if P.Busy || ~strcmp(char(P.AgainButton.Visible), 'on')
                return
            end
            work(P, @() bothAgain(P));
        end

        function [b, key] = bothAgain(P)
            % The box after the two were calculated again. Where the reducer has no design with the
            % distance of the box, or its run was stopped, the distance before comes back: key says so.
            key = '';
            from = designResult(P.Ctx);
            [~, b, W] = gbd.agb.again(from, P.B, @(mm, source) reducerWith(P, mm, source), @(res) boxOf(P, res));
            if W.found || ~isvalid(P)
                return
            end
            key = 'agbpage_status_no_design';
            if W.rounds > 0
                back = {W.mm(2), W.source};
            else
                back = {from.params.overhang_mm, from.sources.overhang_mm};
            end
            enterInputs(P.Ctx, struct('overhang_mm', back{1}), back{2});
            now = designResult(P.Ctx);
            if isempty(now) || ~now.ok              % the run without a design is shown
                compute(P.Ctx);
            end
        end

        function res = reducerWith(P, mm, source)
            % The design of the shell with the distance mm from the bearing to the propeller, []
            % when it finds none or the run was stopped.
            closeDialog(P);                         % the run of the reducer shows its own
            enterInputs(P.Ctx, struct('overhang_mm', mm), source);
            compute(P.Ctx);
            res = designResult(P.Ctx);
            if ~isvalid(P) || isempty(res) || ~res.ok || designStale(P.Ctx)
                res = [];
            end
        end

        function b = boxOf(P, res)
            % The accessory gearbox of the design res with the list and the choices of the page.
            if isempty(P.Dialog)
                P.Dialog = progressDialog(P);
            end
            setStatus(P.Ctx, gbd.ui.str('agbpage_status_running', language(P.Ctx)), 'info');
            drawnow;
            b = P.RunFcn(res, gbd.agb.list(listNow(P, res), res), options(P));
        end

        function remove(P)
            % The design without the box, and without the distance the box gave.
            if P.Busy
                return
            end
            [P.B, P.Of] = deal([], '');
            setToolResult(P.Ctx, P.Id, []);
            if ismethod(P.Ctx, 'setAccessoryGearbox')
                setAccessoryGearbox(P.Ctx, []);
            end
            setStatus(P.Ctx, gbd.ui.str('agbpage_status_removed', language(P.Ctx)), 'info');
            showState(P);
            showResult(P);
        end

        function work(P, job)
            % Runs job, [b, key] = job(), and shows the box b; key is the status text where it is
            % not that of the box.
            P.Busy = true;
            showState(P);
            lang = language(P.Ctx);
            tone = 'info';
            key = 'agbpage_status_done';
            try
                [b, told] = job();
                if ~isvalid(P)                      % the window was closed meanwhile
                    return
                end
                [P.B, P.Of] = deal(b, keyNow(P));
                setToolResult(P.Ctx, P.Id, struct('B', b, 'of', P.Of));
                attach(P);
                if ~isempty(told)
                    [key, tone] = deal(told, 'error');
                elseif ~b.ok
                    key = 'agbpage_status_not_ok';
                    tone = 'error';
                end
            catch err
                if ~isvalid(P)
                    return
                end
                if strcmp(err.identifier, 'gbd:agb:cancelled')
                    key = 'agbpage_status_cancelled';
                else
                    reportError(P.Ctx, err);
                    key = '';
                end
            end
            closeDialog(P);
            P.Busy = false;
            if ~isempty(key)
                setStatus(P.Ctx, gbd.ui.str(key, lang), tone);
            end
            showState(P);
            try
                showResult(P);
            catch err
                reportError(P.Ctx, err);
            end
        end

        function delete(P)
            closeDialog(P);
        end
    end

    methods (Access = private)
        function build(P)
            g = uigridlayout(P.Root, [26 1], 'RowHeight', [repmat({'fit'}, 1, 25), {10}], ...
                'Padding', [14 12 14 14], 'RowSpacing', 8, 'BackgroundColor', P.BG, 'Scrollable', 'on');
            P.Grid = g;
            h = uilabel(g, 'WordWrap', 'on', 'FontSize', 12.5, 'FontColor', P.MUTED);
            bindText(P, h, 'Text', 'agbpage_intro');

            % the button in a row of its own, so that a window of 1024 pixels shows it as well
            r = uigridlayout(g, [3 5], 'RowHeight', {28, 28, 30}, 'ColumnWidth', {'fit', 210, 'fit', 170, '1x'}, ...
                'Padding', [0 2 0 2], 'ColumnSpacing', 10, 'RowSpacing', 6, 'BackgroundColor', P.BG);
            label(P, r, 'agbpage_takeoff');
            P.TakeoffDrop = uidropdown(r, 'UserData', 'auto', 'ValueChangedFcn', ...
                @(h, ~) choose(P, struct('takeoff', h.Value)));
            bindText(P, P.TakeoffDrop, 'Tooltip', 'agbpage_takeoff_tip');
            label(P, r, 'agbpage_rotation');
            P.RotationDrop = uidropdown(r, 'UserData', '', 'ValueChangedFcn', ...
                @(h, ~) choose(P, struct('rotation', erase(h.Value, 'none'))));
            bindText(P, P.RotationDrop, 'Tooltip', 'agbpage_rotation_tip');
            P.LongerBox = uicheckbox(r, 'FontColor', P.INK, 'ValueChangedFcn', ...
                @(h, ~) choose(P, struct('longer', h.Value)));
            bindText(P, P.LongerBox, 'Text', 'agbpage_longer');
            [P.LongerBox.Layout.Row, P.LongerBox.Layout.Column] = deal(3, [3 5]);
            bindText(P, P.LongerBox, 'Tooltip', 'agbpage_longer_tip');
            P.RunButton = uibutton(r, 'FontWeight', 'bold', 'BackgroundColor', P.BLUE, 'FontColor', P.WHITE, ...
                'ButtonPushedFcn', @(~, ~) calculate(P));
            [P.RunButton.Layout.Row, P.RunButton.Layout.Column] = deal(3, [1 2]);
            bindText(P, P.RunButton, 'Text', 'agbpage_run');
            label(P, r, 'agbpage_tunnel', 2, 1);
            P.TunnelField = uieditfield(r, 'UserData', NaN, 'ValueChangedFcn', @(h, ~) entered(P, h, 'tunnel_mm'));
            [P.TunnelField.Layout.Row, P.TunnelField.Layout.Column] = deal(2, 2);
            bindText(P, P.TunnelField, 'Tooltip', 'agbpage_tunnel_tip');
            label(P, r, 'agbpage_radius', 2, 3);
            P.RadiusField = uieditfield(r, 'UserData', NaN, 'ValueChangedFcn', @(h, ~) entered(P, h, 'R_max_mm'));
            [P.RadiusField.Layout.Row, P.RadiusField.Layout.Column] = deal(2, 4);
            bindText(P, P.RadiusField, 'Tooltip', 'agbpage_radius_tip');

            P.StateLabel = uilabel(g, 'WordWrap', 'on', 'FontColor', P.AMBER, 'Text', '');
            P.Headline = uilabel(g, 'WordWrap', 'on', 'FontSize', 17, 'FontWeight', 'bold', 'FontColor', P.INK, 'Text', '');
            P.Message = uilabel(g, 'WordWrap', 'on', 'FontColor', P.RED, 'Text', '');
            r = uigridlayout(g, [1 4], 'RowHeight', {28}, 'ColumnWidth', {0, 0, 0, '1x'}, 'Padding', [0 0 0 0], ...
                'ColumnSpacing', 10, 'BackgroundColor', P.BG);
            P.AgainButton = uibutton(r, 'FontWeight', 'bold', 'BackgroundColor', P.BLUE, 'FontColor', P.WHITE, ...
                'Visible', 'off', 'ButtonPushedFcn', @(~, ~) calculateAgain(P));
            bindText(P, P.AgainButton, 'Text', 'agbpage_again');
            bindText(P, P.AgainButton, 'Tooltip', 'agbpage_again_tip');
            P.RemoveButton = uibutton(r, 'Visible', 'off', 'ButtonPushedFcn', @(~, ~) remove(P));
            bindText(P, P.RemoveButton, 'Text', 'agbpage_remove');
            bindText(P, P.RemoveButton, 'Tooltip', 'agbpage_remove_tip');
            P.SizeButton = uibutton(r, 'Visible', 'off', 'ButtonPushedFcn', @(~, ~) openTool(P.Ctx, 'cad.mounts'));
            bindText(P, P.SizeButton, 'Text', 'ladder_compute');
            bindText(P, P.SizeButton, 'Tooltip', 'agbpage_walls_tip');
            P.Facts = uilabel(g, 'WordWrap', 'on', 'FontColor', P.INK, 'VerticalAlignment', 'top', 'Text', '');
            holder = uigridlayout(g, [1 2], 'ColumnWidth', {'1.25x', '1x'}, 'Padding', [0 0 0 0], 'BackgroundColor', P.WHITE);
            P.FrontAxes = plain(uiaxes(holder));
            P.SectionAxes = plain(uiaxes(holder));
            h = uilabel(g, 'WordWrap', 'on', 'FontColor', P.MUTED);
            bindText(P, h, 'Text', 'agbpage_drawing');
            heading(P, g, 'checks');
            P.Tables.checks = gbd.tools.TextTable(g, {'main', 'state', 'text'});
            heading(P, g, 'accessories');
            P.Tables.accessories = gbd.tools.TextTable(g, {'main', 'number', 'number', 'number', 'text', 'number', 'text', 'text'});
            heading(P, g, 'gears');
            P.Tables.gears = gbd.tools.TextTable(g, {'main', 'text', 'number', 'number', 'number', 'number', 'number'});
            heading(P, g, 'shafts');
            P.Tables.shafts = gbd.tools.TextTable(g, {'main', 'number', 'number', 'number', 'text', 'number'});
            heading(P, g, 'tried');
            P.Tables.tried = gbd.tools.TextTable(g, {'main', 'number', 'text'});
            heading(P, g, 'reducer');
            P.ReducerLabel = uilabel(g, 'WordWrap', 'on', 'FontColor', P.INK, 'VerticalAlignment', 'top', 'Text', '');
            heading(P, g, 'warnings');
            P.Warnings = gbd.tools.WarningTable(g, @(id) openTool(P.Ctx, 'design.accessories'));
            heading(P, g, 'steps');
            P.Steps = gbd.tools.HtmlPart(g);
            P.Parts = g.Children(P.FIRST:end);
        end

        function label(P, r, key, row, column)
            h = uilabel(r, 'FontColor', P.INK);
            if nargin > 3
                [h.Layout.Row, h.Layout.Column] = deal(row, column);
            end
            bindText(P, h, 'Text', key);
        end

        function heading(P, g, key)
            h = uilabel(g, 'FontSize', 14, 'FontWeight', 'bold', 'FontColor', P.INK);
            bindText(P, h, 'Text', ['agbpage_head_' key]);
        end

        % ------------------------------------------------------------ the choices

        function S = choices(P)
            S = struct('takeoff', P.TakeoffDrop.UserData, 'rotation', P.RotationDrop.UserData, ...
                'tunnel_mm', P.TunnelField.UserData, 'R_max_mm', P.RadiusField.UserData, 'longer', double(P.LongerBox.Value));
        end

        function entered(P, h, name)
            % A length typed in a field; empty for none.
            lang = language(P.Ctx);
            x = NaN;
            if ~isempty(strtrim(h.Value))
                x = gbd.ui.parseNum(h.Value, lang);
                if ~isscalar(x) || ~(x > 0)
                    setStatus(P.Ctx, sprintf(gbd.ui.str('ui_bad_number', lang), h.Value), 'error');
                    showChoices(P);
                    return
                end
            end
            choose(P, struct(name, x));
        end

        function showChoices(P)
            lang = language(P.Ctx);
            [ids, names] = deal({'auto'}, {gbd.ui.str('agbpage_takeoff_auto', lang)});
            for id = takeoffs(designResult(P.Ctx))
                ids{end + 1} = id{1}; %#ok<AGROW>
                names{end + 1} = gbd.ui.str(['agb_t_' id{1}], lang); %#ok<AGROW>
            end
            if ~any(strcmp(ids, P.TakeoffDrop.UserData))
                P.TakeoffDrop.UserData = 'auto';    % another arrangement has other shafts
            end
            [P.TakeoffDrop.Items, P.TakeoffDrop.ItemsData] = deal(names, ids);
            P.TakeoffDrop.Value = P.TakeoffDrop.UserData;
            P.RotationDrop.Items = cellfun(@(r) gbd.ui.str(['agbpage_rotation_' r], lang), {'none', 'cw', 'ccw'}, ...
                'UniformOutput', false);
            P.RotationDrop.ItemsData = {'none', 'cw', 'ccw'};
            P.RotationDrop.Value = P.RotationDrop.ItemsData{strcmp(P.ROTATIONS, P.RotationDrop.UserData)};
            for h = [P.TunnelField, P.RadiusField]
                h.Value = '';
                if ~isnan(h.UserData)
                    h.Value = gbd.ui.fmt(h.UserData, lang);
                end
            end
        end

        function o = options(P)
            S = choices(P);
            o = struct('takeoff', S.takeoff, 'rotation', S.rotation, 'Progress', @(k, K, what) onProgress(P, k, K, what));
            if ~isnan(S.tunnel_mm)
                o.tunnel_mm = S.tunnel_mm;
            end
            if ~isnan(S.R_max_mm)
                o.R_max_mm = S.R_max_mm;
            end
            if S.longer
                [o.beam, o.quick, o.careful] = deal(40, 120, 20);
            end
        end

        function t = listNow(P, res)
            engine = '';
            if ~isempty(res) && isfield(res.params, 'engine_id')
                engine = char(string(res.params.engine_id));
            end
            t = gbd.agb.listOf(toolInputs(P.Ctx, 'design.accessories'), engine);
        end

        function key = keyNow(P)
            % What the result belongs to: the design, the list and the choices.
            res = designResult(P.Ctx);
            key = '';
            if ~isempty(res)
                S = choices(P);
                S.list = table2struct(listNow(P, res));
                S.mass = 0;
                S.design = 0;
                if res.ok
                    [S.mass, S.design] = deal(gbd.arch.massOf(res.R.best), res.R.best.key);
                end
                key = [res.arch jsonencode(S)];
            end
        end

        function attach(P)
            % The box beside the design of the shell, for the tools that read it there.
            if ismethod(P.Ctx, 'setAccessoryGearbox')
                setAccessoryGearbox(P.Ctx, P.B);
            end
        end

        function showState(P)
            lang = language(P.Ctx);
            res = designResult(P.Ctx);
            ready = false;
            color = P.AMBER;
            s = '';
            if isempty(res) || ~res.ok
                s = gbd.ui.str('agbpage_state_none', lang);
            elseif designStale(P.Ctx)
                s = gbd.ui.str('agbpage_state_stale', lang);
            else
                ready = true;
                if isempty(P.B)
                    s = gbd.ui.str('agbpage_state_ready', lang);
                    color = P.MUTED;
                elseif ~strcmp(P.Of, keyNow(P))
                    s = gbd.ui.str('agbpage_state_outdated', lang);
                end
            end
            P.StateLabel.Text = s;
            P.StateLabel.FontColor = color;
            P.RunButton.Enable = matlab.lang.OnOffSwitchState(ready && ~P.Busy);
            showWays(P, res, ready);
        end

        function showWays(P, res, ready)
            % The buttons below the message, each only where it has something to do.
            b = P.B;
            boxed = ~isempty(b) && b.found;
            again = ready && boxed && ~b.ok && strcmp(P.Of, keyNow(P)) && ~isempty(b.coupling) ...
                && strcmp(b.coupling.next_why, 'overhang');
            held = ~isempty(res) && gbd.agb.heldByBox(res);
            show = matlab.lang.OnOffSwitchState([again, boxed || held, wallsGone(P)]);
            P.AgainButton.Visible = show(1);
            P.RemoveButton.Visible = show(2);
            P.SizeButton.Visible = show(3);
            P.AgainButton.Enable = matlab.lang.OnOffSwitchState(~P.Busy);
            P.RemoveButton.Enable = P.AgainButton.Enable;
            P.SizeButton.Enable = P.AgainButton.Enable;
            width = {0, 0, 0, '1x'};
            width(show == 'on') = {'fit'};
            P.AgainButton.Parent.ColumnWidth = width;
            P.Grid.RowHeight{P.WAYS} = 28 * any(show == 'on');
        end

        function tf = wallsGone(P)
            % Whether the housing was sized before the reducer was calculated again for the box, and is not now.
            res = designResult(P.Ctx);
            tf = ~isempty(P.B) && isfield(P.B, 'again') && isfield(P.B.again, 'walls') && P.B.again.walls ...
                && ~isempty(res) && res.ok && strcmp(P.Of, keyNow(P)) ...
                && ~(isfield(res, 'detail') && isfield(res.detail, 'walls') && ~isempty(res.detail.walls));
        end

        % ------------------------------------------------------------ the calculation

        function dlg = progressDialog(P)
            dlg = [];
            fig = ancestor(P.Root, 'figure');
            if strcmp(fig.Visible, 'on')
                lang = language(P.Ctx);
                dlg = uiprogressdlg(fig, 'Title', gbd.ui.str('agbpage_progress_title', lang), 'Message', ...
                    gbd.ui.str('agbpage_status_running', lang), 'Cancelable', 'on', 'CancelText', gbd.ui.str('agbpage_cancel', lang));
            end
        end

        function closeDialog(P)
            if ~isempty(P.Dialog) && isvalid(P.Dialog)
                close(P.Dialog);
            end
            P.Dialog = [];
        end

        function onProgress(P, k, K, what)
            % Before each plan is placed: the dialog, and an end to it when the user asks.
            if mod(k, 4) == 0
                drawnow limitrate
            end
            if ~isvalid(P) || P.StopFcn() || (~isempty(P.Dialog) && (~isvalid(P.Dialog) || P.Dialog.CancelRequested))
                error('gbd:agb:cancelled', 'stopped by the user');
            end
            if ~isempty(P.Dialog)
                lang = language(P.Ctx);
                P.Dialog.Message = sprintf(gbd.ui.str('agbpage_progress', lang), gbd.ui.str(['agb_t_' what], lang), k);
                P.Dialog.Value = min(k / K, 0.98);
            end
        end

        % ------------------------------------------------------------ the result

        function showResult(P)
            b = P.B;
            lang = language(P.Ctx);
            has = ~isempty(b) && b.found;
            if ~isequal(P.Open, has)                % the tables keep the heights they found
                for h = reshape(P.Parts, 1, [])
                    h.Visible = matlab.lang.OnOffSwitchState(has);
                end
                rows = P.Grid.RowHeight;
                rows(P.FIRST:end - 1) = {0};
                if has
                    rows(P.FIRST:end - 1) = {'fit'};
                    rows{P.FIRST} = 470;
                end
                P.Grid.RowHeight = rows;
                P.Open = has;
            end
            P.Headline.Text = '';
            P.Message.Text = '';
            P.Facts.Text = '';
            if isempty(b)
                return
            end
            P.Message.Text = b.(['msg_' lang]);
            if ~has
                P.Headline.Text = gbd.ui.str('agbpage_no_result', lang);
                return
            end
            f3 = @(x) gbd.ui.fmt(x, lang, 'Significant', 3);
            P.Headline.Text = sprintf(gbd.ui.str('agbpage_headline', lang), f3(b.drawn.total), numel(b.W.gears), ...
                sum([b.shafts.own]), numel(b.duties), f3(b.drawn.both));
            t = gbd.agb.facts(b, lang);
            if wallsGone(P)
                t{end + 1} = gbd.ui.str('agbpage_walls', lang);
            end
            P.Facts.Text = strjoin(t, newline);
            res = designResult(P.Ctx);
            if ~isempty(res) && res.ok && strcmp(P.Of, keyNow(P))
                gbd.agb.drawFront(P.FrontAxes, b, gbd.agb.site(res), lang);
                title(P.FrontAxes, gbd.ui.str('agbpage_front', lang), 'FontWeight', 'normal');
            end
            gbd.agb.drawSection(P.SectionAxes, b, lang);
            title(P.SectionAxes, gbd.ui.str('agbpage_section', lang), 'FontWeight', 'normal');
            showTables(P, b, lang, f3);
            l = b.losses;
            lines = {sprintf(gbd.ui.str('agbpage_power', lang), f3(l.P_acc / 1000), f3(100 * l.P_acc / l.P_engine), f3(l.P))};
            if ~isnan(l.P_prop)
                lines{end + 1} = sprintf(gbd.ui.str('agbpage_power_prop', lang), f3(l.P_engine / 1000), f3(l.P_prop / 1000));
            end
            key = 'agbstep_reducer_holds';
            if ~b.coupling.ok
                key = 'agbstep_reducer_fails';
            end
            lines{end + 1} = [gbd.ui.str(key, lang) ' ' gbd.ui.str(['agbstep_reducer_' b.takeoff.drive], lang)];
            if ~isempty(b.(['published_' lang]))
                lines{end + 1} = b.(['published_' lang]);
            end
            P.ReducerLabel.Text = strjoin(lines, newline);
            update(P.Warnings, b.findings, lang, @(id) accessoryName(b, id, lang));
            showSteps(P, b, lang);
        end

        function showTables(P, b, lang, f3)
            t = @(key) gbd.ui.str(['agbpage_' key], lang);
            heads = @(keys) cellfun(@(k) t(['col_' k]), keys, 'UniformOutput', false);
            % the checks
            c = b.checks;
            words = cellfun(@(s) stateText(s, lang), {c.state}, 'UniformOutput', false);
            classes = strrep(strrep({c.state}, 'fail', 'finding'), 'info', 'not_evaluated');
            show(P.Tables.checks, heads({'check', 'state', 'explanation'}), ...
                [{c.(['name_' lang])}.', words.', {c.(['text_' lang])}.'], classes);
            % the accessories
            n = numel(b.duties);
            data = cell(n, 8);
            for k = 1:n
                a = b.duties(k);
                s = b.W.shafts(find([b.W.shafts.acc] == k, 1));
                pad = '–';
                if ~isempty(a.pad)
                    pad = a.pad.id;
                    if a.pad_assumed
                        pad = sprintf(t('pad_assumed'), pad);
                    end
                end
                face = {'front', 'rear'};
                S = b.pads(k).S;
                studs = t('not_calculated');
                if ~isnan(S)
                    studs = sprintf(t('studs'), f3(S));
                end
                data(k, :) = {a.(['name_' lang]), gbd.ui.fmt(round(a.n), lang), gbd.ui.fmt(round(s.n), lang), f3(a.T), ...
                    [pad ', ' lower(gbd.ui.str(['accessorypage_side_' face{1 + (s.side > 0)}], lang))], ...
                    gbd.ui.fmt(a.q.neck.d, lang), studs, sprintf(t(['seal_' b.seals(k).kind]), f3(b.seals(k).v))};
            end
            show(P.Tables.accessories, heads({'accessory', 'n_asked', 'n', 'T', 'pad', 'neck', 'studs', 'seal'}), data);
            % the gears
            m = b.meshes;
            data = cell(numel(m), 7);
            for k = 1:numel(m)
                e = m(k);
                G = b.W.gears;
                data(k, :) = {sprintf('%s – %s', shaftName(b, e.shafts(1), lang), shaftName(b, e.shafts(2), lang)), ...
                    sprintf('%d / %d', G(e.parent).z, G(e.gear).z), gbd.ui.fmt(G(e.gear).mn, lang), sprintf('%d', e.s.b), ...
                    f3(e.v), f3(e.s.r.S_H), f3(min(e.s.r.S_F1, e.s.r.S_F2))};
            end
            show(P.Tables.gears, heads({'pair', 'teeth', 'module', 'width', 'v', 'S_H', 'S_F'}), data);
            % the shafts
            on = find([b.shafts.own]);
            data = cell(numel(on), 6);
            for k = 1:numel(on)
                s = b.shafts(on(k));
                data(k, :) = {shaftName(b, on(k), lang), gbd.ui.fmt(round(b.W.shafts(on(k)).n), lang), ...
                    gbd.ui.fmt(s.s.sh.d_o, lang), f3(s.s.sh.n_f), strjoin({s.b.brg.designation}, ', '), ...
                    gbd.ui.valueText(round(min([s.b.brg.life])), lang, 'Cause', 'zero_load')};
            end
            show(P.Tables.shafts, heads({'shaft', 'n', 'd', 'n_f', 'bearings', 'life'}), data);
            % the shafts tried
            c = b.candidates;
            mass = arrayfun(@(x) massText(x.mass_kg, f3), c, 'UniformOutput', false);
            show(P.Tables.tried, heads({'takeoff', 'mass', 'result'}), [{c.(['name_' lang])}.', mass.', {c.(['reason_' lang])}.']);
        end

        function showSteps(P, b, lang)
            % The steps as the report writes them, each behind its title.
            E = b.trace;
            parts = cell(1, numel(E));
            for k = 1:numel(E)
                html = gbd.report.entryHtml(E(k), k, lang, [], 'lang', 'Steps', {E.id});
                parts{k} = ['<details><summary>' sprintf('%d. ', k) gbd.ui.prose(E(k).(['title_' lang]), 'html') ...
                    '</summary>' html '</details>'];
            end
            css = [gbd.report.entryHtml('css') 'details{background:#fff;border:1px solid #e3e7ed;border-radius:6px;' ...
                'margin:0 0 6px;padding:4px 10px}summary{cursor:pointer;font-weight:600;color:#1d2733;padding:5px 0}'];
            show(P.Steps, [parts{:}], css, @(width) 45 * numel(E) + 0 * width);
        end
    end
end

% ================================================================ local functions

function ids = takeoffs(res)
% The shafts of the arrangement of a result.
ids = {};
if ~isempty(res) && res.ok
    sets = struct('M0', {{'in', 'prop'}}, 'M1', {{'in', 'mid'}}, 'M2', {{'prop', 'in'}}, ...
        'M3', {{'in', 'idler_a', 'idler_b', 'prop'}}, 'M4', {{'prop', 'in'}});
    if isfield(sets, res.arch)
        ids = sets.(res.arch);
    end
end
end

function ax = plain(ax)
ax.Toolbar.Visible = 'off';
disableDefaultInteractivity(ax);
end

function s = stateText(state, lang)
if strcmp(state, 'info')
    s = gbd.ui.str('agbpage_state_info', lang);
else
    s = gbd.ui.stateWord(state, lang);
end
end

function s = massText(m, f3)
s = '–';
if ~isnan(m)
    s = [f3(m) ' kg'];
end
end

function s = accessoryName(b, id, lang)
s = '';
k = find(strcmp({b.acc.id}, id), 1);
if ~isempty(k)
    s = b.acc(k).(['name_' lang]);
end
end

function s = shaftName(b, j, lang)
w = b.W.shafts(j);
if strcmp(w.name, 'drive')
    s = gbd.ui.str('agbstep_drive', lang);
elseif w.acc > 0
    s = b.duties(w.acc).(['name_' lang]);
else
    s = [gbd.ui.str('agbstep_idler', lang) ' ' extractAfter(w.name, 'idler_')];
end
end
