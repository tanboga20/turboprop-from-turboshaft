classdef DrawingsPage < gbd.tools.cad.CatiaPage
%DRAWINGSPAGE The page of the tool Drawings (Teknik resimler), cad.drawings.
%   P = gbd.tools.cad.DrawingsPage(parent, ctx)
%   P = gbd.tools.cad.DrawingsPage(parent, ctx, opts)
%
%   A dimensioned sheet for each part of the design that is made and one of the whole gearbox
%   (gbd.cad.drawingPlan, kept by gbd.tools.cad.DrawingState), and the way to draw them in CATIA V5.
%   Its tabs:
%     Sheets         the list of the sheets and the chosen one as it will look; the language and
%                    the revision letter of all sheets; the preview as PDF
%     Tolerances     the proposals of the chosen sheet with the rule each comes from. A value or
%                    the datums can be typed, a proposal can be taken off; what was changed
%                    is kept in the project. Below it the surfaces without a rule
%     CATIA          the output folder, the buttons, and the comparison of the drawing CATIA has
%                    made with the sheet
%     Warnings       of the sheets planned so far; a click leads to the proposal
%     What is drawn  coverage()
%     How to use it
%   A sheet is planned when it is chosen. While the page is open the others follow in the
%   background, one at a time, for their size and scale.
%   opts, for the tests, as gbd.tools.cad.CatiaPage has them, and background, false: no sheet but
%   the chosen one is planned by itself.
%
%   Besides the methods of gbd.tools.cad.CatiaPage:
%     choose(P, id)                the sheet with this name ('RGB-01-001')
%     setSheetLanguage(P, lang), setRevision(P, letter)
%     edit(P, r, column, value)    a cell of the proposals: 'value', 'datums' or 'remove'
%     resetRow(P)                  the chosen proposal as the rule has it
%     resetAll(P)                  all proposals of all sheets
%     savePdf(P)                   the chosen sheet as PDF, at true size
%     editSheet(P)                 the chosen sheet in the drawing workspace, where values can be
%                                  changed and more can be drawn on it (gbd.tools.cad.sheetToEdit)
%     runInCatia(P)                CATIA draws the chosen sheet or all of them (Scope)
%     compareDrawings(P)           reads again what CATIA has made
%     tf = planNext(P)             plans one sheet that is not planned yet; false: none is left
%   K = gbd.tools.cad.DrawingsPage.coverage()   what the sheets hold and what they leave out

    properties (SetAccess = private)
        SheetTable
        Axes                    % the chosen sheet
        LanguageField
        RevisionField
        SheetNote               % that there is no sheet of the assembly
        PartLabel               % whose proposals are shown
        ProposalTable
        SourceLabel             % the rule of the chosen proposal and why
        NoRuleLabel
        NoRuleTable
        Scope                   % the drop-down: the chosen sheet or all
        ModeLabel               % how the tolerance frames come on the drawing
        CompareLabel
        Checks                  % gbd.tools.CheckTable
        Warnings                % gbd.tools.WarningTable
        W                       % the warnings
        Coverage                % gbd.tools.CoverageTable
        Chosen = ''             % the name of the chosen sheet
        Rows = []               % the proposals shown: key, list, field, item, warning
    end

    properties (Access = private)
        WarningTab
        ToleranceGrid
        List = struct('id', {}, 'partId', {}, 'name_tr', {}, 'name_en', {})     % gbd.tools.cad.DrawingState.list
        Drawn = {}              % the sheet in Axes
        RowKey = ''             % the chosen proposal
        Behind = []             % the timer that plans the other sheets
    end

    properties (Constant, Access = private)
        SHEETS = {'part_no', 'name', 'paper', 'scale', 'catia'}
        PROPOSALS = {'kind', 'surface', 'value', 'datums', 'source', 'origin', 'remove'}
        LISTS = {'fits', 'class'; 'classes', 'class'; 'frames', 'value_mm'; 'surfaces', 'Ra'}
    end

    methods (Static)
        function K = coverage()
            rows = {'dims', 'supported'; 'frames', 'partial'; 'assembly', 'supported'; 'edit', 'partial'
                'links', 'partial'; 'teeth', 'partial'; 'deviations', 'partial'; 'standards', 'partial'
                'oil', 'unsupported'; 'notes3d', 'unsupported'};
            K = struct('id', {}, 'item_tr', {}, 'item_en', {}, 'state', {}, 'reason_tr', {}, 'reason_en', {});
            for k = 1:size(rows, 1)
                item = gbd.calc.shared.say(['drawpage_cover_' rows{k, 1} '_item']);
                reason = gbd.calc.shared.say(['drawpage_cover_' rows{k, 1} '_reason']);
                K(k) = struct('id', rows{k, 1}, 'item_tr', item{1}, 'item_en', item{2}, 'state', rows{k, 2}, ...
                    'reason_tr', reason{1}, 'reason_en', reason{2});
            end
        end
    end

    methods
        function P = DrawingsPage(parent, ctx, opts)
            if nargin < 3
                opts = struct();
            end
            if ~isfield(opts, 'background')
                opts.background = true;
            end
            P@gbd.tools.cad.CatiaPage(parent, ctx, 'cad.drawings', 'drawpage_intro', opts);
            P.W = gbd.calc.warn();
            build(P);
            readPlan(P);
        end

        function delete(P)
            stopBehind(P);
        end

        function shown(P, isShown)
            shown@gbd.tools.cad.CatiaPage(P, isShown);
            if isShown
                goOn(P);
            else
                stopBehind(P);
            end
        end

        function tf = focusField(P, id)
            % The proposal of a warning, or its sheet ('sheet:<id>').
            tf = false;
            if startsWith(id, 'sheet:')
                tf = choose(P, extractAfter(id, 'sheet:'));
                if tf
                    P.Tabs.SelectedTab = P.Tabs.Children(1);
                end
                return
            end
            at = strcmp({P.List.partId}, char(extractBefore(id, '/')));
            if any(at)
                P.RowKey = id;
                tf = choose(P, P.List(at).id);
                P.Tabs.SelectedTab = P.Tabs.Children(2);
            end
        end

        function tf = choose(P, id)
            tf = any(strcmp({P.List.id}, id));
            if tf
                P.Chosen = id;
                refresh(P);
            end
        end

        function setSheetLanguage(P, lang)
            setLanguage(sheets(P), P.Ctx, lang);
            refresh(P);
        end

        function setRevision(P, letter)
            try
                setRevision(sheets(P), P.Ctx, letter);
            catch err
                if ~strcmp(err.identifier, 'gbd:cad:revision')
                    rethrow(err);
                end
                say(P, 'error', 'drawpage_revision_bad', char(letter));
            end
            refresh(P);
        end

        function edit(P, r, column, value)
            [row, S, lang] = deal(P.Rows(r), sheets(P), language(P.Ctx));
            P.RowKey = row.key;
            switch column
                case 'remove'
                    change(S, P.Ctx, row.key, 'remove', logical(value));
                case 'datums'
                    text = upper(strtrim(char(value)));
                    if ~strcmp(row.list, 'frames')
                        say(P, 'error', 'drawpage_no_datums');
                    elseif isempty(erase(text, {'—', '-'}))
                        change(S, P.Ctx, row.key, 'datums', 'none');
                    else
                        change(S, P.Ctx, row.key, 'datums', regexprep(text, '[\s,;|]+', '|'));
                    end
                case 'value'
                    x = strtrim(char(value));
                    if ~strcmp(row.field, 'class')
                        text = x;
                        x = gbd.ui.parseNum(regexprep(x, '[^\d.,\-−]', ''), lang);
                        if ~isscalar(x) || isnan(x)
                            say(P, 'error', 'drawpage_not_number', text);
                            refresh(P);
                            return
                        end
                    elseif isempty(x)
                        say(P, 'error', 'drawpage_no_class');
                        refresh(P);
                        return
                    end
                    change(S, P.Ctx, row.key, row.field, x);
            end
            refresh(P);
        end

        function resetRow(P)
            if ~isempty(P.RowKey)
                reset(sheets(P), P.Ctx, {P.RowKey});
                refresh(P);
            end
        end

        function resetAll(P)
            S = sheets(P);
            n = height(S.Changes);
            text = gbd.calc.shared.say('drawpage_reset_ask', n);
            i = 1 + strcmp(language(P.Ctx), 'en');
            if n > 0 && confirmAction(P.Ctx, text{i}, gbd.ui.str('drawpage_reset_all', language(P.Ctx)))
                reset(S, P.Ctx);
                say(P, 'ok', 'drawpage_reset_done', n);
                refresh(P);
            end
        end

        function savePdf(P)
            if isempty(P.Chosen)
                return
            end
            s = sheet(sheets(P), P.Ctx, P.Chosen);
            file = char(askSaveFile(P.Ctx, '.pdf', [s.id '-' gbd.ui.str('drawpage_pdf_name', s.lang) '.pdf']));
            if isempty(file)
                return
            end
            made = gbd.cad.drw.previewPdf(s, file);
            say(P, 'ok', 'drawpage_pdf_done', made);
            showOutputMessage(P.Ctx, P.Message.Text, 'ok');
        end

        function editSheet(P)
            if isempty(P.Chosen)
                return
            end
            [ctx, lang] = deal(P.Ctx, language(P.Ctx));
            there = toolInputs(ctx, 'cad.sketch');
            if isstruct(there) && isfield(there, 'sheet') ...
                    && isequal(there, gbd.tools.cad.sheetToEdit(ctx, jsondecode(there.sheet).id))
                there = [];                         % a sheet as it is in the design: nothing is lost
            end
            if ~isempty(there) && ~confirmAction(ctx, gbd.ui.str('drawpage_edit_leave', lang), ...
                    gbd.ui.str('drawpage_edit_leave_yes', lang))
                return
            end
            setToolInputs(ctx, 'cad.sketch', gbd.tools.cad.sheetToEdit(ctx, P.Chosen));
            openTool(ctx, 'cad.sketch');
        end

        function tf = writeScripts(P)
            % The scripts of the drawings in the job of these parts, which is made when there is none.
            tf = false;
            S = state(P);
            if ~hasParts(P)
                made = writeScripts@gbd.tools.cad.CatiaPage(P);
                if ~made
                    return
                end
            end
            say(P, 'info', 'drawpage_planning');
            drawnow
            try
                F = drawJob(S, plan(sheets(P), P.Ctx, inScope(P)));
            catch err
                if strcmp(err.identifier, 'gbd:cad:olderJob')
                    say(P, 'warning', 'cadjob_older');
                    return
                end
                if ~startsWith(err.identifier, {'gbd:io:write', 'gbd:cad:staging'})
                    rethrow(err);
                end
                say(P, 'error', 'cadpages_write_failed', S.Job.user);
                return
            end
            tf = ~isempty([F.written, F.kept]);
            if ~isempty(F.left)
                say(P, 'warning', 'drawpage_left', strjoin(F.left, ', '));
            elseif isempty(F.written)
                say(P, 'ok', 'drawpage_kept', numel(F.kept), S.Job.user);
            else
                say(P, 'ok', 'drawpage_written', numel(F.written), S.Job.user);
            end
            refresh(P);
        end

        function runInCatia(P)
            if ~writeScripts(P)
                return
            end
            S = state(P);
            ids = inScope(P);
            only = strcat('drawing_', ids);
            at = ismember({P.List.id}, ids);
            if any(strcmp({P.List(at).partId}, 'assembly'))     % it needs every part
                only = [only, {S.Job.scripts(strcmp({S.Job.scripts.kind}, 'part')).partId}, {'assembly'}];
            else
                only = [only, {P.List(at).partId}];
            end
            working(P, @() runJob(S, jobOptions(P, struct('only', {only})), P.Opts.run));
            if ~isvalid(P)
                return
            end
            n = zeros(1, 3);
            for id = ids
                s = state(sheets(P), P.Ctx, id{1});
                n = n + [strcmp(s, 'pass'), any(strcmp(s, {'finding', 'not_evaluated'})), strcmp(s, 'not_drawn')];
            end
            if ~isempty(S.Stopped{1})
                say(P, 'warning', 'cadpages_as_given', S.Stopped);
            elseif n(1) == numel(ids)
                say(P, 'ok', 'drawpage_run_done', n(1), fullfile(S.Job.user, 'Resimler'));
            else
                say(P, 'warning', 'drawpage_run_mixed', n(1), n(2), n(3));
            end
            refresh(P);
        end

        function compareDrawings(P)
            S = state(P);
            readDrawings(S);
            if isempty(S.Drawings)
                say(P, 'warning', 'drawpage_compare_none');
            else
                n = [numel(S.Drawings), nnz(strcmp({S.Drawings.state}, 'pass'))];
                say(P, 'ok', 'drawpage_compared', n(1), n(2));
            end
            refresh(P);
        end

        function tf = planNext(P)
            tf = false;
            S = sheets(P);
            now = list(S, P.Ctx);
            if ~isequal({now.id}, {P.List.id})      % another design, or none: the page is about to be filled anew
                return
            end
            left = P.List(~cellfun(@(id) isPlanned(S, id), {P.List.id}));
            if ~isempty(left)
                sheet(S, P.Ctx, left(1).id);
                showList(P, S);
                showWarnings(P, S);
                tf = numel(left) > 1;
            end
        end
    end

    methods (Access = protected)
        function refresh(P)
            S = sheets(P);
            lang = language(P.Ctx);
            P.List = list(S, P.Ctx);
            if ~any(strcmp({P.List.id}, P.Chosen))
                P.Chosen = '';
                if ~isempty(P.List)
                    P.Chosen = P.List(1).id;
                end
            end
            P.LanguageField.Items = {gbd.ui.str('drawpage_turkish', lang), gbd.ui.str('drawpage_english', lang)};
            P.LanguageField.Value = S.Lang;
            P.RevisionField.Value = S.Revision;
            P.Scope.Items = {gbd.ui.str('drawpage_scope_one', lang), gbd.ui.str('drawpage_scope_all', lang)};
            if ~isempty(P.Chosen)
                s = sheet(S, P.Ctx, P.Chosen);
                if ~isequaln(P.Drawn, s)
                    gbd.cad.drw.preview(P.Axes, s);
                    P.Drawn = s;
                end
                showProposals(P, S, s, lang);
            end
            showList(P, S);
            whole = isempty(P.List) || strcmp(P.List(end).partId, 'assembly');
            P.SheetNote.Visible = matlab.lang.OnOffSwitchState(~whole);
            showChecks(P, S, lang);
            showWarnings(P, S);
            [mode, from] = gbd.cad.drw.gdtMode();
            P.ModeLabel.Text = sprintf(gbd.ui.str(['drawpage_mode_' mode], lang), from.catia);
            update(P.Coverage, P.coverage(), lang);
            showButtons(P);
            goOn(P);
        end

        function showButtons(P)
            showButtons@gbd.tools.cad.CatiaPage(P);
            on = @(tf) matlab.lang.OnOffSwitchState(tf);
            free = ~P.Busy && ~isempty(P.Chosen);
            for b = {'write', 'pdf', 'edit_sheet'}
                P.Buttons.(b{1}).Enable = on(free);
            end
            P.Buttons.run.Enable = on(free && answers(P));
            S = sheets(P);
            P.Buttons.reset_all.Enable = on(free && ~isempty(S.Changes));
            P.Buttons.reset_row.Enable = on(free && any(strcmp(S.Changes.key, P.RowKey)));
            J = state(P).Job;
            P.Buttons.compare.Enable = on(~P.Busy && ~isempty(J) && any(strcmp({J.scripts.kind}, 'drawing')));
        end

        function key = runTip(~)
            key = 'drawpage_run_tip';
        end

        function key = progressKey(P, file)
            key = progressKey@gbd.tools.cad.CatiaPage(P, file);
            if endsWith(file, '-resim.wsf')
                key = 'drawpage_running';
            end
        end
    end

    methods (Access = private)
        function build(P)
            % ---- the sheets
            [~, g] = tab(P, P.Tabs, 'drawpage_tab_sheets', {'fit', '1x', 'fit'});
            r = row(P, g, {'fit', 110, 'fit', 60, 'fit', 'fit', '1x'});
            h = label(P, r, 'drawpage_language');
            h.WordWrap = 'off';
            P.LanguageField = uidropdown(r, 'Items', {'tr', 'en'}, 'ItemsData', {'tr', 'en'}, ...
                'ValueChangedFcn', @(~, e) safely(P, @() setSheetLanguage(P, e.Value)));
            h = label(P, r, 'drawpage_revision');
            h.WordWrap = 'off';
            P.RevisionField = uieditfield(r, 'text', 'Value', 'A', ...
                'ValueChangedFcn', @(~, e) safely(P, @() setRevision(P, e.Value)));
            bindText(P, P.RevisionField, 'Tooltip', 'drawpage_revision_tip');
            P.Buttons.pdf = button(P, r, 'drawpage_pdf', 'drawpage_pdf_tip', @() savePdf(P));
            P.Buttons.edit_sheet = button(P, r, 'drawpage_edit_sheet', 'drawpage_edit_sheet_tip', @() editSheet(P));
            r = uigridlayout(g, [1 2], 'ColumnWidth', {'2x', '3x'}, 'Padding', [0 0 0 0], 'ColumnSpacing', 10, ...
                'BackgroundColor', P.BG);
            P.SheetTable = uitable(r, 'RowName', {}, 'FontSize', 12, 'SelectionType', 'row', 'Multiselect', 'off', ...
                'ColumnWidth', {92, '1x', 46, 50, 96}, ...
                'SelectionChangedFcn', @(~, e) safely(P, @() sheetChosen(P, e.Selection)));
            headings(P, P.SheetTable, 'drawpage_col_', P.SHEETS);
            bindText(P, P.SheetTable, 'Tooltip', 'drawpage_sheets_tip');
            holder = uigridlayout(r, [1 1], 'Padding', [0 0 0 0], 'BackgroundColor', P.BG);
            P.Axes = uiaxes(holder);
            P.Axes.Toolbar.Visible = 'off';
            P.SheetNote = label(P, g, 'drawpage_no_assembly');
            P.SheetNote.FontColor = P.AMBER;
            % ---- the tolerances
            [~, g] = tab(P, P.Tabs, 'drawpage_tab_tolerances', {'fit', '3x', 'fit', 'fit', 'fit', '1x'});
            P.ToleranceGrid = g;
            P.PartLabel = label(P, g);
            P.ProposalTable = uitable(g, 'RowName', {}, 'FontSize', 12, 'SelectionType', 'row', ...
                'Multiselect', 'off', 'ColumnEditable', [false false true true false false true], ...
                'ColumnFormat', {'char', 'char', 'char', 'char', 'char', 'char', 'logical'}, ...
                'ColumnWidth', {150, '2x', 84, 84, '2x', 84, 64}, ...
                'CellEditCallback', @(~, e) safely(P, @() cellEdited(P, e)), ...
                'SelectionChangedFcn', @(~, e) safely(P, @() proposalChosen(P, e.Selection)));
            headings(P, P.ProposalTable, 'drawpage_col_', P.PROPOSALS);
            P.SourceLabel = label(P, g);
            r = row(P, g, {'fit', 'fit', '1x'});
            P.Buttons.reset_row = button(P, r, 'drawpage_reset_row', 'drawpage_reset_row_tip', @() resetRow(P));
            P.Buttons.reset_all = button(P, r, 'drawpage_reset_all', 'drawpage_reset_all_tip', @() resetAll(P));
            P.NoRuleLabel = label(P, g, 'drawpage_norule');
            P.NoRuleTable = uitable(g, 'RowName', {}, 'FontSize', 12, 'ColumnWidth', {'2x', '5x'});
            headings(P, P.NoRuleTable, 'drawpage_col_', {'surface', 'reason'});
            % ---- CATIA
            [~, g] = tab(P, P.Tabs, 'drawpage_tab_catia', {'fit', 'fit', 'fit', 'fit', 'fit', '1x'});
            folderRow(P, g);
            linkRow(P, g);
            r = row(P, g, {190, 'fit', 'fit', 'fit', 'fit', '1x'});
            P.Scope = uidropdown(r, 'Items', {'one', 'all'}, 'ItemsData', {'one', 'all'});
            P.Buttons.write = button(P, r, 'drawpage_write', 'drawpage_write_tip', @() writeScripts(P));
            P.Buttons.run = mainButton(P, r, 'cadpages_run', @() runInCatia(P));
            P.Buttons.stop = button(P, r, 'cadpages_stop', 'cadpages_stop_tip', @() stopRun(P));
            P.Buttons.compare = button(P, r, 'drawpage_compare', 'drawpage_compare_tip', @() compareDrawings(P));
            P.ModeLabel = label(P, g);
            P.ModeLabel.FontColor = P.MUTED;
            P.CompareLabel = label(P, g);
            P.Checks = gbd.tools.CheckTable(g);
            % ---- the other tabs
            [P.WarningTab, g] = tab(P, P.Tabs, '', {'1x'});
            P.Warnings = gbd.tools.WarningTable(g, @(id) focusField(P, id));
            [~, g] = tab(P, P.Tabs, 'cadpages_tab_coverage', {'fit', '1x'});
            label(P, g, 'drawpage_coverage_intro');
            P.Coverage = gbd.tools.CoverageTable(g);
            guide(P, P.Tabs, 'drawpage_guide_');
        end

        function S = sheets(P)
            S = gbd.tools.cad.DrawingState.of(P.Ctx);
        end

        function tf = hasParts(P)
            % A job of the parts as they are now, the assembly too when its sheet is wanted.
            S = state(P);
            what = {};
            if any(strcmp(inScope(P), P.List(end).id)) && strcmp(P.List(end).partId, 'assembly')
                what = {'assembly'};
            end
            tf = isCurrent(S, what{:}) && isfolder(S.Job.user) && numel(S.Job.plan.parts) == numel(S.Plan.parts);
        end

        function ids = inScope(P)
            ids = {P.Chosen};
            if strcmp(P.Scope.Value, 'all')
                ids = {P.List.id};
            end
        end

        function sheetChosen(P, r)
            if ~isempty(r)
                choose(P, P.List(r(1)).id);
            end
        end

        function proposalChosen(P, r)
            if ~isempty(r) && r(1) <= numel(P.Rows)
                P.RowKey = P.Rows(r(1)).key;
                showSource(P);
                showButtons(P);
            end
        end

        function cellEdited(P, e)
            columns = P.PROPOSALS;
            edit(P, e.Indices(1), columns{e.Indices(2)}, e.NewData);
        end

        % ------------------------------------------------------------ what is shown

        function showList(P, S)
            lang = language(P.Ctx);
            [data, states] = deal(cell(numel(P.List), 5), cell(1, numel(P.List)));
            for k = 1:numel(P.List)
                x = P.List(k);
                [paper, scale] = deal('…');
                if isPlanned(S, x.id)
                    s = sheet(S, P.Ctx, x.id);
                    [paper, scale] = deal(s.size, s.scaleText);
                end
                states{k} = state(S, P.Ctx, x.id);
                data(k, :) = {x.id, x.(['name_' lang]), paper, scale, stateWord(states{k}, lang)};
            end
            if ~isequal(P.SheetTable.Data, data)
                P.SheetTable.Data = data;
                removeStyle(P.SheetTable);
                paint(P, P.SheetTable, states, 5);
            end
            k = find(strcmp({P.List.id}, P.Chosen), 1);
            if ~isequal(P.SheetTable.Selection, k)
                P.SheetTable.Selection = k;
            end
        end

        function paint(P, table, states, column)
            colors = {'pass', P.GREEN; 'finding', P.RED; 'not_evaluated', P.AMBER; 'changed', P.AMBER};
            for c = 1:size(colors, 1)
                r = find(strcmp(states, colors{c, 1}));
                if ~isempty(r)
                    addStyle(table, uistyle('FontColor', colors{c, 2}, 'FontWeight', 'bold'), 'cell', ...
                        [r(:), column * ones(numel(r), 1)]);
                end
            end
        end

        function showProposals(P, S, s, lang)
            x = P.List(strcmp({P.List.id}, s.id));
            P.Rows = struct('key', {}, 'list', {}, 'field', {}, 'item', {}, 'removed', {}, 'wrong', {});
            data = cell(0, 7);
            none = cell(0, 2);
            whole = strcmp(s.kind, 'assembly');
            if ~whole
                J = state(P);
                part = J.All.parts(strcmp({J.All.parts.id}, s.partId));
                W = warnings(S, s.id);
                T = s.proposals;
                for k = 1:size(P.LISTS, 1)
                    [name, field] = P.LISTS{k, :};
                    for t = reshape(T.(name), 1, [])
                        add(name, field, t, false);
                    end
                    for q = reshape(T.removed, 1, [])
                        if strcmp(q.list, name)
                            add(name, field, q.item, true);
                        end
                    end
                end
                for t = reshape(T.noRule, 1, [])
                    none(end + 1, :) = {surfaceWord(part, t.surfaceId, lang), t.(['reason_' lang])}; %#ok<AGROW>
                end
            end
            key = 'drawpage_part';
            if whole
                key = 'drawpage_part_assembly';
            end
            P.PartLabel.Text = sprintf(gbd.ui.str(key, lang), s.id, x.(['name_' lang]));
            P.ProposalTable.Data = data;
            removeStyle(P.ProposalTable);
            addStyle(P.ProposalTable, uistyle('HorizontalAlignment', 'right'), 'column', 3);
            mark(find([P.Rows.removed]), uistyle('FontColor', P.FAINT));
            mark(find(ismember({P.Rows.key}, S.Changes.key)), uistyle('FontWeight', 'bold'));
            mark(find([P.Rows.wrong]), uistyle('BackgroundColor', [0.996 0.886 0.886]));
            P.NoRuleTable.Data = none;
            some = {0, 'fit', '1x'};
            P.ToleranceGrid.RowHeight(5:6) = some([1 1] + ~isempty(none) * [1 2]);
            P.NoRuleTable.Visible = matlab.lang.OnOffSwitchState(~isempty(none));
            P.NoRuleLabel.Visible = P.NoRuleTable.Visible;
            r = find(strcmp({P.Rows.key}, P.RowKey), 1);
            P.ProposalTable.Selection = r;
            if ~isempty(r)
                scroll(P.ProposalTable, 'row', r);
            end
            showSource(P);

            function add(name, field, t, removed)
                wrong = any(strcmp({W.field}, t.key) & ~strcmp({W.severity}, 'info'));
                P.Rows(end + 1) = struct('key', t.key, 'list', name, 'field', field, 'item', t, ...
                    'removed', removed, 'wrong', wrong);
                [kind, value, datums] = wordsOf(name, t, lang);
                origin = gbd.ui.str(['drawpage_origin_' choiceOf(t.origin)], lang);
                data(end + 1, :) = {kind, surfaceWord(part, t.surfaceId, lang), value, datums, t.(['source_' lang]), origin, removed};
            end

            function mark(rows, style)
                if ~isempty(rows)
                    addStyle(P.ProposalTable, style, 'row', rows);
                end
            end
        end

        function showSource(P)
            lang = language(P.Ctx);
            text = gbd.ui.str('drawpage_edit_how', lang);
            r = find(strcmp({P.Rows.key}, P.RowKey), 1);
            if isempty(P.Rows)
                text = '';
            elseif ~isempty(r)
                t = P.Rows(r).item;
                text = t.(['source_' lang]);
                if isfield(t, ['explain_' lang]) && ~isempty(t.(['explain_' lang]))
                    text = [text newline t.(['explain_' lang])];
                end
            end
            P.SourceLabel.Text = text;
        end

        function showChecks(P, S, lang)
            J = state(P);
            word = '';
            if ~isempty(P.Chosen)
                word = state(S, P.Ctx, P.Chosen);
            end
            checks = gbd.calc.check();
            if ~isempty(J.Drawings) && any(strcmp({J.Drawings.id}, P.Chosen)) && ~strcmp(word, 'none')
                C = J.Drawings(strcmp({J.Drawings.id}, P.Chosen));
                checks = C.rows;
                key = 'drawpage_check_same';
                if strcmp(word, 'changed')
                    key = 'drawpage_check_old';
                end
                text = sprintf(gbd.ui.str(key, lang), P.Chosen, C.(['text_' lang]));
            else
                text = sprintf(gbd.ui.str('drawpage_check_none', lang), P.Chosen);
            end
            P.CompareLabel.Text = text;
            update(P.Checks, checks, lang);
        end

        function showWarnings(P, S)
            lang = language(P.Ctx);
            P.W = gbd.calc.warn();
            for x = P.List
                P.W = [reshape(P.W, 1, []), warnings(S, x.id)];
            end
            update(P.Warnings, P.W, lang, @(id) sheetOf(P, id));
            P.WarningTab.Title = sprintf(gbd.ui.str('cadpages_tab_warnings', lang), gbd.ui.fmt(numel(P.W), lang));
        end

        function name = sheetOf(P, id)
            % The sheet a warning belongs to.
            name = char(extractAfter(id, 'sheet:'));
            at = strcmp({P.List.partId}, char(extractBefore(id, '/')));
            if any(at)
                name = P.List(at).id;
            end
        end

        % ------------------------------------------------------------ the sheets in the background

        function goOn(P)
            % Plans the other sheets while the page is open and MATLAB has nothing else to do.
            S = sheets(P);
            if ~P.Opts.background || ~isempty(P.Behind) || P.Busy ...
                    || all(cellfun(@(id) isPlanned(S, id), {P.List.id}))
                return
            end
            P.Behind = timer('Name', 'GearboxDesigner sheets', 'ExecutionMode', 'fixedSpacing', ...
                'StartDelay', 0.5, 'Period', 0.1, 'TimerFcn', @(t, ~) step(t));
            start(P.Behind);

            function step(t)
                if ~isvalid(P) || ~isvalid(P.SheetTable)
                    stop(t);
                    return
                elseif P.Busy
                    return
                end
                try
                    more = planNext(P);
                catch err
                    more = false;
                    reportError(P.Ctx, err);
                end
                if ~more
                    stopBehind(P);
                end
            end
        end

        function stopBehind(P)
            if ~isempty(P.Behind) && isvalid(P.Behind)
                stop(P.Behind);
                delete(P.Behind);
            end
            P.Behind = [];
        end
    end
end

% ================================================================ local functions

function [kind, value, datums] = wordsOf(list, t, lang)
% The first cells of a proposal: what it is, its value as it stands on the sheet, its datums.
datums = '';
switch list
    case 'fits'
        kind = gbd.ui.str('drawpage_kind_fit', lang);
        value = t.class;
    case 'classes'
        kind = gbd.ui.str(['drawpage_kind_' t.kind], lang);
        value = t.class;
    case 'surfaces'
        kind = gbd.ui.str('drawpage_kind_Ra', lang);
        value = gbd.cad.drw.fmtValue(t.Ra, lang);
    otherwise
        kind = gbd.ui.str(['choice_gdt_characteristic_' t.characteristic], lang);
        value = gbd.cad.drw.fmtValue(t.value_mm, lang);
        datums = '—';
        if ~isempty(t.datumRefs)
            datums = strjoin(t.datumRefs, ' | ');
        end
end
end

function name = surfaceWord(part, id, lang)
words = gbd.cad.drw.surfaceName(part, part.surfaces(strcmp({part.surfaces.id}, id)));
name = words{1 + strcmp(lang, 'en')};
end

function id = choiceOf(origin)
id = 'rule';
if ~strcmp(origin, 'kural')
    id = 'user';
end
end

function s = stateWord(state, lang)
if any(strcmp(state, {'none', 'not_drawn', 'changed'}))
    s = gbd.ui.str(['drawpage_state_' state], lang);
else
    s = gbd.ui.str(['page_state_' state], lang);
end
end
