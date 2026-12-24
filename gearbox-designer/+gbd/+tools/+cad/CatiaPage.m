classdef (Abstract) CatiaPage < gbd.tools.cad.PlanPage
%CATIAPAGE A CAD page that runs a job in CATIA: what all of them have in common.
%   P@gbd.tools.cad.CatiaPage(parent, ctx, id, intro, opts) in the constructor of a page. Work
%   gets three rows: Tabs, a tab group the page fills, below it Message, a line that tells
%   what the last button did and is seen on every tab, and BoxNote, which says that the
%   accessory gearbox is not among the parts while it has not been calculated. The rows a page
%   builds with these:
%     folderRow(P, g)   the output folder with its buttons
%     linkRow(P, g)     whether CATIA answers, with the button that asks
%   CATIA is asked when the page opens for the first time and by its button, never at other
%   times, and it is never started. The buttons run and stop belong to the page.
%
%   opts, every field optional, for the tests: probe, run, export and staging in the place of
%   gbd.cad.probe, gbd.cad.runJob, gbd.cad.runExport and the working folder of
%   gbd.cad.writeJob.
%
%   Methods beside those of gbd.tools.cad.PlanPage:
%     setFolder(P, folder)     the output folder
%     check(P)                 asks CATIA for an answer
%     tf = writeScripts(P)     a new job folder with its scripts; false with a message that
%                              says why not
%     stopRun(P)               ends the job after the script that is running
%   and for the pages
%     working(P, fcn)          fcn() with the buttons off and stop on
%     o = jobOptions(P, o)     progress, cancel and lang for gbd.cad.runJob in o
%     tf = hasJob(P)           a job of the parts as they are now, written when there is none
%     say(P, tone, key, ...)   the message, in the language of the window
%     showButtons(P)           which buttons can be pressed; a page adds its own to it

    properties (SetAccess = protected)
        Tabs
        Message                 % what the last button did
        BoxNote                 % that the accessory gearbox is missing
        FolderField
        LinkLabel               % whether CATIA answers
        Buttons = struct()      % folder, open, check here; run, stop and others of the page
        Link = []               % the last gbd.cad.probe result
    end

    properties (Access = protected)
        Opts
        Busy = false            % a job is running
        Cancelled = false
    end

    properties (Access = private)
        MessageFcn = []         % the message as a function of the language
    end

    properties (Constant, Access = private)
        QUICK_S = 3             % time limit [s] of the look for CATIA when the page opens
    end

    methods
        function P = CatiaPage(parent, ctx, id, intro, opts)
            P@gbd.tools.cad.PlanPage(parent, ctx, id, intro);
            P.Opts = struct('probe', @gbd.cad.probe, 'run', @gbd.cad.runJob, 'export', @gbd.cad.runExport, ...
                'staging', '');
            for f = reshape(fieldnames(opts), 1, [])
                P.Opts.(f{1}) = opts.(f{1});
            end
            set(P.Work, 'RowHeight', {'1x', 0, 0}, 'ColumnWidth', {'1x'});
            P.Tabs = uitabgroup(P.Work);
            P.Message = label(P, P.Work);
            P.BoxNote = label(P, P.Work, 'cadpages_box_missing');
        end

        function shown(P, isShown)
            shown@gbd.tools.cad.PlanPage(P, isShown);
            if isShown && isempty(P.Link) && isfield(P.Buttons, 'check')
                look(P, struct('timeout_s', P.QUICK_S));
            end
        end

        function relabel(P)
            relabel@gbd.tools.cad.PlanPage(P);
            showMessage(P);
            showLink(P);
        end

        function setFolder(P, folder)
            setRoot(state(P), P.Ctx, folder);
            P.FolderField.Value = rootOf(state(P), P.Ctx);
        end

        function check(P)
            look(P, struct());
        end

        function stopRun(P)
            P.Cancelled = true;
            say(P, 'info', 'cadpages_stopping');
        end

        function tf = writeScripts(P)
            tf = false;
            S = state(P);
            if isempty(S.Plan.parts)
                say(P, 'error', 'cadpages_no_parts');
                return
            end
            bad = notScriptable(S);
            if ~isempty(bad)
                say(P, 'error', 'cadpages_not_scriptable', {strjoin(bad(:, 1), ', '), strjoin(bad(:, 2), ', ')}, ...
                    {strjoin(bad(:, 3), ', '), strjoin(bad(:, 4), ', ')});
                return
            end
            root = rootOf(S, P.Ctx);
            if isempty(root)
                root = chooseFolder(P);
                if isempty(root)
                    return
                end
            end
            try
                writeJob(S, root, struct('staging', P.Opts.staging, 'lang', language(P.Ctx)));
            catch err
                switch err.identifier
                    case 'gbd:cad:staging'
                        say(P, 'error', 'cadpages_as_given', halves(err.message, newline));
                    case 'gbd:io:write'
                        say(P, 'error', 'cadpages_write_failed', root);
                    otherwise
                        rethrow(err);
                end
                return
            end
            tf = true;
            [~, why] = gbd.cad.lostScripts(S.Job);
            if isempty(why{1})
                say(P, 'ok', 'cadpages_written', numel(S.Job.scripts), S.Job.user);
            else
                say(P, 'warning', 'cadpages_written_lost', why, S.Job.user);
            end
            refresh(P);
        end
    end

    methods (Access = protected)
        % ------------------------------------------------------------ what a page is built of

        function folderRow(P, g)
            r = row(P, g, {'fit', '1x', 'fit', 'fit'});
            h = label(P, r, 'cadpages_folder');
            h.WordWrap = 'off';
            P.FolderField = uieditfield(r, 'text', 'Editable', 'off');
            bindText(P, P.FolderField, 'Placeholder', 'ui_out_folder_none');
            P.Buttons.folder = button(P, r, 'ui_out_choose', 'cadpages_folder_tip', @() chooseFolder(P));
            P.Buttons.open = button(P, r, 'cadpages_open_folder', '', @() winopen(state(P).Job.user));
        end

        function linkRow(P, g)
            r = row(P, g, {'fit', '1x'});
            P.Buttons.check = button(P, r, 'cadpages_check', 'cadpages_check_tip', @() check(P));
            P.LinkLabel = label(P, r);
        end

        function b = mainButton(P, parent, key, fcn)
            b = button(P, parent, key, '', fcn);
            set(b, 'FontWeight', 'bold', 'BackgroundColor', P.BLUE, 'FontColor', P.WHITE);
        end

        % ------------------------------------------------------------ CATIA and the job

        function look(P, opts)
            P.LinkLabel.Text = gbd.ui.str('cadpages_link_asking', language(P.Ctx));
            P.LinkLabel.FontColor = P.MUTED;
            drawnow limitrate
            c = P.Opts.probe(opts);
            if ~isvalid(P)
                return
            end
            P.Link = c;
            if isprop(P.Ctx, 'StatusSlots')
                gbd.tools.cad.catiaSlot(P.Ctx, c);
            end
            showButtons(P);
        end

        function showLink(P)
            if isempty(P.LinkLabel)
                return
            end
            lang = language(P.Ctx);
            text = gbd.ui.str('cadpages_link_unknown', lang);
            color = P.MUTED;
            if ~isempty(P.Link)
                text = strtrim([P.Link.(['msg_' lang]) ' ' P.Link.(['action_' lang])]);
                color = P.AMBER;
                if strcmp(P.Link.state, 'connected')
                    color = P.GREEN;
                end
            end
            P.LinkLabel.Text = text;
            P.LinkLabel.FontColor = color;
            if isfield(P.Buttons, 'run')
                P.Buttons.run.Tooltip = text;
                if isequal(color, P.GREEN)
                    P.Buttons.run.Tooltip = gbd.ui.str(runTip(P), lang);
                end
            end
        end

        function key = runTip(~)
            % The tooltip of the button run once CATIA answers.
            key = 'cadpages_run_tip';
        end

        function tf = answers(P)
            tf = ~isempty(P.Link) && strcmp(P.Link.state, 'connected');
        end

        function showButtons(P)
            on = @(tf) matlab.lang.OnOffSwitchState(tf);
            S = state(P);
            some = ~isempty(S.Plan) && ~isempty(S.Plan.parts) && ~P.Busy;
            enable = struct('write', some, 'run', some && answers(P), 'stop', P.Busy, 'check', ~P.Busy, ...
                'folder', ~P.Busy, 'open', ~isempty(S.Job) && isfolder(S.Job.user));
            for b = reshape(fieldnames(enable), 1, [])
                if isfield(P.Buttons, b{1})
                    P.Buttons.(b{1}).Enable = on(enable.(b{1}));
                end
            end
            if ~isempty(P.FolderField)
                P.FolderField.Value = rootOf(S, P.Ctx);
            end
            missing = ~isempty(S.Plan) && any(strcmp({S.Plan.findings.code}, 'agb_missing'));
            heights = {0, 'fit'};
            P.Work.RowHeight{3} = heights{1 + missing};
            P.BoxNote.Visible = on(missing);
            showLink(P);
        end

        function tf = hasJob(P)
            S = state(P);
            tf = isCurrent(S) && numel(S.Job.plan.parts) == numel(S.Plan.parts) || writeScripts(P);
        end

        function working(P, fcn)
            P.Busy = true;
            P.Cancelled = false;
            showButtons(P);
            done = onCleanup(@() ended(P));
            fcn();
            clear done
        end

        function o = jobOptions(P, o)
            o.progress = @(i, n, file) progress(P, i, n, file);
            o.cancel = @() cancelled(P);
            o.lang = language(P.Ctx);
        end

        function folder = chooseFolder(P)
            folder = char(chooseOutputFolder(P.Ctx));
            if ~isempty(folder)
                setFolder(P, folder);
            end
        end

        function key = progressKey(~, file)
            % What the line says while a script runs, with the places i, n and its name.
            key = 'cadpages_running';
            if startsWith(file, 'aktar-')
                key = 'cadrun_exporting';
            elseif strcmp(file, 'kontrol.vbs')
                key = 'cadrun_reopening';
            end
        end

        % ------------------------------------------------------------ the message

        function say(P, tone, key, varargin)
            % The line below the tabs and the status bar of the window.
            text = gbd.calc.shared.say(key, varargin{:});
            colors = struct('ok', P.GREEN, 'info', P.INK, 'warning', P.AMBER, 'error', P.RED);
            P.MessageFcn = @(lang) text{1 + strcmp(lang, 'en')};
            P.Message.FontColor = colors.(tone);
            showMessage(P);
            if strcmp(tone, 'warning')
                tone = 'info';
            end
            setStatus(P.Ctx, P.Message.Text, tone);
        end
    end

    methods (Access = private)
        function showMessage(P)
            if ~isempty(P.MessageFcn)
                P.Message.Text = P.MessageFcn(language(P.Ctx));
                P.Work.RowHeight{2} = 'fit';
            end
        end

        function progress(P, i, n, file)
            if isvalid(P)
                say(P, 'info', progressKey(P, file), i, n, regexprep(file, '^aktar-|\.vbs$', ''));
                drawnow
            end
        end

        function tf = cancelled(P)
            drawnow
            tf = ~isvalid(P) || P.Cancelled;
        end

        function ended(P)
            if isvalid(P)
                P.Busy = false;
                showButtons(P);
            end
        end
    end
end

function t = halves(message, mark)
% A message that holds both languages, {tr, en}.
t = strsplit(message, mark);
t = t([1 end]);
end
