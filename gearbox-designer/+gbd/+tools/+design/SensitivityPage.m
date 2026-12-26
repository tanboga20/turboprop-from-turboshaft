classdef SensitivityPage < gbd.tools.Page
%SENSITIVITYPAGE The page of the tool Sensitivity (Duyarlılık), design.sensitivity.
%   P = gbd.tools.design.SensitivityPage(parent, ctx) is the page of design.sensitivity in
%   parent, the panel the shell gives it, with ctx the shell (or a stand-in).
%
%   From the top: what the tool does; the inputs that can change (gbd.sens.variables), at
%   most MAX_VARS chosen, each with what it is in its tooltip; the change of the numbers in
%   per cent; the way: all tooth counts are searched again for each change (the default), or
%   those of the design are kept, a quick estimate (gbd.sens.sameTeeth; the list is off for a
%   design whose gears are held); the button that computes, on while the design shown is
%   current, with the number of runs and the time they will take beside it (the time the
%   design took in this session, designSeconds, or the mean of the last sweep, times the
%   runs); whether the result is outdated; the drawing (gbd.sens.tornado), the notes with the
%   reason of every variant without a design, and the table (gbd.sens.table) of the last sweep.
%
%   The sweep (gbd.sens.run) works on the design of the context, whose inputs it copies. It
%   shows a progress dialog in a visible window, which can stop it between two runs; the rows
%   that finished stay. The result is kept in the context for the session (setToolResult);
%   when the design changes it stays on the page, marked as outdated. The chosen inputs and
%   the percentage are the tool's inputs of the context (setToolInputs), so the project
%   keeps them: vars, the ids joined by commas, delta_pct, and way, 'search' or 'teeth'.
%
%   Besides the methods of gbd.tools.Page:
%     sweep(P)            the sweep of the chosen inputs, as the button does it
%     choose(P, ids, pct, way)   the inputs chosen, the percentage and the way, as a user enters them
%     setInputs(P, S)     the tool's inputs of a project (the defaults for [])

    properties (Constant)
        MAX_VARS = 6            % the most inputs of one sweep
        DEFAULTS = {'P_TO_kW', 'K_transient', 'SH_min', 'SF_min'}
    end

    properties (SetAccess = private)
        Boxes                   % a checkbox per variable (Tag its id)
        Closed                  % the line that names the variables the design was not given
        DeltaField              % the percentage
        WayList                 % whether the tooth counts stay the same or are searched again
        RunButton
        StateLabel              % why it cannot run, or the runs and their time
        ResultLabel             % that the result shown is outdated
        Axes                    % the drawing
        Table                   % the table
        Notes                   % how to read them
        Dialog = []             % the progress dialog of a sweep under way, else []
    end

    properties (Hidden)
        RunFcn = @gbd.size.run  % what runs a design (tests replace it)
        TeethFcn = @gbd.sens.sameTeeth  % what makes designs with the teeth of the design (tests replace it)
        StopFcn = @() false     % stops the sweep besides the dialog (tests replace it)
    end

    properties (Access = private)
        Vars                    % gbd.sens.variables
        R = []                  % the result shown
        Busy = false
        Grid
    end

    properties (Constant, Access = private)
        BG = [0.957 0.965 0.976]    % the background of the window (#f4f6f9)
    end

    methods
        function P = SensitivityPage(parent, ctx)
            P@gbd.tools.Page(parent, ctx, 'design.sensitivity');
            P.Vars = gbd.sens.variables();
            build(P);
            P.R = toolResult(ctx, P.Id);
            showInputs(P, toolInputs(ctx, P.Id));
            showResult(P);
        end

        function relabel(P)
            relabel@gbd.tools.Page(P);
            showState(P);
            showResult(P);
        end

        function designChanged(P)
            showState(P);
            showResultState(P);
        end

        function shown(P, isShown)
            if isShown
                showState(P);
            end
        end

        function setInputs(P, S)
            showInputs(P, S);
            P.R = toolResult(P.Ctx, P.Id);
            showResult(P);
        end

        function choose(P, ids, pct, way)
            for b = P.Boxes
                b.Value = any(strcmp(b.Tag, ids));
            end
            if nargin > 2
                P.DeltaField.Value = pct;
            end
            if nargin > 3
                P.WayList.Value = way;
            end
            chosenChanged(P);
        end

        function sweep(P)
            % The sweep of the chosen inputs; nothing while one is under way or the button
            % is off. An error goes to the shell; the result shown then stays.
            if P.Busy || strcmp(char(P.RunButton.Enable), 'off')
                return
            end
            P.Busy = true;
            showState(P);
            try
                P.Dialog = progressDialog(P);
                drawnow;
                left = secondsEach(P);
                result = gbd.sens.run(designResult(P.Ctx), chosen(P), struct('delta', P.DeltaField.Value / 100, ...
                    'way', P.WayList.Value, 'RunFcn', P.RunFcn, 'TeethFcn', P.TeethFcn, 'Progress', @(k, K, v, value) onProgress(P, left, k, K, v, value)));
                if ~isvalid(P)                      % the window was closed meanwhile
                    return
                end
                P.R = result;
                setToolResult(P.Ctx, P.Id, result);
                done = sum(~strcmp({result.rows.status}, 'cancelled'));
                setStatus(P.Ctx, sprintf(gbd.ui.str('sensitivity_status_done', language(P.Ctx)), done), 'info');
            catch err
                if ~isvalid(P)
                    return
                end
                reportError(P.Ctx, err);
            end
            closeDialog(P);
            P.Busy = false;
            showState(P);
            showResult(P);
        end

        function delete(P)
            closeDialog(P);
        end
    end

    methods (Access = private)
        function build(P)
            g = uigridlayout(P.Root, [9 1], 'RowHeight', {'fit', 'fit', 'fit', 70, 'fit', 0, 'fit', 0, 10}, ...
                'Padding', [14 12 14 14], 'RowSpacing', 8, 'BackgroundColor', P.BG, 'Scrollable', 'on');
            P.Grid = g;
            h = uilabel(g, 'WordWrap', 'on', 'FontSize', 12.5, 'FontColor', P.MUTED);
            bindText(P, h, 'Text', 'sensitivity_intro');
            h = uilabel(g, 'FontSize', 14, 'FontWeight', 'bold', 'FontColor', P.INK);
            bind(P, h, 'Text', @(lang) sprintf(gbd.ui.str('sensitivity_choose', lang), P.MAX_VARS));
            n = numel(P.Vars);
            c = uigridlayout(g, [ceil(n / 3) + 1, 3], 'RowHeight', [repmat({22}, 1, ceil(n / 3)), {0}], ...
                'Padding', [0 0 0 0], 'RowSpacing', 4, 'BackgroundColor', P.BG);
            P.Boxes = gobjects(1, n);
            for k = 1:n
                P.Boxes(k) = uicheckbox(c, 'Tag', P.Vars(k).id, 'FontColor', P.INK, ...
                    'ValueChangedFcn', @(~, ~) chosenChanged(P));
                bind(P, P.Boxes(k), 'Text', @(lang) P.Vars(k).(['label_' lang]));
            end
            P.Closed = uilabel(c, 'WordWrap', 'on', 'FontColor', P.MUTED, 'Text', '');
            P.Closed.Layout.Row = ceil(n / 3) + 1;
            P.Closed.Layout.Column = [1 3];
            r = uigridlayout(g, [2 5], 'ColumnWidth', {'fit', 70, 'fit', 290, '1x'}, 'RowHeight', {26, 32}, ...
                'Padding', [0 2 0 2], 'ColumnSpacing', 10, 'RowSpacing', 8, 'BackgroundColor', P.BG);
            h = uilabel(r, 'FontColor', P.INK);
            bindText(P, h, 'Text', 'sensitivity_delta');
            P.DeltaField = uieditfield(r, 'numeric', 'Limits', [1 50], 'Value', 10, ...
                'ValueChangedFcn', @(~, ~) chosenChanged(P));
            bindText(P, P.DeltaField, 'Tooltip', 'sensitivity_delta_tip');
            h = uilabel(r, 'FontColor', P.INK);
            bindText(P, h, 'Text', 'sensitivity_way');
            P.WayList = uidropdown(r, 'Items', {'1', '2'}, 'ItemsData', {'search', 'teeth'}, 'Value', 'search', ...
                'ValueChangedFcn', @(~, ~) chosenChanged(P));
            bind(P, P.WayList, 'Items', @(lang) {gbd.ui.str('sensitivity_way_search', lang), gbd.ui.str('sensitivity_way_teeth', lang)});
            bindText(P, P.WayList, 'Tooltip', 'sensitivity_way_tip');
            P.RunButton = uibutton(r, 'FontWeight', 'bold', 'BackgroundColor', P.BLUE, 'FontColor', P.WHITE, ...
                'ButtonPushedFcn', @(~, ~) sweep(P));
            bindText(P, P.RunButton, 'Text', 'sensitivity_run');
            [P.RunButton.Layout.Row, P.RunButton.Layout.Column] = deal(2, [1 2]);
            P.StateLabel = uilabel(r, 'WordWrap', 'on', 'FontColor', P.MUTED);
            [P.StateLabel.Layout.Row, P.StateLabel.Layout.Column] = deal(2, [3 5]);
            P.ResultLabel = uilabel(g, 'WordWrap', 'on', 'FontColor', P.AMBER, 'Text', '');
            holder = uigridlayout(g, [1 1], 'Padding', [0 0 0 0], 'BackgroundColor', P.WHITE);
            P.Axes = uiaxes(holder);
            P.Axes.Toolbar.Visible = 'off';
            disableDefaultInteractivity(P.Axes);
            P.Notes = uilabel(g, 'WordWrap', 'on', 'FontColor', P.MUTED, 'VerticalAlignment', 'top', 'Text', '');
            P.Table = uitable(g, 'RowName', {}, 'FontSize', 12);
        end

        % ------------------------------------------------------------ the inputs

        function showClosed(P, res, lang)
            % A variable the design was not given cannot be moved: its box is off and says
            % why, and a line below names them all.
            N = reshape(struct('id', {}, 'reason_tr', {}, 'reason_en', {}), 1, 0);
            if ~isempty(res) && res.ok
                N = gbd.sens.notGiven(res);
            end
            for k = 1:numel(P.Boxes)
                b = P.Boxes(k);
                at = strcmp({N.id}, b.Tag);
                if any(at)
                    b.Value = false;
                    b.Enable = 'off';
                    b.Tooltip = N(at).(['reason_' lang]);
                else
                    b.Tooltip = helpOf(P.Vars(k), lang);
                end
            end
            s = '';
            if ~isempty(N)
                names = {P.Vars(ismember({P.Vars.id}, {N.id})).(['label_' lang])};
                s = sprintf(gbd.ui.str('sensitivity_closed', lang), strjoin(names, ', '));
            end
            P.Closed.Text = s;
            heights = {0, 'fit'};
            P.Closed.Parent.RowHeight{end} = heights{1 + ~isempty(s)};
        end

        function ids = chosen(P)
            ids = {P.Boxes(logical([P.Boxes.Value])).Tag};
        end

        function chosenChanged(P)
            setToolInputs(P.Ctx, P.Id, struct('vars', strjoin(chosen(P), ','), 'delta_pct', P.DeltaField.Value, ...
                'way', P.WayList.Value));
            showState(P);
        end

        function showInputs(P, S)
            % The inputs S on the page: the defaults for a missing or unusable one, at most
            % MAX_VARS variables, those that exist.
            ids = P.DEFAULTS;
            pct = 10;
            way = 'search';
            if isstruct(S) && isfield(S, 'vars') && (ischar(S.vars) || isempty(S.vars))
                ids = intersect(strsplit(char(S.vars), ','), {P.Vars.id}, 'stable');
                ids = ids(1:min(end, P.MAX_VARS));
            end
            if isstruct(S) && isfield(S, 'delta_pct') && isnumeric(S.delta_pct) && isscalar(S.delta_pct) ...
                    && S.delta_pct >= 1 && S.delta_pct <= 50
                pct = S.delta_pct;
            end
            if isstruct(S) && isfield(S, 'way') && any(strcmp(S.way, P.WayList.ItemsData))
                way = char(S.way);
            end
            for b = P.Boxes
                b.Value = any(strcmp(b.Tag, ids));
            end
            P.DeltaField.Value = pct;
            P.WayList.Value = way;
            showState(P);
        end

        function n = runCount(P)
            n = 0;
            for v = P.Vars(logical([P.Boxes.Value]))
                if strcmp(v.kind, 'choice')
                    n = n + numel(v.choices) - 1;
                else
                    n = n + 2;
                end
            end
        end

        function s = secondsEach(P)
            % The time one run takes [s]: the mean of the last sweep of this architecture in the same
            % way, else that of the design; NaN when neither is known. A chosen design is not
            % searched again (gbd.goal.held), and with the same teeth hardly any design is: only a sweep of
            % that kind tells its time.
            s = NaN;
            res = designResult(P.Ctx);
            way = P.WayList.Value;
            if ~isempty(res) && ~isempty(gbd.goal.held(res))
                way = 'gears';
            end
            if ~isempty(P.R) && ~isempty(res) && strcmp(P.R.arch, res.arch) && strcmp(P.R.way, way)
                s = P.R.seconds;
            end
            if isnan(s) && strcmp(way, 'search')
                s = designSeconds(P.Ctx);
            end
        end

        function showState(P)
            % The controls and the line beside the button.
            lang = language(P.Ctx);
            t = @(id) gbd.ui.str(['sensitivity_' id], lang);
            res = designResult(P.Ctx);
            full = sum([P.Boxes.Value]) >= P.MAX_VARS;
            for b = P.Boxes
                b.Enable = matlab.lang.OnOffSwitchState(~P.Busy && (b.Value || ~full));
            end
            showClosed(P, res, lang);
            n = runCount(P);
            P.DeltaField.Enable = matlab.lang.OnOffSwitchState(~P.Busy);
            held = ~isempty(res) && ~isempty(gbd.goal.held(res));
            P.WayList.Enable = matlab.lang.OnOffSwitchState(~P.Busy && ~held);
            ready = false;
            color = P.AMBER;
            if isempty(res) || ~res.ok
                s = t('state_none');
            elseif designStale(P.Ctx)
                s = t('state_stale');
            elseif n == 0
                s = t('state_pick');
            else
                ready = true;
                color = P.MUTED;
                each = secondsEach(P);
                if isnan(each) && held
                    s = sprintf(t('state_held'), n);
                elseif isnan(each) && strcmp(P.WayList.Value, 'teeth')
                    s = sprintf(t('state_teeth'), n);
                elseif isnan(each)
                    s = sprintf(t('state_no_time'), n);
                else
                    s = sprintf(t('state_time'), n, duration_(n * each, lang));
                end
            end
            P.StateLabel.Text = s;
            P.StateLabel.FontColor = color;
            P.RunButton.Enable = matlab.lang.OnOffSwitchState(ready && ~P.Busy);
        end

        % ------------------------------------------------------------ the sweep

        function dlg = progressDialog(P)
            % The dialog of the sweep with its cancel button; none in a hidden window.
            dlg = [];
            fig = ancestor(P.Root, 'figure');
            if strcmp(fig.Visible, 'on')
                lang = language(P.Ctx);
                dlg = uiprogressdlg(fig, 'Title', gbd.ui.str('sensitivity_progress_title', lang), ...
                    'Cancelable', 'on', 'CancelText', gbd.ui.str('sensitivity_cancel', lang));
            end
        end

        function closeDialog(P)
            if ~isempty(P.Dialog) && isvalid(P.Dialog)
                close(P.Dialog);
            end
            P.Dialog = [];
        end

        function stop = onProgress(P, each, k, K, v, value)
            % Before run k of K: the run named in the status bar and the dialog; true to stop
            % (the cancel button, or the window closed).
            drawnow;                                % a press of the cancel button is taken here
            stop = ~isvalid(P);
            if stop
                return
            end
            stop = P.StopFcn() || (~isempty(P.Dialog) && (~isvalid(P.Dialog) || P.Dialog.CancelRequested));
            if stop
                return
            end
            lang = language(P.Ctx);
            what = {k, K, v.(['label_' lang]), gbd.sens.valueText(v, value, lang)};
            if isnan(each)
                s = sprintf(gbd.ui.str('sensitivity_progress_no_time', lang), what{:});
            else
                s = sprintf(gbd.ui.str('sensitivity_progress', lang), what{:}, duration_((K - k + 1) * each, lang));
            end
            setStatus(P.Ctx, s, 'info');
            if ~isempty(P.Dialog)
                P.Dialog.Message = s;
                P.Dialog.Value = (k - 1) / K;
                drawnow;
            end
        end

        % ------------------------------------------------------------ the result

        function showResult(P)
            % The drawing, the table and its notes in the language of the interface; hidden
            % before a sweep.
            showResultState(P);
            notify(P, 'ExportsChanged');
            has = ~isempty(P.R);
            P.Axes.Parent.Visible = matlab.lang.OnOffSwitchState(has);
            P.Table.Visible = matlab.lang.OnOffSwitchState(has);
            if ~has
                P.Grid.RowHeight([6 8]) = {0, 0};
                P.Notes.Text = '';
                return
            end
            lang = language(P.Ctx);
            T = gbd.sens.table(P.R, lang);
            P.Grid.RowHeight([6 8]) = {110 + 52 * numel(P.R.order), 32 + 24 * size(T.cells, 1)};
            gbd.sens.tornado(P.Axes, P.R, lang);
            width = struct('input', 250, 'value', 160, 'mass', 75, 'dmass', 120, 'eta', 105, 'ratios', 115, ...
                'n', 95, 'deviation', 230, 'way', 130, 'outcome', 'auto');
            width = cellfun(@(k) width.(k), T.keys, 'UniformOutput', false);
            P.Table.ColumnName = T.heads;
            P.Table.ColumnWidth = width;
            P.Table.Data = cellfun(@(s) gbd.ui.prose(s, 'plain'), T.cells, 'UniformOutput', false);
            % the notes, then why a variant has no design, whole (a cell of the table cuts it)
            why = cell(1, 0);
            for id = P.R.order
                v = P.Vars(strcmp({P.Vars.id}, id{1}));
                for r = P.R.rows(strcmp({P.R.rows.id}, id{1}) & ismember({P.R.rows.status}, {'no_design', 'conflict'}))
                    why{end + 1} = sprintf('%s, %s. %s', v.(['label_' lang]), ...
                        gbd.sens.valueText(v, r.value, lang), sprintf(gbd.ui.str( ...
                        ['sensitivity_out_' r.status], lang), r.(['reason_' lang]))); %#ok<AGROW>
                end
            end
            P.Notes.Text = cellfun(@(s) gbd.ui.prose(s, 'plain'), [T.notes, why], 'UniformOutput', false);
        end

        function showResultState(P)
            % That the result shown is outdated, when it is.
            s = '';
            if ~isempty(P.R) && (designStale(P.Ctx) || ~gbd.sens.isCurrent(P.R, designResult(P.Ctx)))
                s = gbd.ui.str('sensitivity_state_outdated', language(P.Ctx));
            end
            P.ResultLabel.Text = s;
        end
    end

    methods
        function B = document(P)
            % The report of the sweep.
            B = [];
            if isempty(exportWhy(P))
                B = gbd.report.pages.sensitivity(P.R);
            end
        end

        function D = datasets(P)
            % Its numbers.
            D = [];
            if isempty(exportWhy(P))
                [~, D] = gbd.report.pages.sensitivity(P.R);
            end
        end

        function id = exportWhy(P)
            % Why there is nothing to write now; '' when there is.
            id = '';
            if isempty(P.R) || ~P.R.ok
                id = 'page_export_none';
            elseif designStale(P.Ctx) || ~gbd.sens.isCurrent(P.R, designResult(P.Ctx))
                id = 'page_export_stale';
            end
        end
    end
end

% ================================================================ local functions

function s = helpOf(v, lang)
% What the input v (gbd.sens.variables) is: the text of this page for inputs that change
% together (sensitivity_help_<id>), else that of the page Engine and mission (help_<id>).
T = gbd.ui.str(lang);
s = '';
for key = {['sensitivity_help_' v.id], ['help_' v.id]}
    if isfield(T, key{1})
        s = T.(key{1});
        return
    end
end
end

function s = duration_(seconds, lang)
% A time in words: seconds up to a minute and a half, else whole minutes.
if seconds < 90
    s = sprintf(gbd.ui.str('sensitivity_seconds', lang), max(1, round(seconds)));
else
    s = sprintf(gbd.ui.str('sensitivity_minutes', lang), round(seconds / 60));
end
end
