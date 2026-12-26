classdef EnginePage < gbd.tools.Page
%ENGINEPAGE The page of the tool Engine and mission (Motor ve görev), design.engine.
%   P = gbd.tools.design.EnginePage(parent, ctx) is the page of design.engine in parent,
%   the panel the shell gives it, with ctx the shell (GearboxDesigner), whose parameter
%   model it shows (inputModel: the registry, the definitions, the libraries). The shell
%   builds it with the window (it is the start tool) and refreshes it from the registry
%   after every change (refreshInputs, showRun); the rules of the inputs are the
%   window's and the registry's, the page only shows them and passes what the user
%   enters to the window (enterInput, chooseInput, chooseExample, choosePropeller);
%   an example replaces every input only after the window's
%   question on changed work (mayReplaceInputs; Vazgeç sets the list of examples back).
%
%   In a column of ENGINE_WIDTH pixels the three input steps of the parameter model
%   (gbd.params.Registry): 1 design drivers, 2 secondary data, 3 constraints and
%   objective, each a panel (StepPanels) with its status line (StepStatus), its inputs,
%   its derived values and a line of notes (MessageLabels); under each panel, outside
%   it so that its links work while the step is locked, the list of its conflicts
%   (ConflictViews). A step is open while the steps before it are complete. Every number
%   field (Fields) shows its unit (Units) and its live allowed range (Ranges,
%   gbd.params.rangeOf, rounded inward); the derived values are read-only, their
%   formula as the tooltip; the tooltip of an input, on its field and on its name, gives
%   its name with its symbol, what it is and where one finds it (dictionary rows
%   help_<id>), the source of its value, whether
%   the sizing reads it and the architectures that read it. A drop-down with drawings
%   (Pictures) shows that of the chosen option under it and opens all of them as cards in
%   place (gbd.tools.PictureChoice, data/choices). A field in conflict is
%   marked. A field that is not given shows in a word what the design takes instead (an
%   upper bound, a regulation, its own parts, no data), its tooltip in a sentence, and the
%   status of a complete step names the data it does without. The conflicts are listed in
%   red as links (gbd.ui.conflictHtml): a click on
%   an input shows its field (goToInput). At the start of step 1 the list of examples
%   (ExampleDropDown) and, under the engine, the list of propellers (PropellerDropDown).
%   Under the steps the status line of the run (StatusLabel), Compute (ComputeButton),
%   "Örnek yükle" (LoadExampleDropDown, every example of the library) and "Hepsini
%   temizle" (ClearAllButton).
%
%   The goal. What kind of design the app looks for is chosen before Compute, in a panel of its
%   own (GoalPanel): the goals as pictures (the input objective), how much heavier than the
%   lightest design it may be, in four steps or a number, and the conditions, all optional
%   (the inputs goal_*); those a goal does not read are not shown. The panel stands beside the
%   steps, and under step 3 where the page is narrow. A line over Compute (GoalLine) names the
%   goal and the conditions given; a press on it shows the panel.
%
%   Flat rating. Above step 1 a banner (FlatBanner) says, once the engine and the power
%   the aircraft needs are given, what the flat rating of the inputs is
%   (gbd.phys.flatRatingOf): 'recommended', the allowed range, the recommended rating
%   with its flat-rated power and the hottest day it holds it on, why it is the largest
%   (flat_rec_why), that hottest day marked when only the line below the corner gives it
%   (flat_banner_extrapolated), and "Önerileni uygula" (FlatApplyButton), which enters
%   the recommended rating with the source "öneri" (enterRecommended); 'insufficient',
%   the most the engine gives on the hottest day (rounded down, as the allowed range of
%   the power needed shows it) against the power needed, with what resolves it as the
%   conflict of the power needed words it: each input a link with the direction and its
%   bound, but not the take-off power or corner of an engine from the library (its
%   certified data), then a more powerful engine;
%   'needs_hot_day', links to the hottest day and the airfield. No banner without the
%   engine or the power needed, nor when no rating is needed. Its text (FlatBannerText,
%   HTML) adds the chosen rating and the notes that apply (gbd.ui.flatRatingRows). The
%   panel "Flat rating nedir?" (FlatPanel, gbd.tools.design.FlatRatingPanel) shows in
%   the column beside the steps, closed at the start, opened by its button in the
%   banner and under the rating's field in step 1 (FlatWhatButtons).
%
%   Besides the methods of gbd.tools.Page:
%     refreshInputs(P, notes) every field, range, step and conflict list from the
%                             registry, notes the note under each step (1x3 cell: '',
%                             text, or @(lang) text)
%     showRun(P, ready, busy, text, color)   Compute on when ready, the reset buttons
%                             off while busy, the status line of the run text in color
%     tf = focusField(P, id)  the field of input id shown as a conflict's link shows it:
%                             its step opened when it is locked (while the inputs stay
%                             as they are), scrolled into view, the focus in it (in a
%                             visible window), the field and its range highlighted for
%                             about three seconds (Highlighted); false for an id that is
%                             no input
%     setLists(P, example, propeller)   the lists of examples and propellers set to an
%                             id ('' for their prompt); [] leaves a list as it is
%     inputsReset(P)          no highlight, no step opened from a conflict
%     showFlatPanel(P, tf)    the panel "Flat rating nedir?" opened (true) or closed
%   relabel writes the bound texts again; the shell then refreshes the fields (and with
%   them the banner and the panel, whose texts are written there).
%   Hidden, for the tests: flatLink(P, id), a click on the link of input id in the
%   banner (goToInput).

    properties (Constant)
        ENGINE_WIDTH = 560      % the column of the input steps, pixels
        LIBRARY_BY = struct('engine', {{'real', 'power', 'turbine'}}, ...   % the classes of the
            'propeller', {{'power', 'blades', 'material'}})                 % lists (gbd.lib.classes)
    end

    properties (SetAccess = private)
        StepPanels              % 1x3 uipanel, one per input step
        StepStatus              % 1x3 uilabel (HTML): complete, missing inputs, conflict or locked
        MessageLabels           % 1x3 uilabel: notes on what a field could not take (red)
        ConflictViews           % 1x3 uihtml: the conflicts of the step's inputs, as links
        Fields = struct()       % id -> edit field or drop-down of each parameter
        Pictures = struct()     % id -> the options of a drop-down as drawings, under it
                                % (gbd.tools.PictureChoice)
        Names = struct()        % id -> name label of each input
        Units = struct()        % id -> unit label of each number parameter
        Ranges = struct()       % id -> live range label of each number input
        PropellerDropDown       % propeller library (not a parameter)
        ExampleDropDown         % example library (not a parameter)
        LibraryNotes = struct() % engine, propeller -> the sentences under its list
        LibraryBy = struct()    % engine, propeller -> what its list is sorted into classes by
        StatusLabel             % state of the run, under the Compute button
        ComputeButton
        LoadExampleDropDown     % "Örnek yükle": an example of the library in a fresh window
        ClearAllButton          % "Hepsini temizle": a fresh window, after asking
        Highlighted = ''        % id of the field highlighted from a conflict, '' for none
        GoalPanel               % the goal and its conditions
        GoalLine                % gbd.tools.HtmlPart: the goal over Compute
        GoalNote                % why a goal was not taken
        MassSteps               % gbd.tools.HtmlPart: how much heavier it may be, as buttons
        FlatBanner              % the banner of the flat rating above step 1 (a grid)
        FlatBannerText          % its text (uihtml), its inputs links
        FlatApplyButton         % "Önerileni uygula"
        FlatWhatButtons         % 1x2 "Flat rating nedir?": in the banner, under the field
        FlatPanel               % the panel "Flat rating nedir?" (FlatRatingPanel)
        DataPanel               % the engine's own data (gbd.tools.design.EngineDataPanel)
    end

    properties (Access = private)
        Model                   % the window's model: Reg, Defs, Engines, Propellers,
                                % Examples, ReadBy (inputModel)
        PageGrid                % the steps and what stands beside them
        GoalCell                % the cell beside the steps the goal's panel stands in
        GoalGrid                % the grid of that panel
        GoalRows = struct()     % id -> the grid row of an input of the goal
        StepsGrid               % the scrollable grid of the three steps
        StepGrids               % 1x3 grid of each step panel
        MessageRows = [0 0 0]   % row of the message label in each step grid
        Notes = {[], [], []}    % the notes under the steps last shown
        HighlightTimer = []     % ends the highlight of a field
        Origins = struct('id', {}, 'value', {}, 'origin', {}, 'source', {})   % gbd.lib.origins
        UnlockedStep = 0        % a locked step opened from a conflict, while the
        UnlockedRevision = NaN  % inputs are those it was opened with
        Explained = struct()    % Registry.explain of each conflict, per id, while the
        ExplainedRevision = NaN % inputs are those of this revision
        LibraryShown = struct() % what the library lists and their sentences were written for
        ShownPropeller = ''     % the propeller its list shows, '' for the prompt
        Flat = []               % gbd.phys.flatRatingOf of the inputs last shown
        ShownExample = ''       % the example the list was last set to ('' its prompt)
    end

    properties (Constant, Access = private)
        BG = [0.957 0.965 0.976]            % the background of the window (#f4f6f9)
        CONFLICT_BG = [0.992 0.925 0.918]   % field in conflict (#fdecea)
        READONLY_BG = [0.945 0.953 0.965]   % derived value (#f1f3f6)
        BANNER_BG = [0.918 0.949 0.984]     % the flat rating banner (#eaf2fb)
        BANNER_STOP_BG = [0.992 0.925 0.918]    % the banner of an engine that falls short
        % derived values that are not known until an optional input is given (the torque
        % limit, the power the aircraft needs, the data of the 1P moment): "girilmedi" while
        % so, not a dash
        WAITING = {'T_lim_rated_Nm', 'flat_pct_max', 'M_1P_use_Nm'}
    end

    methods
        function P = EnginePage(parent, ctx)
            P@gbd.tools.Page(parent, ctx, 'design.engine');
            P.Model = inputModel(ctx);
            page = uigridlayout(parent, [1 2], 'ColumnWidth', {P.ENGINE_WIDTH, '1x'}, ...
                'Padding', [0 0 0 0], 'ColumnSpacing', 0, 'BackgroundColor', P.BG);
            P.PageGrid = page;
            left = uigridlayout(page, [2 1], 'RowHeight', {'1x', 'fit'}, 'Padding', [0 0 0 0], ...
                'RowSpacing', 0, 'BackgroundColor', P.WHITE);
            % the banner of the flat rating (row 1, no height while hidden), then each
            % step's panel and the list of its conflicts (rowOf; a list without conflicts
            % has no height, its spacing keeping 10 px between panels), the engine's own
            % data after step 1, the goal on a narrow page last
            steps = uigridlayout(left, [9 1], 'RowHeight', {0, 'fit', 0, 24, 'fit', 0, 'fit', 0, 0}, ...
                'Scrollable', 'on', 'Padding', [12 12 10 8], 'RowSpacing', 5, 'BackgroundColor', P.WHITE);
            P.StepsGrid = steps;
            P.FlatWhatButtons = gobjects(1, 2);
            createBanner(P, steps);
            P.FlatPanel = gbd.tools.design.FlatRatingPanel(page, @() showFlatPanel(P, false));
            P.FlatPanel.Root.Layout.Row = 1;
            P.FlatPanel.Root.Layout.Column = 2;
            P.StepPanels = gobjects(1, 3);
            P.StepStatus = gobjects(1, 3);
            P.MessageLabels = gobjects(1, 3);
            P.ConflictViews = gobjects(1, 3);
            P.StepGrids = gobjects(1, 3);
            for k = 1:3
                createStep(P, steps, k);
            end
            P.DataPanel = gbd.tools.design.EngineDataPanel(steps, ctx);
            place(P.DataPanel.Part.Component, 4, 1);
            createGoal(P, page);
            run = uigridlayout(left, [3 1], 'RowHeight', {'fit', 'fit', 44}, 'Padding', [12 8 12 12], ...
                'RowSpacing', 8, 'BackgroundColor', P.WHITE);
            P.GoalLine = gbd.tools.HtmlPart(run, @(~) showGoal(P));
            P.StatusLabel = uilabel(run, 'Text', '', 'WordWrap', 'on', 'FontSize', 12.5, ...
                'VerticalAlignment', 'top');
            buttons = uigridlayout(run, [1 3], 'ColumnWidth', {'1x', 170, 'fit'}, ...
                'Padding', [0 0 0 0], 'ColumnSpacing', 8, 'BackgroundColor', P.WHITE);
            P.ComputeButton = uibutton(buttons, 'FontSize', 15, 'FontWeight', 'bold', ...
                'BackgroundColor', P.BLUE, 'FontColor', P.WHITE, 'Enable', 'off', ...
                'ButtonPushedFcn', @(~, ~) compute(ctx));
            bindText(P, P.ComputeButton, 'Text', 'ui_compute');
            P.LoadExampleDropDown = uidropdown(buttons, 'FontSize', 12.5, ...
                'ValueChangedFcn', @(~, ~) onLoadExample(P));
            bindText(P, P.LoadExampleDropDown, 'Tooltip', 'ui_tip_load_example');
            P.ClearAllButton = uibutton(buttons, 'FontSize', 12.5, ...
                'ButtonPushedFcn', @(~, ~) onClearAll(P));
            bindText(P, P.ClearAllButton, 'Text', 'ui_reset_blank');
            bindText(P, P.ClearAllButton, 'Tooltip', 'ui_tip_reset_blank');
        end

        function delete(P)
            stopTimer(P.HighlightTimer);
        end

        function refreshInputs(P, notes)
            % Every view of the inputs from the registry: the fields (a highlight lasts
            % its time), then each step with its note and conflicts.
            P.Notes = notes;
            reg = P.Model.Reg;
            C = reg.conflicts();
            complete = arrayfun(@(k) reg.stepComplete(k), 1:3);
            open = [true, complete(1), all(complete(1:2))];
            readOrigins(P);
            refreshLibrary(P);
            for d = P.Model.Defs
                refreshField(P, d, any(strcmp({C.id}, d.id)));
            end
            if ~isempty(P.Highlighted)
                setIf(P.Fields.(P.Highlighted), 'BackgroundColor', P.HIGHLIGHT_COLOR);
            end
            for k = 1:3
                refreshStep(P, k, open, complete, C);
            end
            show(P.DataPanel, reg, language(P.Ctx));
            refreshFlat(P);
            refreshGoal(P);
        end

        function showGoal(P)
            % The goal and its conditions brought into view, as a press on the line over Compute.
            showFlatPanel(P, false);
            if P.GoalPanel.Parent == P.StepsGrid
                scroll(P.StepsGrid, P.GoalPanel);
            else
                scroll(P.GoalGrid, 'top');
            end
        end

        function takeGoal(P, v)
            % A goal chosen on its card; one this version cannot search for is not taken.
            lang = language(P.Ctx);
            [out, why] = gbd.tools.design.missingGoals(lang);
            at = strcmp(out, v);
            if any(at)
                P.GoalNote.Text = why{at};
                show(P.Pictures.objective, char(P.Model.Reg.value('objective')), lang);
                return
            end
            chooseInput(P.Ctx, 'objective', v);
        end

        function takeMass(P, v)
            % How much heavier the design may be: '10', '25', '50' [%] or 'free'.
            if strcmp(v, 'free')
                enterInputs(P.Ctx, struct('goal_mass_mode', 'free'));
            else
                enterInputs(P.Ctx, struct('goal_mass_mode', 'limited', 'goal_mass_pct', str2double(v)));
            end
        end

        function showFlatPanel(P, tf)
            % The panel "Flat rating nedir?" opened (true, filled from the inputs) or
            % closed.
            if tf
                refreshFlatPanel(P);
            end
            setIf(P.FlatPanel.Root, 'Visible', onOff(tf));
            if ~isequal(P.PageGrid.ColumnWidth{1}, P.ENGINE_WIDTH)  % narrow: room for the panel
                P.PageGrid.ColumnWidth{2} = narrowWidth(tf);
            end
            setIf(P.GoalCell, 'Visible', onOff(~tf));
        end

        function showRun(P, ready, busy, text, color)
            % Compute on when ready, the reset buttons off during a run, the status line
            % of the run.
            setIf(P.ComputeButton, 'Enable', onOff(ready));
            setIf(P.LoadExampleDropDown, 'Enable', onOff(~busy));
            setIf(P.ClearAllButton, 'Enable', onOff(~busy));
            setIf(P.StatusLabel, 'Text', text);
            setIf(P.StatusLabel, 'FontColor', color);
        end

        function tf = focusField(P, id)
            % The field of input id shown: its step opened when it is locked, scrolled
            % into view, the focus in it (in a visible window) and the field and its
            % allowed range highlighted for about three seconds; false for an id that is
            % no input.
            defs = P.Model.Defs;
            d = defs(strcmp({defs.id}, id));
            tf = ~isempty(d) && ~strcmp(d.kind, 'derived');
            if ~tf
                return
            end
            reg = P.Model.Reg;
            k = d.step;
            if ~all(arrayfun(@(j) reg.stepComplete(j), 1:k - 1))
                P.UnlockedStep = k;
                P.UnlockedRevision = reg.revision();
                setIf(P.StepPanels(k), 'Enable', 'on');
                lockPictures(P, k, false);
            end
            h = P.Fields.(id);
            if isGoal(id)
                showGoal(P);
            end
            try
                scroll(P.StepsGrid, h);
            catch                                   % a component it cannot scroll to:
                try                                 % its step
                    scroll(P.StepsGrid, P.StepPanels(k));
                catch
                end
            end
            fig = ancestor(P.Root, 'figure');
            if ~isempty(fig) && strcmp(char(fig.Visible), 'on')
                try
                    focus(h);
                catch                               % a component that takes no focus
                end
            end
            endHighlight(P);
            P.Highlighted = id;
            h.BackgroundColor = P.HIGHLIGHT_COLOR;
            if isfield(P.Ranges, id)
                P.Ranges.(id).BackgroundColor = P.HIGHLIGHT_COLOR;
            end
            P.HighlightTimer = timer('Tag', 'gbd.tools.design.EnginePage.highlight', 'StartDelay', 3, ...
                'ExecutionMode', 'singleShot', ...
                'TimerFcn', @(~, ~) endHighlightIfOpen(P), 'StopFcn', @(t, ~) delete(t));
            start(P.HighlightTimer);
        end

        function setLists(P, example, propeller)
            % The list of examples and that of propellers set to an id, '' for the
            % prompt; [] leaves a list as it is.
            refreshLibrary(P);
            if ~isnumeric(example)
                P.ShownExample = char(example);
                setIf(P.ExampleDropDown, 'Value', P.ShownExample);
            end
            if ~isnumeric(propeller)
                P.ShownPropeller = char(propeller);
                setIf(P.PropellerDropDown, 'Value', P.ShownPropeller);
            end
        end

        function inputsReset(P)
            % No highlight (its timer stopped) and no locked step opened from a conflict.
            endHighlight(P);
            P.UnlockedStep = 0;
        end
    end

    methods (Hidden)
        function flatLink(P, id)
            % A click on the link of input id in the flat rating banner: its field shown
            % (goToInput, as a conflict's link).
            goToInput(P.Ctx, id);
        end
    end

    % ================================================================ building
    methods (Access = private)
        function createStep(P, parent, k)
            % Panel of input step k: status, inputs with unit and range, derived values,
            % notes; under it, outside the panel so that its links work while the step is
            % locked, the list of its conflicts. Step 1 also holds the libraries.
            defs = P.Model.Defs([P.Model.Defs.step] == k);
            inputs = defs(~strcmp({defs.kind}, 'derived') & ~isGoal({defs.id}));
            derived = defs(strcmp({defs.kind}, 'derived'));
            flat = any(strcmp({inputs.id}, 'flat_pct'));    % its "Flat rating nedir?" row
            pictured = sum(strcmp({inputs.type}, 'choice') & cellfun(@(id) gbd.tools.PictureChoice.has(id), {inputs.id}));
            nRows = 3 + numel(inputs) + pictured + flat + (~isempty(derived)) * (1 + numel(derived));
            panel = place(uipanel(parent, 'FontWeight', 'bold', 'FontSize', 13.5, 'ForegroundColor', P.INK, ...
                'BackgroundColor', P.WHITE), rowOf(k), 1);
            bindText(P, panel, 'Title', sprintf('ui_step%d', k));
            % the conflicts of the step's inputs: links to their fields (refreshConflicts)
            P.ConflictViews(k) = place(uihtml(parent, 'HTMLSource', conflictPage(''), ...
                'HTMLEventReceivedFcn', @(~, e) onConflictLink(P, e)), rowOf(k) + 1, 1);
            g = uigridlayout(panel, [nRows 4], 'ColumnWidth', {'1x', 96, 46, 104}, ...
                'RowHeight', repmat({'fit'}, 1, nRows), 'RowSpacing', 6, 'ColumnSpacing', 8, ...
                'Padding', [10 8 10 10], 'BackgroundColor', P.WHITE);
            P.StepPanels(k) = panel;
            P.StepGrids(k) = g;
            r = 1;
            P.StepStatus(k) = place(uilabel(g, 'FontSize', 12, 'FontWeight', 'bold', 'WordWrap', 'on', ...
                'Interpreter', 'html'), r, [1 4]);  % a conflict's symbol typeset
            captioned = false;
            for d = inputs
                if strcmp(d.type, 'number') && ~captioned
                    r = r + 1;
                    captionRow(P, g, r);
                    captioned = true;
                end
                r = r + 1;
                if strcmp(d.id, 'engine_id')
                    % the example and library pickers, with room for the entries' names
                    lib = place(uigridlayout(g, [5 2], 'ColumnWidth', {'fit', '1x'}, ...
                        'RowHeight', repmat({'fit'}, 1, 5), 'Padding', [0 0 0 0], 'RowSpacing', 6, ...
                        'ColumnSpacing', 12, 'BackgroundColor', P.WHITE), r, [1 4]);
                    exampleRow(P, lib, 1);
                    inputRow(P, lib, 2, d, 2);
                    noteRow(P, lib, 3, 'engine');
                    propellerRow(P, lib, 4);
                    noteRow(P, lib, 5, 'propeller');
                else
                    inputRow(P, g, r, d, [2 4]);
                end
                if strcmp(d.type, 'choice') && gbd.tools.PictureChoice.has(d.id)
                    r = r + 1;                      % its options as drawings, under the list
                    C = gbd.tools.PictureChoice(g, d.id, @(v) chooseInput(P.Ctx, d.id, v));
                    place(C.Component, r, [1 4]);
                    P.Pictures.(d.id) = C;
                end
                if strcmp(d.id, 'flat_pct')
                    r = r + 1;
                    P.FlatWhatButtons(2) = place(whatButton(P, g), r, [2 4]);
                end
            end
            if ~isempty(derived)
                r = r + 1;
                h = place(uilabel(g, 'FontSize', 11.5, 'FontWeight', 'bold', 'FontColor', P.MUTED), r, [1 4]);
                bindText(P, h, 'Text', 'ui_derived');
                for d = derived
                    r = r + 1;
                    derivedRow(P, g, r, d);
                end
            end
            r = r + 1;
            P.MessageLabels(k) = place(uilabel(g, 'Text', '', 'WordWrap', 'on', 'FontColor', P.RED), r, [1 4]);
            P.MessageRows(k) = r;
            g.RowHeight{r} = 0;
        end

        function createGoal(P, page)
            % The panel of the goal: its pictures, how much heavier the design may be, and the
            % conditions, each a row as in the steps.
            P.GoalCell = place(uigridlayout(page, [1 1], 'Padding', [12 12 12 12], 'BackgroundColor', P.BG), 1, 2);
            P.GoalPanel = uipanel(P.GoalCell, 'FontWeight', 'bold', 'FontSize', 15, 'ForegroundColor', P.INK, ...
                'BackgroundColor', P.WHITE);
            bindText(P, P.GoalPanel, 'Title', 'goalpage_panel');
            defs = P.Model.Defs(isGoal({P.Model.Defs.id}));
            def = @(id) defs(strcmp({defs.id}, id));
            conditions = {'goal_eta_min_pct', 'goal_life_min_h', 'goal_D_max_mm', 'goal_L_max_mm', 'goal_dry_min', 'goal_dry_pct'};
            weights = {defs(startsWith({defs.id}, 'goal_w_')).id};
            n = 13 + numel(conditions) + numel(weights);
            g = uigridlayout(P.GoalPanel, [n 4], 'ColumnWidth', {'1x', 96, 46, 104}, 'RowHeight', repmat({'fit'}, 1, n), ...
                'RowSpacing', 6, 'ColumnSpacing', 8, 'Padding', [12 8 12 12], 'BackgroundColor', P.WHITE, 'Scrollable', 'on');
            P.GoalGrid = g;
            goalText(P, g, 1, 'goalpage_panel_text');
            inputRow(P, g, 2, def('objective'), [2 4]);     % the list, for who uses the keys
            C = gbd.tools.PictureChoice(g, 'objective', @(v) takeGoal(P, v), true);
            place(C.Component, 3, [1 4]);
            P.Pictures.objective = C;
            P.GoalNote = place(uilabel(g, 'Text', '', 'WordWrap', 'on', 'FontColor', P.RED), 4, [1 4]);
            r = 4;
            for id = [{'goal_proof', 'goal_minutes', 'goal_size', 'goal_mix'}, weights]
                r = r + 1;
                goalRow(P, g, r, def(id{1}));
            end
            h = place(uilabel(g, 'FontSize', 13.5, 'FontWeight', 'bold', 'FontColor', P.INK), r + 1, [1 4]);
            bindText(P, h, 'Text', 'goalpage_conditions');
            goalText(P, g, r + 2, 'goalpage_conditions_text');
            P.MassSteps = gbd.tools.HtmlPart(g, @(v) takeMass(P, v));
            place(P.MassSteps.Component, r + 3, [1 4]);
            r = r + 3;
            for id = [{'goal_mass_pct', 'goal_mass_mode'}, conditions]
                r = r + 1;
                goalRow(P, g, r, def(id{1}));
            end
            showRow(P, 'goal_mass_mode', false);            % the buttons above stand for it
            P.Root.AutoResizeChildren = 'off';
            P.Root.SizeChangedFcn = @(~, ~) layoutNow(P);
        end

        function goalRow(P, g, r, d)
            inputRow(P, g, r, d, [2 4]);
            P.GoalRows.(d.id) = r;
        end

        function goalText(P, g, r, key)
            h = place(uilabel(g, 'WordWrap', 'on', 'FontSize', 12.5, 'FontColor', P.MUTED), r, [1 4]);
            bindText(P, h, 'Text', key);
        end

        function showRow(P, id, on)
            % The row of an input of the goal shown or taken out.
            for part = {P.Fields, P.Names, P.Units, P.Ranges}
                if isfield(part{1}, id)
                    setIf(part{1}.(id), 'Visible', onOff(on));
                end
            end
            height = 0;
            if on
                height = 'fit';
            end
            r = P.GoalRows.(id);
            if ~isequal(P.GoalGrid.RowHeight{r}, height)
                P.GoalGrid.RowHeight{r} = height;
            end
        end

    end

    methods (Hidden)
        function layoutNow(P)
            % The panel of the goal beside the steps, or under step 3 where the page is narrow.
            width = P.Root.Position(3);
            if width < 60                           % not laid out yet
                return
            end
            narrow = width < P.ENGINE_WIDTH + 400;
            if narrow == (P.GoalPanel.Parent == P.StepsGrid)
                return
            end
            if narrow
                P.GoalPanel.Parent = P.StepsGrid;
                place(P.GoalPanel, 9, 1);
                P.StepsGrid.RowHeight{9} = 'fit';
                P.PageGrid.ColumnWidth = {'1x', narrowWidth(strcmp(P.FlatPanel.Root.Visible, 'on'))};
            else
                P.GoalPanel.Parent = P.GoalCell;
                place(P.GoalPanel, 1, 1);
                P.StepsGrid.RowHeight{9} = 0;
                P.PageGrid.ColumnWidth = {P.ENGINE_WIDTH, '1x'};
            end
            P.GoalGrid.Scrollable = onOff(~narrow);
        end
    end

    methods (Access = private)

        function createBanner(P, parent)
            % The banner of the flat rating in row 1 of the steps: its text (links to
            % inputs), "Önerileni uygula" and "Flat rating nedir?"; hidden (no height).
            P.FlatBanner = place(uigridlayout(parent, [2 1], 'RowHeight', {0, 'fit'}, ...
                'Padding', [10 8 10 8], 'RowSpacing', 6, 'BackgroundColor', P.BANNER_BG, ...
                'Visible', 'off'), 1, 1);
            P.FlatBannerText = uihtml(P.FlatBanner, 'HTMLSource', bannerPage('', P.BANNER_BG), ...
                'HTMLEventReceivedFcn', @(~, e) onBannerLink(P, e));
            buttons = uigridlayout(P.FlatBanner, [1 3], 'ColumnWidth', {'fit', 'fit', '1x'}, ...
                'Padding', [0 0 0 0], 'ColumnSpacing', 8, 'BackgroundColor', P.BANNER_BG);
            P.FlatApplyButton = uibutton(buttons, 'FontWeight', 'bold', 'BackgroundColor', P.BLUE, ...
                'FontColor', P.WHITE, 'ButtonPushedFcn', @(~, ~) onFlatApply(P));
            bindText(P, P.FlatApplyButton, 'Text', 'flat_apply');
            bind(P, P.FlatApplyButton, 'Tooltip', @(lang) applyTip(P, lang));
            P.FlatWhatButtons(1) = whatButton(P, buttons);
        end

        function h = whatButton(P, parent)
            % A "Flat rating nedir?" button: opens the panel, or closes it when open.
            h = uibutton(parent, 'ButtonPushedFcn', @(~, ~) showFlatPanel(P, ...
                ~strcmp(P.FlatPanel.Root.Visible, 'on')));
            bindText(P, h, 'Text', 'flat_what');
            bindText(P, h, 'Tooltip', 'flat_what_tip');
        end

        function captionRow(P, g, r)
            % Headings of the value, unit and allowed range columns.
            ids = {'ui_col_value', 'ui_col_unit', 'ui_col_range'};
            for c = 1:3
                h = place(uilabel(g, 'FontSize', 10.5, 'FontColor', P.FAINT), r, c + 1);
                bindText(P, h, 'Text', ids{c});
            end
        end

        function inputRow(P, g, r, d, choiceColumns)
            % Label, then the field with its unit and live range, or the drop-down in
            % choiceColumns.
            label = place(uilabel(g, 'WordWrap', 'on', 'FontColor', P.INK), r, 1);
            bind(P, label, 'Text', @(lang) d.(['label_' lang]));
            P.Names.(d.id) = label;
            if strcmp(d.id, 'engine_id')            % its lines come from refreshLibrary
                h = place(uidropdown(g, 'ValueChangedFcn', @(src, ~) onEngine(P, src.Value)), r, choiceColumns);
            elseif strcmp(d.type, 'choice')
                h = place(uidropdown(g, 'ItemsData', [{''}, d.choices], ...
                    'Items', choiceItems(P, d, 'tr'), 'Value', '', ...
                    'ValueChangedFcn', @(src, ~) chooseInput(P.Ctx, d.id, src.Value)), r, choiceColumns);
                bind(P, h, 'Items', @(lang) choiceItems(P, d, lang));
            else
                h = place(uieditfield(g, 'text', 'HorizontalAlignment', 'right', ...
                    'ValueChangedFcn', @(src, ~) enterInput(P.Ctx, d.id, src.Value)), r, 2);
                if isnumeric(d.default) && isscalar(d.default) && isnan(d.default)
                    bind(P, h, 'Placeholder', @(lang) optionalWord(P, d.id, lang));
                else
                    bindText(P, h, 'Placeholder', 'ui_required');
                end
                P.Units.(d.id) = place(uilabel(g, 'Text', d.unit, 'FontColor', P.MUTED), r, 3);
                P.Ranges.(d.id) = place(uilabel(g, 'FontSize', 11, 'FontColor', P.FAINT), r, 4);
                tip = 'ui_tip_range';
                if strcmp(d.id, 'P_req_kW')         % its upper bound: the engine on the hottest day
                    tip = 'ui_tip_range_p_req';
                end
                bindText(P, P.Ranges.(d.id), 'Tooltip', tip);
            end
            P.Fields.(d.id) = h;
        end

        function exampleRow(P, g, r)
            % The example library: a choice of the interface, not a parameter.
            label = place(uilabel(g, 'WordWrap', 'on', 'FontColor', P.INK), r, 1);
            bindText(P, label, 'Text', 'ui_example');
            P.ExampleDropDown = place(uidropdown(g, 'ValueChangedFcn', @(src, ~) onExample(P, src.Value)), r, 2);
            bindText(P, P.ExampleDropDown, 'Tooltip', 'ui_tip_example');
        end

        function propellerRow(P, g, r)
            % The propeller library: a choice of the interface, not a parameter.
            label = place(uilabel(g, 'WordWrap', 'on', 'FontColor', P.INK), r, 1);
            bindText(P, label, 'Text', 'ui_propeller');
            P.PropellerDropDown = place(uidropdown(g, 'ValueChangedFcn', @(src, ~) onPropeller(P, src.Value)), r, 2);
            bindText(P, P.PropellerDropDown, 'Tooltip', 'ui_tip_propeller');
        end

        function noteRow(P, g, r, what)
            % Under a library list: what the app knows of the entry chosen, and beside it
            % the property the list is sorted into classes by.
            row = place(uigridlayout(g, [1 2], 'ColumnWidth', {'1x', 'fit'}, 'RowHeight', {'fit'}, ...
                'Padding', [0 0 0 4], 'ColumnSpacing', 10, 'BackgroundColor', P.WHITE), r, [1 2]);
            P.LibraryNotes.(what) = place(uilabel(row, 'Text', '', 'WordWrap', 'on', 'FontSize', 11.5, ...
                'FontColor', P.MUTED, 'VerticalAlignment', 'top'), 1, 1);
            by = P.LIBRARY_BY.(what);
            box = place(uigridlayout(row, [1 1], 'ColumnWidth', {'fit'}, 'RowHeight', {24}, ...
                'Padding', [0 0 0 0], 'BackgroundColor', P.WHITE), 1, 2);     % as high as a box, however long the sentences
            P.LibraryBy.(what) = place(uidropdown(box, 'ItemsData', by, 'Items', by, 'FontSize', 11.5, ...
                'ValueChangedFcn', @(~, ~) refreshLibrary(P)), 1, 1);
            bind(P, P.LibraryBy.(what), 'Items', @(lang) cellfun(@(b) gbd.ui.str(['library_by_' b], lang), by, ...
                'UniformOutput', false));
            bindText(P, P.LibraryBy.(what), 'Tooltip', 'library_tip_by');
        end

        function derivedRow(P, g, r, d)
            % Label, the read-only value with the formula as its tooltip, the unit.
            label = place(uilabel(g, 'WordWrap', 'on', 'FontColor', P.MUTED), r, 1);
            bind(P, label, 'Text', @(lang) d.(['label_' lang]));
            h = place(uieditfield(g, 'text', 'Editable', 'off', 'HorizontalAlignment', 'right', ...
                'BackgroundColor', P.READONLY_BG, 'FontColor', P.INK), r, 2);
            bind(P, h, 'Tooltip', @(lang) {tipName(d, lang), ...
                sprintf('%s: %s', gbd.ui.str('ui_tip_formula', lang), ...
                gbd.ui.prose(gbd.ui.texText(d.formula_tex, lang), 'plain')), ...
                gbd.ui.str('ui_tip_derived', lang)});
            P.Fields.(d.id) = h;
            P.Units.(d.id) = place(uilabel(g, 'Text', d.unit, 'FontColor', P.MUTED), r, 3);
        end
    end

    % ================================================================ refreshing
    methods (Access = private)
        function refreshField(P, d, inConflict)
            reg = P.Model.Reg;
            lang = language(P.Ctx);
            h = P.Fields.(d.id);
            v = reg.value(d.id);
            if strcmp(d.kind, 'derived')
                text = valueText(v, lang);
                if any(strcmp(d.id, P.WAITING)) && strcmp(text, '—')
                    text = gbd.ui.str('flat_not_given', lang);  % waits for an input
                end
                setIf(h, 'Value', text);
                return
            end
            background = P.WHITE;
            if inConflict
                background = P.CONFLICT_BG;
            end
            setIf(h, 'BackgroundColor', background);
            tip = {tipName(d, lang)};
            if isfield(gbd.ui.str(lang), ['help_' d.id])        % what it means, where it comes from
                tip{end + 1} = gbd.ui.str(['help_' d.id], lang);
            end
            tip{end + 1} = sprintf('%s: %s', gbd.ui.str('ui_tip_source', lang), ...
                sourceLabel(P, reg.source(d.id)));
            if any(strcmp(d.id, gbd.arch.unusedInputs(reg.toStruct())))
                tip{end + 1} = gbd.ui.str('ui_tip_unused', lang);   % required, not sized yet
            end
            if isfield(P.Model.ReadBy, d.id)        % the architectures that read it
                codes = P.Model.ReadBy.(d.id);
                if isscalar(codes)
                    tip{end + 1} = sprintf(gbd.ui.str('ui_tip_read_one', lang), codes{1});
                else
                    tip{end + 1} = sprintf(gbd.ui.str('ui_tip_read_many', lang), strjoin(codes, ', '));
                end
            end
            [word, sentence] = standsIn(P, d.id, lang);
            if ~isempty(sentence)
                tip{end + 1} = sentence;
            end
            setIf(h, 'Tooltip', tip);
            setIf(P.Names.(d.id), 'Tooltip', tip);
            if strcmp(d.type, 'choice')
                setIf(h, 'Value', char(v));
                if isfield(P.Pictures, d.id)
                    show(P.Pictures.(d.id), v, lang);
                end
                return
            end
            setIf(h, 'Value', inputText(v, lang));
            if ~isempty(word)
                setIf(h, 'Placeholder', word);
            end
            [lo, hi] = gbd.params.rangeOf(reg, d.id);
            if lo > hi                          % no value fits: the inputs behind it must change
                setIf(P.Ranges.(d.id), 'Text', gbd.ui.str('ui_range_empty', lang));
            else                                % enough digits that the ends do not cross;
                n = 5;                          % the rating as its banner and panel show it
                if strcmp(d.id, 'flat_pct')
                    n = 3;
                end
                n = gbd.ui.rangeDigits(lo, hi, n);
                setIf(P.Ranges.(d.id), 'Text', sprintf('%s – %s', bound(lo, 'up', lang, n), ...
                    bound(hi, 'down', lang, n)));
            end
        end

        function word = optionalWord(P, id, lang)
            % The word in the empty field of an optional input; it shows only while the
            % field is empty.
            word = standsIn(P, id, lang);
            if isempty(word)
                word = gbd.ui.str('ui_optional', lang);
            end
        end

        function [word, sentence] = standsIn(P, id, lang)
            % What the design takes for the input id while it is not given: a word for its
            % empty field, "isteğe bağlı" for an optional input that is no data of the
            % engine, and a sentence for its tooltip; '' for a given or a required one.
            [word, sentence] = deal('');
            d = P.Model.Defs(strcmp({P.Model.Defs.id}, id));
            v = P.Model.Reg.value(id);
            optional = isnumeric(d.default) && isscalar(d.default) && isnan(d.default);
            if ~optional || strcmp(d.type, 'choice') || isempty(v) || ~all(isnan(v))
                return
            end
            T = gbd.ui.str(lang);
            word = T.ui_optional;
            o = P.Origins(strcmp({P.Origins.id}, id));
            if isempty(o)
                return
            end
            kind = o.origin;
            if ~isfield(T, ['owndata_field_' kind])
                kind = 'computed';                      % another input gives it
            end
            word = T.(['owndata_field_' kind]);
            now = ['input_now_' id];
            if strcmp(kind, 'computed')
                now = [now '_limit'];
            end
            if ~isempty(o.range)                        % an estimate of the app, with its range
                unit = P.Model.Defs(strcmp({P.Model.Defs.id}, id)).unit;
                f = @(x) gbd.ui.withUnit(gbd.ui.fmt(x, lang, 'Significant', 3), unit, lang);
                sentence = sprintf(T.([now '_estimate']), f(o.value), f(o.range(1)), f(o.range(2)));
            elseif isfield(T, now) && ~any(strcmp(kind, {'left_out', 'continuous'}))
                sentence = T.(now);
            end
        end

        function readOrigins(P)
            % Where the data of the engine, the propeller and the layout comes from
            % (gbd.lib.origins), for the fields that are not given.
            reg = P.Model.Reg;
            S = reg.toStruct();
            from = struct();
            for id = reshape(fieldnames(S), 1, [])
                from.(id{1}) = reg.source(id{1});
            end
            P.Origins = gbd.lib.origins(S, from);
        end

        function refreshStep(P, k, open, complete, C)
            % Lock, status line (HTML), note and conflicts of step k. A locked step opened
            % from a conflict stays open while the inputs are those it was opened with.
            reg = P.Model.Reg;
            defs = P.Model.Defs;
            ids = {defs([defs.step] == k & ~strcmp({defs.kind}, 'derived')).id};
            mine = C(ismember({C.id}, ids));
            unlocked = P.UnlockedStep == k && P.UnlockedRevision == reg.revision();
            setIf(P.StepPanels(k), 'Enable', onOff(open(k) || unlocked));
            lockPictures(P, k, ~(open(k) || unlocked));
            lang = language(P.Ctx);
            if ~open(k)
                text = gbd.ui.esc(sprintf(gbd.ui.str('ui_step_locked', lang), find(~complete, 1)));
                color = P.FAINT;
            elseif ~isempty(mine)
                names = cellfun(@(id) gbd.ui.symbolHtml(id, lang), {mine.id}, 'UniformOutput', false);
                text = sprintf(gbd.ui.esc(gbd.ui.str('ui_step_conflict', lang)), strjoin(names, ', '));
                color = P.RED;
            elseif complete(k)
                text = gbd.ui.esc(gbd.ui.str('ui_step_ok', lang));
                lacking = reg.missing();                % data a check does without: named
                lacking = lacking(~[lacking.blocks] & [lacking.step] == k);
                if ~isempty(lacking)
                    names = cellfun(@(id) shortName(id, lang), {lacking.id}, 'UniformOutput', false);
                    text = sprintf(gbd.ui.esc(gbd.ui.str('owndata_step_lack', lang)), strjoin(names, ', '));
                end
                color = P.GREEN;
            else
                blank = nnz(cellfun(@(id) isempty(reg.value(id)), ids));
                lacking = reg.missing();
                lacking = lacking([lacking.blocks] & [lacking.step] == k);
                if ~isempty(lacking) && blank == nnz(ismember({lacking.id}, ids(cellfun(@(id) ...
                        isempty(reg.value(id)), ids))))
                    % only data the run needs is left: named here; what it is for and where
                    % one finds it stands in the panel of the engine's own data, for the
                    % rest in the note of the step
                    names = cellfun(@(id) gbd.ui.symbolHtml(id, lang), {lacking.id}, 'UniformOutput', false);
                    text = sprintf(gbd.ui.esc(gbd.ui.str('input_step_missing', lang)), strjoin(names, ', '));
                    if isempty(P.Notes{k})
                        P.Notes{k} = @(lang) missingText(lacking, defs, lang);
                    end
                elseif blank > 0
                    text = gbd.ui.esc(sprintf(gbd.ui.str('ui_step_missing', lang), gbd.ui.fmt(blank, lang)));
                else
                    text = gbd.ui.esc(gbd.ui.str('ui_step_unknown', lang));
                end
                color = P.AMBER;
            end
            setIf(P.StepStatus(k), 'Text', text);
            setIf(P.StepStatus(k), 'FontColor', color);
            note = P.Notes{k};
            if isa(note, 'function_handle')
                note = note(lang);
            end
            setIf(P.MessageLabels(k), 'Text', char(note));
            height = 0;
            if ~isempty(note)
                height = 'fit';
            end
            if ~isequal(P.StepGrids(k).RowHeight{P.MessageRows(k)}, height)
                P.StepGrids(k).RowHeight{P.MessageRows(k)} = height;
            end
            refreshConflicts(P, k, mine);
        end

        function lockPictures(P, k, tf)
            % The drawings of the choices of step k locked with its panel, whose Enable does
            % not reach into an HTML component.
            for d = P.Model.Defs([P.Model.Defs.step] == k)
                if isfield(P.Pictures, d.id) && ~strcmp(d.id, 'objective')      % the goal comes first
                    lock(P.Pictures.(d.id), tf);
                end
            end
        end

        function refreshGoal(P)
            % The rows the goal reads, the steps of the mass and the line over Compute.
            lang = language(P.Ctx);
            S = P.Model.Reg.toStruct();
            goal = char(S.objective);
            other = ~isempty(goal) && ~strcmp(goal, 'min_mass');
            mix = strcmp(goal, 'mix');
            free = strcmp(char(S.goal_mass_mode), 'free');
            showRow(P, 'goal_proof', ~gbd.goal.asked(S));      % the lightest design alone
            showRow(P, 'goal_minutes', gbd.goal.asked(S));
            showRow(P, 'goal_size', strcmp(goal, 'size') || mix);
            showRow(P, 'goal_mix', mix);
            for id = reshape(fieldnames(P.GoalRows), 1, [])
                if startsWith(id{1}, 'goal_w_')
                    showRow(P, id{1}, mix && strcmp(char(S.goal_mix), 'own'));
                end
            end
            showRow(P, 'goal_mass_pct', other && ~free);
            showRow(P, 'goal_dry_pct', ~isempty(S.goal_dry_min) && ~isnan(S.goal_dry_min));
            [out, why] = gbd.tools.design.missingGoals(lang);
            rule(P.Pictures.objective, out, why);
            show(P.MassSteps, massHtml(S, other, free, lang), massCss(), @(w) 62 + 20 * (w < 500));
            show(P.GoalLine, lineHtml(S, goal, lang), lineCss(), @(~) 48);
        end

        function refreshConflicts(P, k, mine)
            % The conflicts mine of step k as a list of links (gbd.ui.conflictHtml) under
            % its panel, its height from the lines of the list; none: no list.
            view = P.ConflictViews(k);
            if isempty(mine)
                [body, height] = deal('', 0);
            else
                [body, lines] = gbd.ui.conflictHtml(P.Model.Reg, mine, language(P.Ctx), ...
                    explanations(P, mine));
                height = conflictHeight(lines, numel(mine));
            end
            setIf(view, 'HTMLSource', conflictPage(body));
            row = view.Layout.Row;
            if ~isequal(P.StepsGrid.RowHeight{row}, height)
                P.StepsGrid.RowHeight{row} = height;
            end
        end

        function E = explanations(P, C)
            % Registry.explain of each conflict of C, kept while the inputs stay those of
            % the revision they were made for (a language switch does not compute them
            % again).
            reg = P.Model.Reg;
            if ~isequal(P.ExplainedRevision, reg.revision())
                P.Explained = struct();
                P.ExplainedRevision = reg.revision();
            end
            for m = 1:numel(C)
                if ~isfield(P.Explained, C(m).id)
                    P.Explained.(C(m).id) = reg.explain(C(m).id);
                end
                E(m) = P.Explained.(C(m).id); %#ok<AGROW>
            end
        end

        function refreshFlat(P)
            % The flat rating of the inputs: the banner above step 1 (shown or not, its
            % color, text and buttons) and the panel when it is open.
            lang = language(P.Ctx);
            S = P.Model.Reg.toStruct();
            F = gbd.phys.flatRatingOf(S);
            P.Flat = F;
            [paragraphs, kind] = bannerText(P, F, S, lang);
            show = ~isempty(kind);
            setIf(P.FlatBanner, 'Visible', onOff(show));
            height = 0;
            if show
                height = 'fit';
                bg = P.BANNER_BG;
                if strcmp(kind, 'stop')
                    bg = P.BANNER_STOP_BG;
                end
                setIf(P.FlatBanner, 'BackgroundColor', bg);
                setIf(P.FlatApplyButton.Parent, 'BackgroundColor', bg);
                setIf(P.FlatBannerText, 'HTMLSource', bannerPage(strjoin(paragraphs, ''), bg));
                rows = sum(cellfun(@(s) max(1, ceil(numel(visibleText(s)) / 88)), paragraphs));
                textHeight = ceil(18.2 * rows + 6 * numel(paragraphs) + 4);
                if ~isequal(P.FlatBanner.RowHeight{1}, textHeight)
                    P.FlatBanner.RowHeight{1} = textHeight;
                end
                recommended = strcmp(kind, 'recommended');
                setIf(P.FlatApplyButton, 'Visible', onOff(recommended));
                width = 'fit';                          % a hidden button takes no room
                if ~recommended
                    width = 0;
                end
                if ~isequal(P.FlatApplyButton.Parent.ColumnWidth{1}, width)
                    P.FlatApplyButton.Parent.ColumnWidth{1} = width;
                end
                setIf(P.FlatApplyButton, 'Enable', onOff(recommended && ~isequal(F.pct, F.R.pct_rec)));
                setIf(P.FlatApplyButton, 'Tooltip', applyTip(P, lang));
            end
            if ~isequal(P.StepsGrid.RowHeight{1}, height)
                P.StepsGrid.RowHeight{1} = height;
            end
            if strcmp(P.FlatPanel.Root.Visible, 'on')
                refreshFlatPanel(P);
            end
        end

        function refreshFlatPanel(P)
            % The panel "Flat rating nedir?" from the inputs, in the language.
            if isempty(P.Flat)
                P.Flat = gbd.phys.flatRatingOf(P.Model.Reg.toStruct());
            end
            refresh(P.FlatPanel, P.Flat, P.Model.Reg.toStruct(), language(P.Ctx));
        end

        function [paragraphs, kind] = bannerText(P, F, S, lang)
            % The paragraphs (HTML, each a <p>) of the banner for the flat rating F of the
            % values S in lang, and its kind: 'recommended', 'stop' (the engine falls
            % short, or no rating the input allows holds the power on the hottest day),
            % 'info' (the hottest day is not given) or '' for no banner (no engine, no
            % power needed, no rating needed). The ends of the range are rounded inward
            % and the hottest day a rating holds down, so a value read off is allowed.
            paragraphs = {};
            kind = '';
            if ~F.engine || any(strcmp(F.R.status, {'needs_request', 'not_needed'}))
                return
            end
            R = F.R;
            T = gbd.ui.str(lang);
            f = @(x) gbd.ui.fmt(x, lang);
            % percents and the hottest day, 3 digits (the percents more where a narrow
            % range needs them not to cross, gbd.ui.rangeDigits); the ends of a range
            % and the hottest day a rating holds rounded inward, so a value read off is
            % allowed; a day below ISA with its minus sign (gbd.ui.isaText)
            digits = gbd.ui.rangeDigits(R.pct_min, F.pct_hi, 3);
            pct = @(x, direction) gbd.ui.fmt(x, lang, 'Significant', digits, 'Round', direction);
            dT = @(x) gbd.ui.isaText(x, @(y) gbd.ui.fmt(y, lang, 'Significant', 3, 'Round', 'down'));
            esc = @gbd.ui.esc;
            switch R.status
                case {'recommended', 'above_input'}
                    if strcmp(R.status, 'above_input')
                        % no rating the input allows holds the power on the hottest day
                        kind = 'stop';
                        paragraphs{1} = esc(sprintf(T.flat_banner_above_input, ...
                            pct(R.pct_min, 'up'), pct(F.pct_hi, 'down')));
                        % a corner from the engine library is certified data, and the
                        % airfield is offered above sea level only (fixList)
                        ids = {'T_corner_C', 'dT_hot_C', 'h_TO_m', 'engine_id'};
                        if ~(S.h_TO_m > 0)
                            ids(3) = [];
                        end
                        if startsWith(P.Model.Reg.source('T_corner_C'), 'kütüphane:')
                            ids(1) = [];
                        end
                        paragraphs{2} = sprintf(esc(T.flat_banner_change), linkList(P, ids, lang));
                    else
                        kind = 'recommended';
                        % the range, the recommended rating and why it is the largest;
                        % a hottest day the line gives only below the corner is marked so
                        why = T.flat_rec_why;
                        if F.capped     % at the input's upper bound: a margin above the request
                            why = gbd.ui.flatCapText(F, lang, digits);
                        end
                        paragraphs{1} = [sprintf(T.flat_banner_recommended, pct(R.pct_min, 'up'), ...
                            pct(F.pct_hi, 'down'), pct(R.pct_rec, 'down'), f(F.rec.P_rated), ...
                            dT(F.rec.T_corner_new_dT)), ' ' why];
                        if F.extrapolated
                            paragraphs{1} = [paragraphs{1} ' ' ...
                                sprintf(T.flat_banner_extrapolated, dT(F.rec.T_corner_new_dT))];
                        end
                        paragraphs{1} = esc(paragraphs{1});
                    end
                    if ~isnan(R.T_corner_new_dT)
                        paragraphs{end + 1} = sprintf(T.flat_banner_chosen, pct(F.pct, 'nearest'), ...
                            f(R.P_rated), dT(R.T_corner_new_dT));
                        if F.chosenExtrapolated
                            paragraphs{end} = [paragraphs{end} ' ' ...
                                sprintf(T.flat_banner_extrapolated, dT(R.T_corner_new_dT))];
                        end
                        paragraphs{end} = esc(paragraphs{end});
                    end
                case 'insufficient'
                    kind = 'stop';
                    [key, airfield] = deal('flat_banner_insufficient', {});
                    if S.h_TO_m > 0
                        [key, airfield] = deal('flat_banner_insufficient_high', {f(S.h_TO_m)});
                    end
                    % the most the engine gives, rounded down as the allowed range of the
                    % power needed shows it
                    paragraphs{1} = esc(sprintf(T.(key), gbd.ui.isaText(S.dT_hot_C, f), airfield{:}, ...
                        gbd.ui.fmt(R.P_avail_hot, lang, 'Round', 'down'), f(S.P_req_kW)));
                    paragraphs = [paragraphs, fixList(P, lang)];
                otherwise                       % 'needs_hot_day'
                    kind = 'info';
                    paragraphs{1} = sprintf(esc(T.flat_banner_needs_hot_day), ...
                        linkList(P, {'dT_hot_C', 'h_TO_m'}, lang));
            end
            [~, notes] = gbd.ui.flatRatingRows(F, S, lang);
            paragraphs = [paragraphs, cellfun(@(s) ['<p class="n">' esc(s) '</p>'], notes, ...
                'UniformOutput', false)];
            paragraphs(1:end - numel(notes)) = cellfun(@(s) ['<p>' s '</p>'], ...
                paragraphs(1:end - numel(notes)), 'UniformOutput', false);
        end

        function s = applyTip(P, lang)
            % The tooltip of "Önerileni uygula" in lang: what it writes and why the
            % rating is the largest allowed, or, when the rating input's upper bound caps
            % the recommendation, that bound and the margin it leaves (gbd.ui.flatCapText).
            F = P.Flat;
            if isempty(F) || ~F.engine || ~F.capped
                s = gbd.ui.str('flat_apply_tip', lang);
            else
                s = sprintf(gbd.ui.str('flat_apply_tip_capped', lang), ...
                    gbd.ui.flatCapText(F, lang, gbd.ui.rangeDigits(F.R.pct_min, F.pct_hi, 3)));
            end
        end

        function lines = fixList(P, lang)
            % What resolves an engine that falls short, as the conflict of the power the
            % aircraft needs words it (Registry.explain): a line that any one is enough,
            % then a line for each input that resolves it
            % alone, a link with its value, the direction and the allowed bound (rounded
            % inward) or the choices. A more powerful engine closes
            % the list unless the choice of an engine is among them. An input whose value
            % comes from the engine library (source "kütüphane: ...", gbd.lib.applyEngine:
            % the take-off power, the corner temperature of an engine chosen from it) is
            % the engine's certified data, not offered: only what the user controls and
            % another engine are. Without the conflict (not yet in the registry), the
            % links to the power needed, the hottest day, the airfield above sea level
            % and the engine.
            reg = P.Model.Reg;
            defs = P.Model.Defs;
            T = gbd.ui.str(lang);
            esc = @gbd.ui.esc;
            p = [];
            C = reg.conflicts();
            if ~isempty(C) && any(strcmp({C.id}, 'P_req_kW'))
                p = reg.explain('P_req_kW');
            end
            if isempty(p) || isempty(p.fixes)
                ids = {'P_req_kW', 'dT_hot_C', 'engine_id'};
                if reg.value('h_TO_m') > 0
                    ids = {'P_req_kW', 'dT_hot_C', 'h_TO_m', 'engine_id'};
                end
                lines = {sprintf(esc(T.flat_banner_change), linkList(P, ids, lang))};
                return
            end
            items = {};
            fromLibrary = @(id) ~strcmp(id, 'engine_id') && startsWith(reg.source(id), 'kütüphane:');
            for fx = reshape(p.fixes, 1, [])
                if fromLibrary(fx.id)
                    continue
                end
                d = defs(strcmp({defs.id}, fx.id));
                name = sprintf('<a data-id="%s">%s</a>', fx.id, esc(d.(['label_' lang])));
                v = reg.value(fx.id);
                switch fx.direction
                    case {'down', 'up'}
                        items{end + 1} = sprintf(esc(T.(['ui_fix_' fx.direction])), name, ...
                            esc(gbd.ui.withUnit(gbd.ui.fmt(v, lang), d.unit, lang)), ...
                            esc(gbd.ui.withUnit(gbd.ui.fmt(fx.bound, lang, 'Round', fx.direction), d.unit, lang))); %#ok<AGROW>
                    case 'choose'
                        names = cellfun(@(c) gbd.ui.choiceName(fx.id, c, lang), fx.choices, ...
                            'UniformOutput', false);
                        items{end + 1} = sprintf(esc(T.ui_fix_choose), name, ...
                            esc(gbd.ui.choiceName(fx.id, v, lang)), esc(strjoin(names, ', '))); %#ok<AGROW>
                    otherwise
                        items{end + 1} = name; %#ok<AGROW>
                end
            end
            if ~any(strcmp({p.fixes.id}, 'engine_id'))
                d = defs(strcmp({defs.id}, 'engine_id'));
                items{end + 1} = sprintf(esc(T.flat_fix_engine), ...
                    sprintf('<a data-id="engine_id">%s</a>', esc(d.(['label_' lang]))));
            end
            lines = [{esc(T.ui_fix_lead)}, strcat({'• '}, items)];
        end

        function s = linkList(P, ids, lang)
            % The labels of the inputs ids as links to their fields, "a, b ya da c".
            defs = P.Model.Defs;
            links = cellfun(@(id) sprintf('<a data-id="%s">%s</a>', id, ...
                gbd.ui.esc(defs(strcmp({defs.id}, id)).(['label_' lang]))), ids, 'UniformOutput', false);
            s = [strjoin(links(1:end - 1), ', ') ' ' gbd.ui.str('flat_or', lang) ' ' links{end}];
        end

        function endHighlight(P)
            % The highlight (if any) ended before its time: its timer stopped (and so
            % deleted), the field back to its own colors.
            stopTimer(P.HighlightTimer);
            P.HighlightTimer = [];
            unhighlight(P);
        end

        function endHighlightIfOpen(P)
            % The timer of a highlight, which then ends by itself: the field back to its
            % own colors unless the page is gone.
            if isvalid(P)
                P.HighlightTimer = [];
                unhighlight(P);
            end
        end

        function unhighlight(P)
            % The highlighted field and its range back to their own colors.
            id = P.Highlighted;
            if isempty(id)
                return
            end
            P.Highlighted = '';
            defs = P.Model.Defs;
            d = defs(strcmp({defs.id}, id));
            refreshField(P, d, any(strcmp({P.Model.Reg.conflicts().id}, id)));
            if isfield(P.Ranges, id)
                P.Ranges.(id).BackgroundColor = 'none';
            end
        end

        function s = sourceLabel(P, src)
            % The source of a value in the language: the registry's words through the
            % dictionary rows src_*; any other source as the report writes it
            % (gbd.report.sourceText): a library or an example value, "<prefix> <name>
            % (<source>)", with the prefix of the language (src_library, src_example),
            % the name of its engine, propeller or example and, in English, the English
            % source of its row; a parameter id its label, a file a citation; its
            % symbols in plain form (gbd.ui.prose: PMC, Ip).
            lang = language(P.Ctx);
            if isempty(src)
                s = gbd.ui.str('src_none', lang);
                return
            end
            for id = {'src_user', 'src_default', 'src_recommended'}
                if strcmp(src, gbd.ui.str(id{1}, 'tr'))
                    s = gbd.ui.str(id{1}, lang);
                    return
                end
            end
            s = gbd.ui.prose(gbd.report.sourceText(src, lang), 'plain');   % its symbols plain
        end

        function items = choiceItems(~, d, lang)
            % Names of the choices of d (the engines have lists of their own, refreshLibrary):
            % each architecture code with its short name, "<code> · <short>"
            % (gbd.arch.genericName: dictionary rows arch_<code>_short), as the conflict
            % messages name the codes, the dictionary rows choice_<id>_<choice> for the
            % others (auto included).
            items = cell(1, numel(d.choices));
            for j = 1:numel(d.choices)
                c = d.choices{j};
                if strcmp(d.id, 'architecture') && ~strcmp(c, 'auto')
                    items{j} = gbd.arch.genericName(c, lang);
                else
                    items{j} = gbd.ui.str(['choice_' d.id '_' c], lang);
                end
            end
            items = [{gbd.ui.str('ui_choose', lang)}, items];
        end

        function refreshLibrary(P)
            % The lists of the engines, propellers and examples, sorted into classes
            % (gbd.ui.libraryItems), and the sentences under them (gbd.ui.libraryNote). The
            % user's own entry stands first, so a list never looks like the only choice.
            % Each is written again only when what it shows changes.
            lang = language(P.Ctx);
            M = P.Model;
            by = P.LibraryBy.engine.Value;
            engine = char(M.Reg.value('engine_id'));
            if changed(P, 'engines', {lang, by})
                [items, ids, heads] = gbd.ui.libraryItems('engine', M.Engines, lang, by);
                fillList(P, P.Fields.engine_id, items, ids, heads, engine, ...
                    {'ui_choose', 'choice_engine_id_custom'}, lang);
            end
            if changed(P, 'examples', {lang, by})
                [items, ids, heads] = gbd.ui.libraryItems('example', exampleTable(P), lang, by);
                fillList(P, P.ExampleDropDown, items, ids, heads, P.ShownExample, {'ui_choose'}, lang);
                fillList(P, P.LoadExampleDropDown, items, ids, heads, '', {'ui_load_example'}, lang);
            end
            need = propellerNeed(P);
            by = P.LibraryBy.propeller.Value;
            if changed(P, 'propellers', {lang, by, need})
                [items, ids, heads] = gbd.ui.libraryItems('propeller', M.Propellers, lang, by, need);
                fillList(P, P.PropellerDropDown, items, ids, heads, P.ShownPropeller, ...
                    {'ui_choose', 'ui_custom_propeller'}, lang);
            end
            if changed(P, 'engine', {lang, engine})
                setIf(P.LibraryNotes.engine, 'Text', gbd.ui.libraryNote('engine', engine, lang, M.Engines));
            end
            if changed(P, 'propeller', {lang, need, P.ShownPropeller})
                setIf(P.LibraryNotes.propeller, 'Text', ...
                    gbd.ui.libraryNote('propeller', P.ShownPropeller, lang, M.Propellers, need));
                F = gbd.lib.propellerFit(M.Propellers(M.Propellers.id == P.ShownPropeller, :), need);
                color = P.MUTED;
                if any(F.state == "no")
                    color = P.AMBER;
                end
                setIf(P.LibraryNotes.propeller, 'FontColor', color);
            end
        end

        function tf = changed(P, name, now)
            % Whether part name of the library lists showed something else before; now is kept.
            tf = ~isfield(P.LibraryShown, name) || ~isequaln(P.LibraryShown.(name), {now});
            P.LibraryShown.(name) = {now};
        end

        function fillList(P, h, items, ids, heads, value, first, lang)
            % The lines of a library list after its prompt and the user's own entry (first,
            % dictionary rows), the headings of the classes bold.
            own = cellfun(@(key) gbd.ui.str(key, lang), first, 'UniformOutput', false);
            codes = {'', 'custom'};
            h.Items = [own, items];
            h.ItemsData = [codes(1:numel(first)), ids];
            h.Value = value;
            removeStyle(h);
            if ~isempty(heads)
                addStyle(h, uistyle('FontWeight', 'bold', 'FontColor', P.BLUE), 'item', ...
                    heads + numel(first));
            end
        end

        function T = exampleTable(P)
            % The examples of the library with the columns of their engines their classes need.
            X = P.Model.Examples;
            E = P.Model.Engines;
            of = @(param) X.value(X.param == param);
            [~, k] = ismember(of("engine_id"), E.id);
            T = [table(X.example(X.param == "name_tr"), of("name_tr"), of("name_en"), ...
                'VariableNames', {'id', 'name_tr', 'name_en'}), E(k, {'type', 'turbine', 'P_TO_kW'})];
        end

        function need = propellerNeed(P)
            % What the design asks of its propeller, as far as it is entered
            % (gbd.lib.propellerFit).
            reg = P.Model.Reg;
            number = @(id) max([NaN, reg.value(id)]);
            power = number('P_rated_kW');
            need = struct('P_TO_kW', power, 'P_MC_kW', NaN, 'n_prop_rpm', number('n_prop_rpm'), ...
                'prop_rotation', char(reg.value('prop_rotation')));
            if ~isnan(power)
                need.P_MC_kW = min(number('P_MC_kW'), power, 'includenan');
            end
        end
    end

    % ================================================================ callbacks
    methods (Access = private)
        function onConflictLink(P, event)
            % A link of a conflict list (its page sends the id of the input clicked): the
            % field of that input shown. An error is the red status line under Compute.
            try
                if strcmp(event.HTMLEventName, 'input')
                    goToInput(P.Ctx, char(event.HTMLEventData));
                end
            catch err
                showCallbackError(P.Ctx, err);
            end
        end

        function onBannerLink(P, event)
            % A link of the flat rating banner: the field of its input shown. An error
            % is the red status line under Compute.
            try
                if strcmp(event.HTMLEventName, 'input')
                    flatLink(P, char(event.HTMLEventData));
                end
            catch err
                showCallbackError(P.Ctx, err);
            end
        end

        function onFlatApply(P)
            % "Önerileni uygula": the recommended rating entered as the flat rating, its
            % source "öneri". An error is the red status line under Compute.
            try
                F = P.Flat;
                if ~isempty(F) && F.engine && ~isnan(F.R.pct_rec)
                    enterRecommended(P.Ctx, 'flat_pct', F.R.pct_rec);
                end
            catch err
                showCallbackError(P.Ctx, err);
            end
        end

        function onLoadExample(P)
            % "Örnek yükle": the example chosen, in a fresh window and after the question on
            % changed work; the list shows its name again. An error is the red status line
            % under Compute.
            try
                id = P.LoadExampleDropDown.Value;
                P.LoadExampleDropDown.Value = '';
                if ~isempty(id) && ~startsWith(id, '#') && mayReplaceInputs(P.Ctx)
                    loadExample(P.Ctx, id);
                end
            catch err
                showCallbackError(P.Ctx, err);
            end
        end

        function onClearAll(P)
            % "Hepsini temizle"; an error is the red status line under Compute.
            try
                clearAll(P.Ctx);
            catch err
                showCallbackError(P.Ctx, err);
            end
        end

        function onEngine(P, id)
            % An engine chosen in its list; a heading of a class is no choice, the list
            % then shows again what it showed. An error is the red status line under Compute.
            try
                if startsWith(id, '#')
                    P.Fields.engine_id.Value = char(P.Model.Reg.value('engine_id'));
                else
                    chooseInput(P.Ctx, 'engine_id', id);
                end
            catch err
                showCallbackError(P.Ctx, err);
            end
        end

        function onPropeller(P, id)
            % A propeller chosen in its list, as onEngine; the user's own changes no field.
            try
                if startsWith(id, '#')
                    P.PropellerDropDown.Value = P.ShownPropeller;
                    return
                end
                P.ShownPropeller = id;
                choosePropeller(P.Ctx, id);
                refreshLibrary(P);
            catch err
                showCallbackError(P.Ctx, err);
            end
        end

        function onExample(P, id)
            % An example chosen in its list (chooseExample); when the inputs stay as they
            % were (Vazgeç), the list shows again what it showed. An error is the red
            % status line under Compute.
            try
                if startsWith(id, '#')                      % a heading of a class
                    P.ExampleDropDown.Value = P.ShownExample;
                elseif ~chooseExample(P.Ctx, id)
                    setIf(P.ExampleDropDown, 'Value', P.ShownExample);
                elseif isempty(id)
                    P.ShownExample = '';
                end
            catch err
                showCallbackError(P.Ctx, err);
            end
        end
    end

    methods
        function B = document(P)
            % The report of the inputs.
            [values, sources, n, whole] = inputsShown(P);
            B = gbd.report.pages.engine(values, sources, n, whole);
        end

        function D = datasets(P)
            % The inputs as numbers.
            [values, sources, n, whole] = inputsShown(P);
            [~, D] = gbd.report.pages.engine(values, sources, n, whole);
        end

        function id = exportWhy(~)
            % The inputs can always be written.
            id = '';
        end
    end

    methods (Access = private)
        function [values, sources, n, whole] = inputsShown(P)
            % The values and sources of the inputs, how many are in conflict, and whether
            % none that a design needs is missing.
            reg = P.Model.Reg;
            values = toStruct(reg);
            sources = struct();
            for e = P.Model.Defs
                sources.(e.id) = source(reg, e.id);
            end
            n = numel(conflicts(reg));
            whole = all(arrayfun(@(k) stepComplete(reg, k), 1:3)) && ~any([missing(reg).blocks]);
        end
    end
end

% ================================================================ local functions

function tf = isGoal(ids)
% The inputs of the goal: the goal itself and its conditions.
tf = strcmp(ids, 'objective') | startsWith(ids, 'goal_');
end

function w = narrowWidth(flat)
% The column beside the steps on a narrow page: room for the flat rating panel alone.
w = 0;
if flat
    w = '1x';
end
end

function s = massHtml(S, other, free, lang)
% How much heavier than the lightest design it may be: the four steps as buttons.
T = @(key) gbd.ui.str(key, lang);
if ~other
    s = '';
    if strcmp(char(S.objective), 'min_mass')
        s = ['<p class="muted">' gbd.ui.esc(T('goalpage_heavier_mass')) '</p>'];
    end
    return
end
steps = {'10', '25', '50', 'free'};
buttons = '';
for k = 1:numel(steps)
    on = strcmp(steps{k}, 'free') && free || ~free && isequal(S.goal_mass_pct, str2double(steps{k}));
    buttons = [buttons sprintf('<button class="%s" data-click="%s" aria-pressed="%s">%s</button>', repmat('on', 1, on), steps{k}, ...
        char(string(on)), gbd.ui.esc(T(['goalpage_heavier_' steps{k}])))]; %#ok<AGROW>
end
s = ['<p class="q">' gbd.ui.esc(T('goalpage_heavier')) '</p><div class="seg">' buttons '</div><p class="muted">' ...
    gbd.ui.esc(T('goalpage_heavier_about')) '</p>'];
end

function s = massCss()
s = ['p{margin:0}.q{margin-bottom:5px}.muted{font-size:12px;margin-top:5px}.seg{display:flex;flex-wrap:wrap}' ...
    '.seg button{font:600 13px "Segoe UI",Arial,sans-serif;flex:1 0 auto;background:#fff;color:#1b5ca8;border:1px solid #b9c7d9;padding:6px 12px;cursor:pointer;margin-right:-1px}' ...
    '.seg button:first-child{border-radius:6px 0 0 6px}.seg button:last-child{border-radius:0 6px 6px 0;margin-right:0}' ...
    '.seg button:hover{background:#eef3f9}.seg button.on{background:#1b5ca8;color:#fff;border-color:#1b5ca8}'];
end

function s = lineHtml(S, goal, lang)
% The goal over Compute: its picture, its name and the conditions given; a press shows its panel.
T = @(key) gbd.ui.str(key, lang);
C = gbd.ui.choiceCards('objective');
at = strcmp({C.options.value}, goal);
img = '';
if any(at) && ~isempty(C.options(at).drawing)
    img = ['<img alt="" src="' gbd.ui.choiceCards('objective', C.options(at).drawing) '">'];
end
s = sprintf(['<div class="line" data-click="goal" tabindex="0">%s<div><span class="muted">%s:</span> <b>%s</b> ' ...
    '<span class="turn">%s</span><br><span class="muted">%s</span></div></div>'], img, gbd.ui.esc(T('goalpage_strip')), ...
    gbd.ui.esc(gbd.ui.choiceName('objective', goal, lang)), gbd.ui.esc(T('goalpage_strip_change')), ...
    gbd.ui.esc(gbd.tools.design.conditionText(gbd.goal.spec(S), lang)));
end

function s = lineCss()
s = ['.line{display:flex;gap:10px;align-items:center;background:#eef3f9;border:1px solid #b9c7d9;border-radius:8px;padding:4px 10px 4px 5px;cursor:pointer}' ...
    '.line:hover{border-color:#1b5ca8}.line:focus-visible{outline:2px solid #1b5ca8;outline-offset:-2px}img{width:62px;aspect-ratio:8/5;background:#fff;border-radius:5px;flex:none}' ...
    '.line b{margin-left:3px}.turn{color:#1b5ca8;font-weight:600;margin-left:6px}'];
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

function r = rowOf(k)
% The row of the panel of step k in the grid of the steps: the engine's own data stand
% between steps 1 and 2.
rows = [2 5 7];
r = rows(k);
end

function s = missingText(M, defs, lang)
own = ismember({M.id}, {'mission_mode', 'M_1P_Nm', 'L10_req_h'});
s = strjoin([repmat({gbd.ui.str('engdata_note_step', lang)}, 1, any(own)), {needText(M(~own), defs, lang)}], newline);
s = strtrim(s);
end

function s = needText(M, defs, lang)
% The missing data M (gbd.params.Registry missing) in lang, a paragraph each: the input,
% what it is needed for and where one usually finds it.
s = strjoin(arrayfun(@(m) sprintf('• %s: %s %s', defs(strcmp({defs.id}, m.id)).(['label_' lang]), ...
    m.(['why_' lang]), m.(['where_' lang])), M, 'UniformOutput', false), newline);
end

function s = onOff(tf)
if tf
    s = 'on';
else
    s = 'off';
end
end

function stopTimer(t)
% Stops and deletes the timer t, if there is one.
if ~isempty(t) && isvalid(t)
    stop(t);
end
if ~isempty(t) && isvalid(t)                % its StopFcn deletes it
    delete(t);
end
end

function s = shortName(id, lang)
% The name of a quantity without data in a sentence, as in the notice of the result
% (gbd.lib.dataNotice); its label when it has none.
T = gbd.ui.str(lang);
if isfield(T, ['owndata_name_' id])
    s = gbd.ui.esc(T.(['owndata_name_' id]));
else
    s = gbd.ui.symbolHtml(id, lang);
end
end

function s = inputText(v, lang)
% An input value in its field: up to ten significant digits; '' when it is not given; a
% row of numbers with spaces.
if isempty(v) || (isscalar(v) && isnan(v))
    s = '';
else
    s = strjoin(arrayfun(@(x) gbd.ui.fmt(x, lang, 'Significant', 10), v, ...
        'UniformOutput', false), ' ');
end
end

function s = valueText(v, lang)
% A derived value: five significant digits; '—' while it cannot be computed.
if isempty(v) || any(isnan(v))
    s = '—';
else
    s = gbd.ui.fmt(v, lang);
end
end

function s = bound(x, direction, lang, n)
% A bound of a live range, rounded inward to n significant digits; '?' while it is
% unknown.
if isnan(x)
    s = '?';
else
    s = gbd.ui.fmt(x, lang, 'Significant', n, 'Round', direction);
end
end

function html = conflictPage(body)
% The page of a conflict list (gbd.ui.conflictHtml): red text, its inputs links whose
% click sends the input's id to MATLAB (event 'input', HTMLEventReceivedFcn).
html = ['<!DOCTYPE html><html><head><meta charset="utf-8"><style>' ...
    'html,body{margin:0;background:#fff}body{padding:0 2px 2px;color:#b42318;' ...
    'font:12.5px/1.45 "Segoe UI",Arial,sans-serif;overflow-y:auto}' ...
    '.w{margin:0 0 6px}ul{margin:2px 0 0;padding-left:16px}li{margin:1px 0}' ...
    'a{color:#b42318;text-decoration:underline;cursor:pointer}a:hover{color:#7a1710}' ...
    'sub,sup{font-size:75%;line-height:0}</style><script>' ...
    'function setup(htmlComponent){document.addEventListener("click",function(e){' ...
    'var a=e.target.closest("a[data-id]");if(!a){return;}e.preventDefault();' ...
    'htmlComponent.sendEventToMATLAB("input",a.getAttribute("data-id"));});}' ...
    '</script></head><body>' body '</body></html>'];
end

function html = bannerPage(body, bg)
% The page of the flat rating banner on the background bg (RGB): its paragraphs in ink,
% its notes (class n) in amber, its inputs links whose click sends the input's id to
% MATLAB (event 'input', HTMLEventReceivedFcn).
color = sprintf('#%02x%02x%02x', round(255 * bg));
html = ['<!DOCTYPE html><html><head><meta charset="utf-8"><style>' ...
    'html,body{margin:0;background:' color '}body{padding:0 2px;color:#1d2733;' ...
    'font:12.5px/1.45 "Segoe UI",Arial,sans-serif;overflow:hidden}' ...
    'p{margin:0 0 6px}p.n{color:#9a6700}' ...
    'a{color:#1b5ca8;text-decoration:underline;cursor:pointer}a:hover{color:#123f75}' ...
    '</style><script>' ...
    'function setup(htmlComponent){document.addEventListener("click",function(e){' ...
    'var a=e.target.closest("a[data-id]");if(!a){return;}e.preventDefault();' ...
    'htmlComponent.sendEventToMATLAB("input",a.getAttribute("data-id"));});}' ...
    '</script></head><body>' body '</body></html>'];
end

function s = visibleText(html)
% The text of an HTML part as a reader sees it (its tags out), for its length.
s = regexprep(html, '<[^>]*>', '');
s = regexprep(s, '&[#\w]+;', 'x');
end

function h = conflictHeight(lines, n)
% The height [pixels] of a conflict list of n conflicts whose lines hold the texts lines:
% 12.5 px text at a line height of 1.45, about 6.5 pixels a character over the 490 or
% so pixels a step panel gives it, 6 px between conflicts and 4 px of margin.
rows = sum(cellfun(@(s) max(1, ceil(numel(s) / 75)), lines));
h = ceil(18.2 * rows + 8 * n + 4);
end

function s = tipName(d, lang)
% The first line of the tooltip of a field: its label with its symbol in plain form and
% its unit, "Kalkış gücü (PTO, kW)", "Kalkış torku (TTO, N·m)"; a parameter without a
% symbol (a choice) its label and unit alone; never the parameter's id.
s = d.(['label_' lang]);
extra = {};
symbol = gbd.ui.sym(d.id, 'plain');
if ~isempty(symbol) && ~contains(s, symbol)
    extra{end + 1} = symbol;
end
if ~isempty(d.unit) && ~any(strcmp(d.unit, {'–', '-'}))
    extra{end + 1} = d.unit;
end
if ~isempty(extra)
    s = sprintf('%s (%s)', s, strjoin(extra, ', '));
end
end
