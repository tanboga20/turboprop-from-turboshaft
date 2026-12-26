classdef ComparePage < gbd.tools.Page
%COMPAREPAGE The page of the tool Why did it change? (Neden değişti?), design.compare.
%   P = gbd.tools.design.ComparePage(parent, ctx) is the page of design.compare in parent, the
%   panel the shell gives it, with ctx the shell (GearboxDesigner): two calculations of the
%   history side by side, and why the later one gives another result.
%
%   From the top: what the page does; the old and the new calculation, each chosen from the
%   history (the last two at first), a button that swaps them and the one that compares; what
%   the comparison waits for; then the answer
%   (gbd.diff.sentences): the outcome in one sentence, the way from the input to it, the main
%   numbers of both; the causes in their order, each under the question it answers and with how
%   the app knows it; the share of each input in the mass, with the button that calculates
%   them; the inputs that changed; the load, the sizes, the masses, the checks and the
%   arrangements side by side (gbd.diff.tables).
%
%   The comparison needs the whole result of both calculations: one of an earlier session is
%   calculated again first, and so is every input whose share is asked for. A progress dialog
%   (in a visible window) names what is calculated; its cancel button takes effect between two
%   searches, as a search under way cannot be interrupted. After a cancel the page shows what
%   the records of the history hold (gbd.diff.digest) and says what is missing; the shares that
%   are done stay. The inputs and the result of the design are never touched. When a
%   calculation repeated gives another result than its record, because the app has changed
%   since, the page says so.
%
%   Besides the methods of gbd.tools.Page:
%     runsChanged(P)          the history changed: the lists follow; the last two calculations
%                             stay chosen until the user chooses others
%     choose(P, old, new)     the calculations with these keys (gbd.history.keys) chosen and
%                             compared, as the buttons of the history and of the result do;
%                             choose(P, old, new, false) only chooses them
%     compareNow(P)           the button that compares
%     swapRuns(P)             the button that swaps the two
%     calculateShares(P)      the button that calculates the shares
%     B = document(P)         the report (gbd.diff.document), [] without a comparison
%     D = datasets(P)         its numbers (gbd.diff.datasets), [] without one
%                             (the window has the buttons that write both, exportWhy)

    properties (SetAccess = private)
        OldList                 % the old calculation, from the history
        NewList                 % the new one
        SwapButton
        CompareButton
        StateLabel              % what the comparison waits for, or what it rests on
        Message                 % why nothing is compared
        TrialText               % a change on trial: which design holds now
        Trial                   % gbd.tools.HtmlPart: the two designs side by side
        KeepButton              % the new design becomes the design of the app
        BackButton              % the old one stays
        ReturnButton            % the old one again, after the new one was taken
        Answer                  % gbd.tools.HtmlPart: the outcome
        Steps                   % the causes
        ShareButton
        ShareLabel              % how many calculations the shares take
        Shares                  % the shares
        Inputs                  % the inputs that changed
        Tables                  % the two results side by side
        Dialog = []             % the progress dialog while something is calculated, else []
        X = []                  % the comparison shown (gbd.diff.explain), [] for none
    end

    properties (Hidden)
        RunFcn = @gbd.size.run  % what runs a design, f(reg, 'Progress', g) (tests replace it)
        StopFcn = @() false     % stops a calculation besides the dialog (tests replace it)
    end

    properties (Access = private)
        Grid
        Head                    % the introduction and, below it, the change on trial
        H                       % the history
        Pair = {'', ''}         % the keys of the calculations compared, '' before
        Own = false             % the user chose the calculations
        Busy = false
        Stopped = false         % the calculation under way was cancelled
        Notes = struct('msg_tr', {}, 'msg_en', {})  % what a repeated calculation differs in
        Note = []               % the message under the buttons, @(lang) text
    end

    properties (Constant, Access = private)
        BG = [0.957 0.965 0.976]    % the background of the window (#f4f6f9)
    end

    methods
        function P = ComparePage(parent, ctx)
            P@gbd.tools.Page(parent, ctx, 'design.compare');
            P.H = gbd.history.empty();
            build(P);
            runsChanged(P);
        end

        function relabel(P)
            relabel@gbd.tools.Page(P);
            showLists(P);
            showState(P);
            showResult(P);
        end

        function shown(P, isShown)
            % Opened: the two calculations chosen are compared at once when nothing has to be
            % calculated for it.
            if isShown && ~P.Busy && ~isequal(P.Pair, chosenKeys(P)) && isempty(missing(P))
                compareNow(P);
            end
        end

        function designChanged(P)
            % Other inputs or another design end a change on trial: its question goes.
            showTrial(P, language(P.Ctx));
        end

        function runsChanged(P)
            if P.Busy
                return                              % the page itself keeps a result
            end
            if offers(P.Ctx, 'runHistory')        % a context without a history: no run
                P.H = runHistory(P.Ctx);
            end
            keys = gbd.history.keys(P.H);
            pair = chosenKeys(P);
            if ~P.Own || ~all(ismember(pair, keys))
                P.Own = false;
                pair = {'', ''};
                pair(3 - (1:min(2, numel(keys)))) = keys(1:min(2, end));    % the newest is the new one
            end
            showLists(P, pair);
            if ~isempty(P.X) && (~isequal(P.Pair, chosenKeys(P)) || boxChanged(P))
                clear_(P);                          % one of the two was deleted, a new run came, or its accessory gearbox
            end
            showState(P);
        end

        function choose(P, old, new, compared)
            keys = gbd.history.keys(P.H);
            if P.Busy || ~all(ismember({old, new}, keys))
                return
            end
            P.Own = true;
            showLists(P, {old, new});
            if nargin > 3 && ~compared
                if ~isequal(P.Pair, {old, new})
                    clear_(P);
                end
            elseif ~isequal(P.Pair, {old, new}) || ~P.X.full
                compareNow(P);
            end
            showState(P);
        end

        function swapRuns(P)
            if P.Busy
                return
            end
            P.Own = true;
            pair = chosenKeys(P);
            showLists(P, pair([2 1]));
            chosen(P);
        end

        function compareNow(P)
            % The two calculations chosen compared, those without a result calculated first.
            [a, b] = entries(P);
            if P.Busy || isempty(a) || isempty(b) || isequal(P.OldList.Value, P.NewList.Value)
                return
            end
            P.Busy = true;
            P.Stopped = false;
            P.Notes = struct('msg_tr', {}, 'msg_en', {});
            P.Note = [];
            showState(P);
            try
                E = {a, b};
                todo = missing(P);
                if ~isempty(todo)
                    P.Dialog = progressDialog(P, 'comparepage_progress_title');
                end
                for k = 1:numel(todo)
                    j = todo(k);
                    if ~P.Stopped
                        E{j} = calculated(P, E{j}, k, todo);
                        if ~isvalid(P)
                            return
                        end
                    end
                end
                setStatus(P.Ctx, gbd.ui.str('comparepage_comparing', language(P.Ctx)), 'info');
                drawnow;
                P.X = comparisonOf(E{:});
                P.Pair = chosenKeys(P);
                if isempty(P.X)
                    P.Pair = {'', ''};
                    P.Note = @(lang) gbd.ui.str('comparepage_no_record', lang);
                end
                setStatus(P.Ctx, gbd.ui.str('comparepage_done', language(P.Ctx)), 'info');
            catch err
                if ~isvalid(P)
                    return
                end
                clear_(P);
                reportError(P.Ctx, err);
            end
            finish(P);
        end

        function calculateShares(P)
            % The share of each input that needs a calculation of its own. Those done stay
            % when it is stopped.
            [a, b] = entries(P);
            if P.Busy || ~canShare(P) || isempty(a) || isempty(b)
                return
            end
            P.Busy = true;
            P.Stopped = false;
            P.Note = [];
            showState(P);
            try
                P.Dialog = progressDialog(P, 'comparepage_share_title');
                drawnow;
                each = a.seconds;
                if ~isempty(gbd.goal.held(a.result))    % not a search, but one design each
                    each = NaN;
                end
                S = gbd.diff.shares(a.result, b.result, struct('MaxRuns', Inf, ...
                    'RunFcn', @(varargin) shareRun(P, varargin{:}), ...
                    'Progress', @(k, K, row) shareProgress(P, k, K, row, each), 'Stopped', @() P.Stopped));
                if ~isvalid(P)
                    return
                end
                P.X = gbd.diff.explain(P.X, S);
                setStatus(P.Ctx, gbd.ui.str('comparepage_share_done', language(P.Ctx)), 'info');
            catch err
                if ~isvalid(P)
                    return
                end
                reportError(P.Ctx, err);
            end
            finish(P);
        end

        function B = document(P)
            B = [];
            if ~isempty(P.X)
                B = gbd.diff.document(P.X, runNames(P));
            end
        end

        function D = datasets(P)
            D = [];
            if ~isempty(P.X)
                D = gbd.diff.datasets(P.X, runNames(P));
            end
        end

        function id = exportWhy(P)
            % Without a comparison there is nothing to write.
            id = '';
            if P.Busy || isempty(P.X)
                id = 'comparepage_export_none';
            end
        end

        function delete(P)
            closeDialog(P);
        end
    end

    % ================================================================ building
    methods (Access = private)
        function build(P)
            g = uigridlayout(P.Root, [11 1], 'RowHeight', {'fit', 'fit', 'fit', 'fit', 0, 0, 0, 0, 0, 0, 10}, ...
                'Padding', [14 12 14 14], 'RowSpacing', 8, 'BackgroundColor', P.BG, 'Scrollable', 'on');
            P.Grid = g;
            P.Head = uigridlayout(g, [2 1], 'RowHeight', {'fit', 0}, 'Padding', [0 0 0 0], 'RowSpacing', 8, 'BackgroundColor', P.BG);
            h = uilabel(P.Head, 'WordWrap', 'on', 'FontSize', 12.5, 'FontColor', P.MUTED);
            bindText(P, h, 'Text', 'comparepage_intro');
            c = uigridlayout(P.Head, [3 3], 'ColumnWidth', {190, 190, '1x'}, 'RowHeight', {'fit', 60, 30}, 'Padding', [12 10 12 10], ...
                'ColumnSpacing', 10, 'BackgroundColor', [1 0.965 0.86]);
            P.TrialText = place(uilabel(c, 'WordWrap', 'on', 'FontColor', P.INK, 'FontWeight', 'bold', 'Text', ''), 1, [1 3]);
            P.Trial = gbd.tools.HtmlPart(c);
            place(P.Trial.Component, 2, [1 3]);
            P.KeepButton = place(uibutton(c, 'FontWeight', 'bold', 'BackgroundColor', P.BLUE, 'FontColor', P.WHITE, ...
                'ButtonPushedFcn', @(~, ~) endTrial(P.Ctx, true)), 3, 1);
            bindText(P, P.KeepButton, 'Text', 'comparepage_trial_keep');
            P.BackButton = place(uibutton(c, 'FontWeight', 'bold', 'ButtonPushedFcn', @(~, ~) endTrial(P.Ctx, false)), 3, 2);
            bindText(P, P.BackButton, 'Text', 'comparepage_trial_back');
            P.ReturnButton = place(uibutton(c, 'FontWeight', 'bold', 'ButtonPushedFcn', @(~, ~) endTrial(P.Ctx, false)), 3, 1);
            bindText(P, P.ReturnButton, 'Text', 'comparepage_trial_return');

            c = uigridlayout(g, [2 4], 'ColumnWidth', {'1x', 40, '1x', 130}, 'RowHeight', {18, 28}, ...
                'Padding', [0 0 0 0], 'RowSpacing', 2, 'ColumnSpacing', 8, 'BackgroundColor', P.BG);
            h = place(uilabel(c, 'FontWeight', 'bold', 'FontColor', P.INK), 1, 1);
            bindText(P, h, 'Text', 'comparepage_old');
            h = place(uilabel(c, 'FontWeight', 'bold', 'FontColor', P.INK), 1, 3);
            bindText(P, h, 'Text', 'comparepage_new');
            P.OldList = place(uidropdown(c, 'Items', {}, 'ValueChangedFcn', @(~, ~) picked(P)), 2, 1);
            P.SwapButton = place(uibutton(c, 'Text', '⇄', 'FontSize', 15, 'ButtonPushedFcn', @(~, ~) swapRuns(P)), 2, 2);
            bindText(P, P.SwapButton, 'Tooltip', 'comparepage_swap_tip');
            P.NewList = place(uidropdown(c, 'Items', {}, 'ValueChangedFcn', @(~, ~) picked(P)), 2, 3);
            P.CompareButton = place(uibutton(c, 'FontWeight', 'bold', 'BackgroundColor', P.BLUE, 'FontColor', P.WHITE, ...
                'ButtonPushedFcn', @(~, ~) compareNow(P)), 2, 4);
            bindText(P, P.CompareButton, 'Text', 'comparepage_compare');

            P.StateLabel = uilabel(g, 'WordWrap', 'on', 'FontColor', P.MUTED, 'Text', '');
            P.Message = uilabel(g, 'WordWrap', 'on', 'FontColor', P.INK, 'Text', '');

            P.Answer = gbd.tools.HtmlPart(g);
            P.Steps = gbd.tools.HtmlPart(g);
            r = uigridlayout(g, [1 2], 'ColumnWidth', {260, '1x'}, 'RowHeight', {30}, 'Padding', [0 0 0 0], ...
                'ColumnSpacing', 10, 'BackgroundColor', P.BG);
            P.ShareButton = uibutton(r, 'FontWeight', 'bold', 'ButtonPushedFcn', @(~, ~) calculateShares(P));
            bindText(P, P.ShareButton, 'Text', 'comparepage_share');
            P.ShareLabel = uilabel(r, 'WordWrap', 'on', 'FontColor', P.MUTED, 'Text', '');
            P.Shares = gbd.tools.HtmlPart(g);
            P.Inputs = gbd.tools.HtmlPart(g);
            P.Tables = gbd.tools.HtmlPart(g);
        end

        % ------------------------------------------------------------ the two calculations

        function pair = chosenKeys(P)
            pair = {char(P.OldList.Value), char(P.NewList.Value)};
        end

        function [a, b] = entries(P)
            % The entries of the history chosen; [] for none.
            keys = gbd.history.keys(P.H);
            pair = chosenKeys(P);
            [a, b] = deal(P.H(strcmp(keys, pair{1})), P.H(strcmp(keys, pair{2})));
        end

        function tf = boxChanged(P)
            % One of the two calculations shown has got another accessory gearbox since.
            [a, b] = entries(P);
            tf = ~isempty(a) && ~isempty(b) && isfield(a.digest, 'box') && isfield(b.digest, 'box') ...
                && ~isequal({a.digest.box, b.digest.box}, {P.X.D.a.box, P.X.D.b.box});
        end

        function k = missing(P)
            % Which of the two (1 the old, 2 the new) has no whole result in this session.
            [a, b] = entries(P);
            k = find([isempty(a) || isempty(a.result), isempty(b) || isempty(b.result)]);
        end

        function showLists(P, pair)
            % Both lists in the language of the interface, the pair of keys chosen.
            if nargin < 2
                pair = chosenKeys(P);
            end
            lang = language(P.Ctx);
            keys = gbd.history.keys(P.H);
            text = cell(1, numel(P.H));
            for k = 1:numel(P.H)
                text{k} = runText(P.H(k), lang);
            end
            if isempty(keys)
                [keys, text] = deal({''}, {gbd.ui.str('comparepage_no_run', lang)});
            end
            for j = 1:2
                h = P.OldList;
                if j == 2
                    h = P.NewList;
                end
                [items, data] = deal(text, keys);
                if ~any(strcmp(keys, pair{j}))
                    [items, data] = deal([{gbd.ui.str('comparepage_pick', lang)}, text], [{''}, keys]);
                end
                h.ItemsData = {};
                h.Items = items;
                h.ItemsData = data;
                h.Value = pair{j};
            end
        end

        function picked(P)
            P.Own = true;
            chosen(P);
        end

        function chosen(P)
            % Another pair is chosen: compared at once when both have their result, else the
            % page says what the button will do.
            P.Note = [];
            if isempty(missing(P)) && ~isequal(P.OldList.Value, P.NewList.Value)
                compareNow(P);
            else
                clear_(P);
                showState(P);
            end
        end

        function clear_(P)
            P.X = [];
            P.Pair = {'', ''};
            showResult(P);
        end

        function names = runNames(P)
            % The two calculations in words, {tr, en} each.
            [a, b] = entries(P);
            names = {{runName(a, 'tr'), runName(a, 'en')}, {runName(b, 'tr'), runName(b, 'en')}};
        end

        % ------------------------------------------------------------ what is calculated

        function e = calculated(P, e, k, todo)
            % The entry e with its result, calculated again; without one when it was stopped.
            which = {'comparepage_run_old', 'comparepage_run_new'};
            lang = language(P.Ctx);
            message = sprintf(gbd.ui.str(which{todo(k)}, lang), runText(e, lang));
            if isfinite(e.seconds)
                message = [message ' ' sprintf(gbd.ui.str('comparepage_takes', lang), duration_(e.seconds, lang))];
            end
            if step(P, message, (k - 1) / numel(todo))
                return
            end
            [reg, notes] = gbd.history.registry(e);
            t = tic;
            own = {};
            if ~isempty(fieldnames(ownLimits(P.Ctx)))
                own = {'Limits', ownLimits(P.Ctx)};
            end
            res = P.RunFcn(reg, own{:}, 'Progress', @(code, j, J) step(P, [message newline ...
                gbd.ui.progressText(code, j, J, lang)], (k - 1 + max(0, (j - 1) / J)) / numel(todo)));
            if ~isvalid(P)
                return
            end
            seconds = toc(t);
            [~] = step(P, message);                 % a press of the button during the search
            if P.Stopped
                return
            end
            res = gbd.diff.keep(res);
            P.Notes = [P.Notes, notes, differs(e, res)];
            keepRunResult(P.Ctx, char(gbd.history.keys(e)), res, seconds);
            e.result = res;
            j = strcmp(gbd.history.keys(P.H), gbd.history.keys(e));
            [P.H(j).result, P.H(j).seconds] = deal(res, seconds);
        end

        function stop = step(P, message, share)
            % Before a search: true, or an error inside a run, when the user has stopped.
            drawnow;                                % a press of the cancel button is taken here
            if ~isvalid(P)
                error('gbd:compare:closed', 'The window was closed.');
            end
            P.Stopped = P.Stopped || P.StopFcn() ...
                || (~isempty(P.Dialog) && (~isvalid(P.Dialog) || P.Dialog.CancelRequested));
            stop = P.Stopped;
            if stop && nargout == 0
                error('gbd:compare:cancelled', 'Stopped by the user.');
            end
            if ~stop && ~isempty(message)
                setStatus(P.Ctx, strrep(message, newline, ' '), 'info');
                if ~isempty(P.Dialog)
                    P.Dialog.Message = [message newline newline gbd.ui.str('comparepage_cancel_note', language(P.Ctx))];
                    if nargin > 2
                        P.Dialog.Value = share;
                    end
                    drawnow;
                end
            end
        end

        function res = shareRun(P, reg, varargin)
            % One calculation of the shares. A press of the cancel button inside it ends it without
            % a design; the shares found before it stay.
            try
                res = P.RunFcn(reg, 'Progress', @(varargin) step(P, ''), varargin{:});
            catch err
                if ~strcmp(err.identifier, 'gbd:compare:cancelled')
                    rethrow(err);
                end
                res = struct('ok', false);
            end
        end

        function stop = shareProgress(P, k, K, row, seconds)
            lang = language(P.Ctx);
            message = sprintf(gbd.ui.str('comparepage_share_progress', lang), k, K, row.(['label_' lang]));
            if isfinite(seconds)
                message = [message ' ' sprintf(gbd.ui.str('comparepage_left', lang), duration_((K - k + 1) * seconds, lang))];
            end
            stop = step(P, message, (k - 1) / K);
        end

        function dlg = progressDialog(P, title)
            % The dialog of a calculation with its cancel button; none in a hidden window.
            dlg = [];
            fig = ancestor(P.Root, 'figure');
            if strcmp(fig.Visible, 'on')
                lang = language(P.Ctx);
                dlg = uiprogressdlg(fig, 'Title', gbd.ui.str(title, lang), 'Cancelable', 'on', ...
                    'CancelText', gbd.ui.str('comparepage_cancel', lang));
            end
        end

        function closeDialog(P)
            if ~isempty(P.Dialog) && isvalid(P.Dialog)
                close(P.Dialog);
            end
            P.Dialog = [];
        end

        function finish(P)
            closeDialog(P);
            P.Busy = false;
            showState(P);
            showResult(P);
        end

        function tf = canShare(P)
            % Whether some share needs a calculation that has not been made.
            tf = ~isempty(P.X) && P.X.full && isstruct(P.X.S) && P.X.S.ok && ~P.X.S.complete && P.X.S.needed > 0 ...
                && isequal(P.Pair, chosenKeys(P)) && isempty(missing(P)) ...
                && any(ismember({P.X.S.rows.status}, {'left_out', 'cancelled'}));
        end

        % ------------------------------------------------------------ what the page shows

        function showState(P)
            % The buttons and the lines beside them.
            lang = language(P.Ctx);
            showTrial(P, lang);
            t = @(id) gbd.ui.str(['comparepage_' id], lang);
            on = @(tf) matlab.lang.OnOffSwitchState(tf);
            two = numel(P.H) > 1;
            same = two && isequal(P.OldList.Value, P.NewList.Value);
            [a, b] = entries(P);
            ready = two && ~same && ~isempty(a) && ~isempty(b);
            color = P.MUTED;
            s = '';
            if ~two
                [s, color] = deal(t('state_few'), P.AMBER);
            elseif same
                [s, color] = deal(t('state_same'), P.AMBER);
            elseif ~ready
                [s, color] = deal(t('state_pick'), P.AMBER);
            elseif ~isequal(P.Pair, chosenKeys(P))
                E = {a, b};
                k = missing(P);
                s = t('state_ready');
                if ~isempty(k)
                    seconds = sum(cellfun(@(e) e.seconds, E(k)));
                    s = t(sprintf('state_again_%d', numel(k)));
                    if isfinite(seconds)
                        s = [s ' ' sprintf(t('takes'), duration_(seconds, lang))];
                    end
                end
            elseif ~isempty(P.X) && ~P.X.full
                [s, color] = deal(t('state_partial'), P.AMBER);
            end
            for n = P.Notes                         % what a calculation repeated differs in
                s = strtrim([s ' ' n.(['msg_' lang])]);
                color = P.AMBER;
            end
            P.StateLabel.Text = s;
            P.StateLabel.FontColor = color;
            for h = {P.OldList, P.NewList, P.SwapButton}
                h{1}.Enable = on(two && ~P.Busy);
            end
            P.CompareButton.Enable = on(ready && ~P.Busy);
            P.Message.Text = '';
            if ~isempty(P.Note)
                P.Message.Text = P.Note(lang);
            end
            P.ShareButton.Enable = on(canShare(P) && ~P.Busy);
            P.ShareLabel.Text = '';
            if canShare(P)
                n = P.X.S.needed;
                P.ShareLabel.Text = sprintf(t('share_needs'), n);
                if P.X.S.held                       % one design each, no search
                    P.ShareLabel.Text = sprintf(t('share_needs_held'), n);
                elseif isfinite(a.seconds)
                    P.ShareLabel.Text = sprintf(t('share_needs_time'), n, duration_(n * a.seconds, lang));
                end
            end
        end

        function showTrial(P, lang)
            % A change on trial between the two calculations chosen (openTrial of the window): the two designs
            % side by side and the question which one stays, or the way back once the new one was taken.
            T = [];
            if offers(P.Ctx, 'openTrial')
                T = openTrial(P.Ctx);
            end
            has = ~isempty(T) && isequal(chosenKeys(P), {T.old, T.new});
            taken = has && T.kept;
            on = @(tf) matlab.lang.OnOffSwitchState(tf);
            rows = {0, 'fit'};
            P.Head.RowHeight{2} = rows{1 + has};
            P.TrialText.Parent.Visible = on(has);
            [P.KeepButton.Visible, P.BackButton.Visible, P.ReturnButton.Visible] = deal(on(~taken), on(~taken), on(taken));
            for h = {P.KeepButton, P.BackButton, P.ReturnButton}
                h{1}.Enable = on(has && ~P.Busy);
            end
            if has
                texts = {'comparepage_trial_title', 'comparepage_trial_title_kept'};
                P.TrialText.Text = gbd.ui.str(texts{1 + taken}, lang);
                show(P.Trial, gbd.tools.design.trialHtml(T, lang), css(), @(w) 420);
            end
        end

        function showResult(P)
            % The comparison in the language of the interface; nothing before one.
            notify(P, 'ExportsChanged');
            parts = {P.Answer, P.Steps, P.Inputs, P.Shares, P.Tables};
            has = ~isempty(P.X);
            for p = parts
                p{1}.Component.Visible = matlab.lang.OnOffSwitchState(has);
            end
            P.ShareButton.Parent.Visible = matlab.lang.OnOffSwitchState(has && canShare(P));
            if ~has
                P.Grid.RowHeight(5:10) = {0};
                return
            end
            lang = language(P.Ctx);
            T = P.X.T;
            tables = gbd.diff.tables(P.X);
            show(P.Answer, answerHtml(T, lang), css(), @(w) 210);
            show(P.Steps, stepsHtml(T, any(strcmp(P.X.D.verdict, {'identical', 'margins'})), lang), css(), @(w) stepsHeight(T, lang, w));
            of = @(ids) tables(ismember({tables.id}, ids));
            P.Grid.RowHeight{7} = 34 * canShare(P);
            put(P, P.Shares, 8, of({'shares'}), lang);
            put(P, P.Inputs, 9, of({'inputs', 'origins'}), lang);
            put(P, P.Tables, 10, of({'loads', 'design', 'masses', 'checks', 'candidates'}), lang);
        end

        function put(P, part, row, tables, lang)
            % Tables in a part of the page; its row closed without one.
            part.Component.Visible = matlab.lang.OnOffSwitchState(~isempty(tables));
            if isempty(tables)
                P.Grid.RowHeight{row} = 0;
                return
            end
            show(part, tablesHtml(tables, lang), css(), @(w) sum(arrayfun(@(t) 90 + 30 * size(t.data, 1), tables)));
        end
    end
end

% ================================================================ local functions

function X = comparisonOf(a, b)
% The comparison of two entries: of their results, else of what their records hold; [] when
% one of them has neither.
source = {a, b};
for j = 1:2
    e = source{j};
    source{j} = e.result;
end
if any(cellfun(@isempty, source))
    source = {digestOf(a), digestOf(b)};
end
X = [];
if ~any(cellfun(@isempty, source))
    X = gbd.diff.explain(source{:});
end
end

function G = digestOf(e)
G = e.digest;
if ~isempty(e.result)
    G = gbd.diff.digest(e.result);
end
end

function n = differs(e, res)
% What a calculation repeated gives otherwise than its record: its mass, or whether it found a
% design. The app has changed since then, or the inputs were completed.
n = struct('msg_tr', {}, 'msg_en', {});
[was, is] = deal(e.summary.mass, NaN);
if res.ok
    is = gbd.arch.massOf(res.R.best);
end
if isequal(logical(e.summary.ok), res.ok) && (~res.ok || abs(was - is) <= 1e-6 * abs(is))
    return
end
mass = @(x) {gbd.ui.fmt(x, 'tr', 'Decimals', 2), gbd.ui.fmt(x, 'en', 'Decimals', 2)};
if res.ok && e.summary.ok
    t = gbd.calc.shared.say('comparepage_changed', mass(was), mass(is));
elseif res.ok
    t = gbd.calc.shared.say('comparepage_now_found', mass(is));
else
    t = gbd.calc.shared.say('comparepage_now_lost', mass(was));
end
n(1) = struct('msg_tr', t{1}, 'msg_en', t{2});
end

function s = runText(e, lang)
% A calculation in a list: number, time, arrangement, mass, power and speeds.
r = gbd.history.rows(e, lang);
what = r.mass + " kg";
if ~e.summary.ok
    what = string(gbd.ui.str('comparepage_no_design', lang));
end
s = char("No. " + r.no + " · " + extractBefore(r.time, strlength(r.time) - 2) + " · " + archCode(e) + what + " · " + r.inputs);
end

function s = runName(e, lang)
% The same in a sentence of the report: time, arrangement and mass.
r = gbd.history.rows(e, lang);
what = r.mass + " kg";
if ~e.summary.ok
    what = string(gbd.ui.str('comparepage_no_design', lang));
end
s = char(r.time + ", " + strrep(archCode(e), " · ", ", ") + what);
end

function s = archCode(e)
s = "";
if ~isempty(e.summary.arch)
    s = string(e.summary.arch) + " · ";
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

function h = place(h, row, column)
h.Layout.Row = row;
h.Layout.Column = column;
end

% ---------------------------------------------------------------- the HTML

function s = answerHtml(T, lang)
% The outcome: the sentence, the way to it, the main numbers.
j = 1 + strcmp(lang, 'en');
boxes = cell(1, numel(T.flow));
for k = 1:numel(T.flow)
    boxes{k} = sprintf('<span class="box %s">%s</span>', T.flow(k).state, text_(T.flow(k).(['text_' lang])));
end
tiles = cell(1, numel(T.tiles));
for k = 1:numel(T.tiles)
    t = T.tiles(k);
    change = '';
    if ~isempty(t.change{j})
        change = [' · ' text_(t.change{j})];
    end
    tiles{k} = sprintf(['<div class="tile"><div class="name">%s</div><div class="now">%s</div>' ...
        '<div class="was">%s%s</div></div>'], text_(t.(['label_' lang])), text_(t.new{j}), ...
        text_(sprintf(gbd.ui.str('comparepage_was', lang), t.old{j})), change);
end
s = sprintf('<div class="card"><p class="big">%s</p><div class="flow">%s</div><div class="tiles">%s</div></div>', ...
    text_(T.(['summary_' lang])), strjoin(boxes, '<span class="arrow">→</span>'), [tiles{:}]);
end

function s = stepsHtml(T, same, lang)
% The causes, numbered, each question with its answers and how the app knows; same when the
% gearbox stayed.
heading = 'comparepage_steps';
if same
    heading = 'comparepage_steps_same';
end
items = cell(1, numel(T.steps));
for k = 1:numel(T.steps)
    x = T.steps(k);
    answers = cellfun(@(t) ['<p>' text_(t) '</p>'], x.(['text_' lang]), 'UniformOutput', false);
    items{k} = sprintf(['<div class="step"><div class="no">%d</div><div class="what"><h3>%s</h3>%s' ...
        '<p class="proof">%s</p></div></div>'], k, text_(x.(['title_' lang])), [answers{:}], ...
        text_(sprintf(gbd.ui.str('diff_doc_proof', lang), x.(['proof_' lang]))));
end
open = '';
if ~isempty(T.(['open_' lang]))
    lines = cellfun(@(t) ['<p>' text_(t) '</p>'], T.(['open_' lang]), 'UniformOutput', false);
    open = ['<div class="open">' lines{:} '</div>'];
end
s = sprintf('<h2>%s</h2><div class="card">%s</div>%s', text_(gbd.ui.str(heading, lang)), [items{:}], open);
end

function h = stepsHeight(T, lang, width)
% About how tall the causes are: their letters at 6.6 pixels over the width.
h = 60;
for x = T.steps
    h = h + 60 + sum(cellfun(@(t) 8 + 20 * ceil(6.6 * numel(t) / max(width - 90, 200)), x.(['text_' lang])));
end
end

function s = tablesHtml(tables, lang)
% Tables with their headings and notes; a bar in the column of the number it shows.
j = 1 + strcmp(lang, 'en');
parts = cell(1, numel(tables));
for n = 1:numel(tables)
    t = tables(n);
    kinds = {t.W.type};
    plain = find(~ismember(kinds, {'group', 'note'}));
    group = find(strcmp(kinds, 'group'), 1);
    note = find(strcmp(kinds, 'note'), 1);
    barred = 0;
    if ~isempty(t.bar)
        barred = plain(find(strcmp(kinds(plain), 'number'), 1, 'last'));
    end
    head = arrayfun(@(w) sprintf('<th class="%s">%s</th>', w.type, text_(w.(['label_' lang]))), t.W(plain), ...
        'UniformOutput', false);
    if barred
        head{end + 1} = '<th></th>'; %#ok<AGROW>
    end
    wide = numel(plain) + (barred > 0);
    rows = cell(1, size(t.data, 1));
    last = '';
    for k = 1:numel(rows)
        lead = '';
        if ~isempty(group) && ~strcmp(last, t.data{k, group}{j})
            last = t.data{k, group}{j};
            lead = sprintf('<tr class="group"><td colspan="%d">%s</td></tr>', wide, text_(last));
        end
        cells = arrayfun(@(c) sprintf('<td class="%s%s">%s</td>', kinds{c}, whole(t.data{k, c}{j}), ...
            text_(t.data{k, c}{j})), plain, 'UniformOutput', false);
        if barred
            cells{end + 1} = barHtml(t.bar(k)); %#ok<AGROW>
        end
        under = '';
        if ~isempty(note) && ~isempty(t.data{k, note}{j})
            under = sprintf('<tr class="under"><td colspan="%d">%s</td></tr>', wide, text_(t.data{k, note}{j}));
        end
        rows{k} = [lead '<tr>' cells{:} '</tr>' under];
    end
    parts{n} = sprintf(['<h2>%s</h2><div class="card"><table><thead><tr>%s</tr></thead><tbody>%s</tbody></table>' ...
        '<p class="note">%s</p></div>'], text_(t.(['title_' lang])), [head{:}], [rows{:}], text_(t.(['note_' lang])));
end
s = [parts{:}];
end

function s = whole(text)
% A short number stays on one line, its sign with it.
s = '';
if numel(text) < 14
    s = ' whole';
end
end

function s = barHtml(x)
% A bar from the middle: heavier to the right, lighter to the left.
side = 'left:50%';
kind = 'up';
if x < 0
    side = 'right:50%';
    kind = 'down';
end
s = sprintf('<td class="barcell"><div class="bar"><span class="%s" style="%s;width:%.1f%%"></span></div></td>', ...
    kind, side, 50 * abs(x));
end

function s = text_(t)
% A text as it is: its symbols are in their plain form already.
s = gbd.ui.esc(t);
end

function s = css()
s = ['h2{font-size:15px;margin:10px 0 6px}h3{font-size:13.5px;margin:0 0 4px;color:#1d2733}p{margin:0 0 6px}' ...
    '.card{background:#fff;border:1px solid #dfe4ea;border-radius:8px;padding:12px 14px;margin-bottom:8px}' ...
    '.big{font-size:18px;font-weight:600;line-height:1.35;margin-bottom:12px}' ...
    '.flow{display:flex;flex-wrap:wrap;align-items:center;gap:6px 8px;margin-bottom:12px}' ...
    '.box{border:1px solid #c9d3df;border-radius:6px;padding:5px 10px;background:#f6f8fb}' ...
    '.box.input{border-color:#8fb1da;background:#eaf2fb}.box.finding{border-color:#e6a49c;background:#fdecea;color:#b42318}' ...
    '.box.pass{border-color:#9fd3b5;background:#e3f6ea;color:#16794a}' ...
    '.box.result{border-color:#1b5ca8;background:#1b5ca8;color:#fff;font-weight:600}.arrow{color:#5b6675}' ...
    '.tiles{display:flex;flex-wrap:wrap;gap:10px}.tile{flex:1 1 150px;border-top:3px solid #dfe4ea;padding:6px 2px 0}' ...
    '.tile .name{color:#5b6675;font-size:12px}.tile .now{font-size:20px;font-weight:600}.tile .was{color:#5b6675;font-size:12px}' ...
    '.step{display:flex;gap:12px;padding:8px 0;border-bottom:1px solid #eef0f3}.step:last-child{border-bottom:0}' ...
    '.no{flex:0 0 24px;height:24px;border-radius:12px;background:#1b5ca8;color:#fff;font-weight:600;text-align:center;' ...
    'line-height:24px}.what{flex:1;max-width:900px}.proof,.note{color:#5b6675;font-size:12px;margin:4px 0 0}' ...
    'h3.next{margin-top:12px}ul{margin:2px 0 8px;padding-left:20px}.open{border:1px solid #e8d5a3;background:#fff9e8;border-radius:8px;padding:8px 14px 2px}' ...
    'table{border-collapse:collapse;width:100%}th{text-align:left;font-weight:600;color:#5b6675;font-size:12px;' ...
    'border-bottom:1px solid #d5dae1;padding:4px 8px}td{padding:4px 8px;border-bottom:1px solid #eef0f3;vertical-align:top}' ...
    '.number.whole{white-space:nowrap}.number{text-align:right;font-variant-numeric:tabular-nums}tr.group td{font-weight:600;background:#f6f8fb;color:#3b4654}' ...
    'tr.under td{color:#5b6675;font-size:12px;padding-top:0}.barcell{width:26%;min-width:90px}' ...
    '.bar{position:relative;height:14px;margin-top:3px;border-left:0;background:linear-gradient(#9aa5b3,#9aa5b3) center/1px 100% no-repeat}' ...
    '.bar span{position:absolute;top:1px;height:12px;border-radius:2px}.up{background:#d55e00}.down{background:#0072b2}'];
end

function tf = offers(ctx, name)
% Whether the context has the method; ismethod does not see the hidden ones of the window.
tf = any(strcmp({metaclass(ctx).MethodList.Name}, name));
end
