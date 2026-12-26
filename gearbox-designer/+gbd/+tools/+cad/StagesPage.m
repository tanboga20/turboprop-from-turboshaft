classdef StagesPage < gbd.tools.cad.CatiaPage
%STAGESPAGE The page of the tool Assembly stages (Montaj aşamaları), cad.stages.
%   P = gbd.tools.cad.StagesPage(parent, ctx)
%   P = gbd.tools.cad.StagesPage(parent, ctx, opts)   opts of gbd.tools.cad.CatiaPage; pictures
%                                                     in the place of gbd.cad.stagePictures
%
%   The order in which the gearbox is put together (gbd.cad.assemblySequence). Its tabs:
%     Steps      the list of the steps; for the one chosen the 3-D picture, in which the new
%                part moves to its place (gbd.cad.StageView), how it is joined, the numbers,
%                the checks and what is needed (gbd.cad.assemblyStepInfo)
%     Sheet      the assembly sheet as a PDF, a page per step (gbd.report.assemblyInstructions),
%                and the pictures of the steps from CATIA for it
%     How to use it
%   A number a step lacks is named as not calculated, and a button leads to the page that
%   calculates it. The calculators keep one calculation each: the step takes it only when it
%   was made for this joint.
%
%   Besides the methods of gbd.tools.cad.CatiaPage:
%     goTo(P, k)       step k with its parts in place
%     play(P)          plays from the step shown to the last one; pressed again it pauses
%     saveSheet(P)     the PDF, in a file the user picks
%     runInCatia(P)    the pictures of the steps, the assembly built first when it is missing

    properties (SetAccess = private)
        Step = 0
        StepTable
        View = []               % gbd.cad.StageView
        Axes
        TitleLabel
        HowLabel
        FactTable
        CheckTable
        NeedLabel
        MissingLabel
        Speed
        Playing = false
        S = []                  % the steps
        I = []                  % what they say
    end

    properties (Access = private)
        Drawn = {}              % the plan the picture was made of
        Tool = ''               % the page of a value that is missing
    end

    properties (Constant, Access = private)
        SECONDS = struct('slow', 3, 'normal', 1.6, 'fast', 0.7)     % a step, for the look only
        FRAMES = 14
    end

    methods
        function P = StagesPage(parent, ctx, opts)
            if nargin < 3
                opts = struct();
            end
            P@gbd.tools.cad.CatiaPage(parent, ctx, 'cad.stages', 'cadstage_intro', opts);
            if ~isfield(P.Opts, 'pictures')
                P.Opts.pictures = @gbd.cad.stagePictures;
            end
            build(P);
            readPlan(P);
        end

        function shown(P, isShown)
            if ~isShown
                P.Playing = false;
            end
            shown@gbd.tools.cad.CatiaPage(P, isShown);
        end

        function goTo(P, k)
            if isempty(P.S)
                return
            end
            P.Step = min(max(k, 1), numel(P.S));
            show(P.View, P.Step);
            showStep(P);
        end

        function play(P)
            if P.Playing || isempty(P.S)
                P.Playing = false;                       % the loop below sees it and ends
                return
            end
            P.Playing = true;
            showButtons(P);
            if P.Step == numel(P.S)
                P.Step = 0;
            end
            while isvalid(P) && P.Playing && P.Step < numel(P.S)
                P.Step = P.Step + 1;
                showStep(P);
                for t = linspace(0, 1, P.FRAMES)
                    show(P.View, P.Step, t);
                    drawnow
                    pause(0.6 * P.SECONDS.(P.Speed.Value) / P.FRAMES);
                    if ~isvalid(P) || ~P.Playing
                        break
                    end
                end
                if isvalid(P) && P.Playing
                    pause(0.4 * P.SECONDS.(P.Speed.Value));
                end
            end
            if isvalid(P)
                P.Playing = false;
                show(P.View, P.Step);
                showButtons(P);
            end
        end

        function saveSheet(P)
            lang = language(P.Ctx);
            file = askSaveFile(P.Ctx, '.pdf', [gbd.ui.str('cadstage_sheet_file', lang) '.pdf']);
            if isempty(file)
                return
            end
            say(P, 'info', 'cadstage_sheet_running');
            drawnow
            o = struct('print', @(html, pdf) printPdf(P.Ctx, html, pdf), 'pictures', {pictures(P)});
            [ok, why, html] = gbd.report.assemblyInstructions(state(P).Plan, P.S, P.I, file, lang, o);
            if ok
                say(P, 'ok', 'cadstage_sheet_done', file);
            elseif strcmp(why, 'no_edge')
                say(P, 'warning', 'cadstage_sheet_no_edge', html);
            else
                say(P, 'warning', 'cadstage_sheet_failed', html);
            end
        end

        function runInCatia(P)
            S = state(P);
            if isempty(P.S)
                say(P, 'error', 'cadstage_incomplete');
                return
            end
            if ~isCurrent(S, 'assembly') && ~writeScripts(P)
                return
            end
            V = [];
            working(P, @() take());
            if ~isvalid(P)
                return
            end
            if isempty(V)
                say(P, 'warning', 'cadpages_as_given', S.Stopped);
            elseif isempty(V.files)
                say(P, 'warning', 'cadpages_as_given', {V.reason_tr, V.reason_en});
            else
                say(P, 'ok', 'cadstage_capture_done', numel(V.files), V.folder);
            end

            function take()
                if ~isBuilt(S)
                    runJob(S, jobOptions(P, struct()), P.Opts.run);
                    if ~isvalid(P) || S.Ended || (~isempty(S.Stopped{1}) && ~isBuilt(S))
                        return
                    end
                end
                V = P.Opts.pictures(S.Job);
            end
        end

        function delete(P)
            P.Playing = false;
        end
    end

    methods (Access = protected)
        function refresh(P)
            Q = state(P).Plan;
            lang = language(P.Ctx);
            if ~isequaln(P.Drawn, {Q})
                P.Playing = false;
                P.S = gbd.cad.assemblySequence(Q);
                P.Step = 0;
                P.View = [];
                cla(P.Axes);
                if ~isempty(P.S)
                    P.View = gbd.cad.StageView(P.Axes, Q, P.S);
                    P.Step = 1;
                end
                P.Drawn = {Q};
            end
            P.I = [];
            if ~isempty(P.S)
                P.I = gbd.cad.assemblyStepInfo(P.S, Q, designResult(P.Ctx), calculated(P));
                P.StepTable.Data = [num2cell(1:numel(P.S)).', {P.I.(['title_' lang])}.'];
            else
                P.StepTable.Data = cell(0, 2);
            end
            P.Speed.Items = {gbd.ui.str('cadstage_slow', lang), gbd.ui.str('cadstage_normal', lang), gbd.ui.str('cadstage_fast', lang)};
            showStep(P);
            showButtons(P);
        end

        function key = runTip(~)
            key = 'cadstage_capture_what';
        end

        function showButtons(P)
            showButtons@gbd.tools.cad.CatiaPage(P);
            on = @(tf) matlab.lang.OnOffSwitchState(tf);
            some = ~isempty(P.S);
            P.Buttons.previous.Enable = on(some && ~P.Playing && P.Step > 1);
            P.Buttons.next.Enable = on(some && ~P.Playing && P.Step < numel(P.S));
            P.Buttons.play.Enable = on(some);
            keys = {'cadstage_play_button', 'cadstage_pause'};
            P.Buttons.play.Text = gbd.ui.str(keys{1 + P.Playing}, language(P.Ctx));
            P.Buttons.sheet.Enable = on(some && ~P.Busy && ~P.Playing);
            P.Buttons.run.Enable = on(some && ~P.Busy && answers(P));
        end
    end

    methods (Access = private)
        function build(P)
            t = uitab(P.Tabs, 'BackgroundColor', P.BG);
            bindText(P, t, 'Title', 'cadstage_tab_steps');
            g = uigridlayout(t, [1 3], 'ColumnWidth', {290, '1x', 380}, 'Padding', [10 10 10 10], ...
                'ColumnSpacing', 10, 'BackgroundColor', P.BG);
            P.StepTable = uitable(g, 'RowName', {}, 'FontSize', 12, 'SelectionType', 'row', 'Multiselect', 'off', ...
                'ColumnWidth', {34, '1x'}, 'SelectionChangedFcn', @(~, e) safely(P, @() chosen(P, e.Selection)));
            headings(P, P.StepTable, 'cadstage_col_', {'no', 'step'});
            m = uigridlayout(g, [3 1], 'RowHeight', {'1x', 26, 18}, 'Padding', [0 0 0 0], 'RowSpacing', 6, ...
                'BackgroundColor', P.BG);
            holder = uigridlayout(m, [1 1], 'Padding', [0 0 0 0], 'BackgroundColor', P.WHITE);
            P.Axes = uiaxes(holder);
            P.Axes.Toolbar.Visible = 'off';
            disableDefaultInteractivity(P.Axes);
            r = row(P, m, {'1x', 'fit', 'fit', 'fit', 'fit', 90, '1x'});
            uilabel(r, 'Text', '');
            P.Buttons.previous = button(P, r, 'cadstage_previous', '', @() goTo(P, P.Step - 1));
            P.Buttons.play = mainButton(P, r, 'cadstage_play_button', @() play(P));
            P.Buttons.next = button(P, r, 'cadstage_next', '', @() goTo(P, P.Step + 1));
            h = label(P, r, 'cadstage_speed');
            h.WordWrap = 'off';
            P.Speed = uidropdown(r, 'Items', {'slow', 'normal', 'fast'}, 'ItemsData', {'slow', 'normal', 'fast'}, 'Value', 'normal');
            bindText(P, P.Speed, 'Tooltip', 'cadstage_speed_tip');
            h = label(P, m, 'cadstage_picture_note');
            set(h, 'FontColor', P.FAINT, 'FontSize', 11);
            i = uigridlayout(g, [8 1], 'RowHeight', [repmat({'fit'}, 1, 7), {'1x'}], 'Padding', [0 0 6 0], ...
                'RowSpacing', 8, 'Scrollable', 'on', 'BackgroundColor', P.BG);
            P.TitleLabel = uilabel(i, 'WordWrap', 'on', 'FontWeight', 'bold', 'FontSize', 13, 'FontColor', P.INK, 'Text', '');
            P.HowLabel = label(P, i);
            P.FactTable = gbd.tools.TextTable(i, {'main', 'text'});
            P.CheckTable = gbd.tools.TextTable(i, {'main', 'text'});
            P.NeedLabel = label(P, i);
            P.MissingLabel = label(P, i, 'cadstage_missing');
            P.MissingLabel.FontColor = P.AMBER;
            P.Buttons.tool = uibutton(i, 'Text', '', 'ButtonPushedFcn', @(~, ~) safely(P, @() openTool(P.Ctx, P.Tool)));
            uilabel(i, 'Text', '');                     % an empty last row would spread the others

            [~, g] = tab(P, P.Tabs, 'cadstage_tab_output', {'fit', 'fit', 'fit', 'fit', 'fit', 'fit', '1x'});
            label(P, g, 'cadstage_sheet_what');
            r = row(P, g, {'fit', '1x'});
            P.Buttons.sheet = mainButton(P, r, 'cadstage_sheet', @() saveSheet(P));
            bindText(P, P.Buttons.sheet, 'Tooltip', 'cadstage_sheet_tip');
            label(P, g, 'cadstage_capture_what');
            folderRow(P, g);
            linkRow(P, g);
            r = row(P, g, {'fit', 'fit', '1x'});
            P.Buttons.run = button(P, r, 'cadstage_capture', '', @() runInCatia(P));
            P.Buttons.stop = button(P, r, 'cadpages_stop', 'cadpages_stop_tip', @() stopRun(P));
            uilabel(g, 'Text', '');                     % an empty last row would spread the others
            guide(P, P.Tabs, 'cadstage_guide_');
        end

        function chosen(P, r)
            if ~isempty(r) && ~P.Playing
                goTo(P, r(1));
            end
        end

        function showStep(P)
            lang = language(P.Ctx);
            P.Tool = '';
            [facts, checks] = deal(cell(0, 2));
            if isempty(P.I)
                P.TitleLabel.Text = gbd.ui.str('cadstage_incomplete', lang);
                [P.HowLabel.Text, P.NeedLabel.Text] = deal('');
            else
                q = P.I(P.Step);
                P.TitleLabel.Text = sprintf('%d. %s', P.Step, q.(['title_' lang]));
                P.HowLabel.Text = strjoin(q.(['how_' lang]), ' ');
                facts = rowsOf(q.facts, lang);
                checks = rowsOf(q.checks, lang);
                P.NeedLabel.Text = sprintf(gbd.ui.str('cadstage_tools', lang), q.(['tools_' lang]));
                tools = {q.facts.tool, q.checks.tool};
                tools = tools(~cellfun(@isempty, tools));
                if ~isempty(tools)
                    P.Tool = tools{1};
                    T = gbd.tools.catalog('All');
                    P.Buttons.tool.Text = sprintf(gbd.ui.str('cadstage_open_tool', lang), ...
                        T(strcmp({T.id}, P.Tool)).(['title_' lang]));
                end
                P.StepTable.Selection = P.Step;
                scroll(P.StepTable, 'row', P.Step);
            end
            value = gbd.ui.str('cadstage_col_value', lang);
            show(P.FactTable, {gbd.ui.str('cadstage_facts', lang), value}, facts);
            show(P.CheckTable, {gbd.ui.str('cadstage_checks', lang), value}, checks);
            has = matlab.lang.OnOffSwitchState(~isempty(P.Tool));
            [P.MissingLabel.Visible, P.Buttons.tool.Visible] = deal(has);
            if isfield(P.Buttons, 'run')
                showButtons(P);
            end
        end

        function c = calculated(P)
            c = struct();
            for name = {'bolt', 'shafthub', 'gearpair'}
                in = toolInputs(P.Ctx, ['calc.' name{1}]);
                out = toolResult(P.Ctx, ['calc.' name{1}]);
                if isstruct(in) && isstruct(out)
                    c.(name{1}) = struct('in', in, 'out', out);
                end
            end
        end

        function files = pictures(P)
            % The pictures CATIA has taken of these steps, {} without them.
            files = {};
            J = state(P).Job;
            if isempty(J) || ~isCurrent(state(P), 'assembly')
                return
            end
            A = assembly(state(P));
            want = fullfile(J.user, 'Aktarım', [A.normal.file '-asamalar'], compose('%02d.jpg', 1:numel(P.S)));
            if all(isfile(want))
                files = want;
            end
        end
    end
end

% ================================================================ local functions

function c = rowsOf(F, lang)
c = [reshape({F.(['label_' lang])}, [], 1), reshape({F.(['value_' lang])}, [], 1)];
if isempty(c)
    c = cell(0, 2);
end
end
