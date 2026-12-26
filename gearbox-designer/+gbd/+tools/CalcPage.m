classdef CalcPage < gbd.tools.Page
%CALCPAGE The standard page of a calculator, drawn from its definition and its result.
%   P = gbd.tools.CalcPage(parent, ctx, entry) draws the page of the catalog entry entry
%   (gbd.tools.catalog, its calc and compute handles filled) in parent, with ctx its
%   context (gbd.tools.Page). The calculator's spec() gives the inputs, the panels, the
%   coverage and fromDesign (gbd.calc.validateSpec); its compute(in) the result
%   (gbd.calc.validateOut).
%
%   Left: the inputs by section, each with its label, its symbol typeset by TeX, its
%   field and its unit. The label stands on a line of its own above the field, over the
%   whole width, so it is never cut. The tooltip of a field gives
%   its label and unit, what the input is (gbd.calc.helpText, for an input that has such a
%   text), where the value comes from, its allowed range and the source of the current
%   value: default, user or "from the design: <trace entry>". An input with an explanation
%   has a button "?" that shows the same lines in a box under the inputs, and hides them
%   again. A field with a list of options shows under it the drawing of the chosen one and what
%   it is, and opens all of them as cards in place (gbd.tools.PictureChoice, data/choices).
%   Under the inputs Compute, Take from the design (with the
%   list of input sets when the design gives several; hidden when the calculator takes
%   nothing from a design), Reset and the message line of the page.
%   Right: the headline (large; green when it passes, red for a finding, amber when it
%   is not evaluated, faint behind the stale mark once an input changed; its value with
%   three digits and, when the result has one, its limit in words, gbd.ui.resultCause; an
%   infinite value, here and in the tables, as ∞ with its cause, '∞ (yük yok)' when the
%   result's load is zero, out.zero_load, gbd.ui.valueText), the summary, the export
%   buttons (Copy the result, CSV, Excel, PDF: off while there is no result or it is
%   stale, their tooltip then saying why and to compute), the warnings, a card each
%   (gbd.tools.WarningTable; a click shows the field), the drawings in tabs (hidden when
%   there are none), the results table, the four panels (How to use, open at first; Where
%   the values come from; Formulas, drawn as images when first opened; Assumptions and
%   scope), the checks and the coverage. The tables show their texts whole, on as many
%   lines as they need (gbd.tools.TextTable).
%
%   The inputs and the last result live in the context, and the context's result is
%   always that of the context's inputs: every change of an input writes setToolInputs
%   and clears the context's result (the page itself keeps showing its result as stale
%   until the next compute), compute writes setToolInputs and setToolResult (so a
%   calculation at the defaults is kept in the project too), and a page built again
%   reads both. A
%   number the field cannot read is refused there with a red message and never reaches
%   compute; a blank field is []. An error of compute or of a drawing is shown in red
%   and given to reportError; nothing escapes a callback.
%
%   Methods, besides those of gbd.tools.Page:
%     setInput(P, id, v)     a number, or text in the page's language; a choice; a table
%     setInputs(P, S)        the inputs of a project: set, with the context's result
%                            when S is the context's inputs (the shell computes a
%                            project's results), with none otherwise; the context is
%                            not written (the shell does that)
%     compute(P)             computes with the inputs and shows the result
%     takeFromDesign(P, k)   the values of input set k of the shown design
%     take(P, given)         the inputs another page hands over, with their result when it
%                            has one (the page FEA sonuçları)
%     reset(P)               every input back to its default, after a confirmation
%     goToWarning(P, k)      shows the field of warning k
%     togglePanel(P, name)   opens or closes panel name (howto, sources, formulas, scope)
%     tf = isPanelOpen(P, name)
%   and the exports of the result, in the language of the interface:
%     text = copyResult(P)          the main result (label, value, unit, state), the
%                                   summary and the rows of the results table, their
%                                   cells separated by tabs, to the clipboard (copyText)
%     [file, ok] = exportPdf(P, file)   the full report of the calculation (document(P),
%                                   gbd.report.calcDocument) as a PDF; without Edge as HTML
%     file = exportExcel(P, file)   all its data (datasets(P), gbd.report.calcDatasets) as a
%                                   workbook: inputs, results, checks and the numbers behind
%                                   every drawing
%     folder = exportCsv(P, folder) the same data as CSV files, one per table
%     folder = exportCad(P, root)   the CATIA scripts of the part a calculation gives (its
%                                   out.cad); the button shows only for such a calculation
%   gbd.tools.writePage writes them, asks for the file or folder when none is given and
%   gives the message. Without a result, or with a stale one, each is refused: nothing is
%   written and the message line says why and to compute first; file is then ''. Nothing is
%   thrown.

    properties (SetAccess = private)
        Spec                % the page definition, spec() of the calculator
        In                  % the inputs, one field per input
        Out = []            % the last result of compute, [] for none
        Stale = false       % an input changed after that result
        Sources = struct()  % the source of each input's value, as shown
        Highlighted = ''    % the input whose field is highlighted, '' for none
        Fields = struct()   % the field of each input
        Pictures = struct() % the drawings under a list of options (gbd.tools.PictureChoice)
        Headline            % the main result line
        Summary             % the one-line summary
        FigureTabs          % the tab group of the drawings
        ResultsTable        % the results table (gbd.tools.TextTable)
        Warnings            % gbd.tools.WarningTable
        Checks              % gbd.tools.CheckTable
        Coverage            % gbd.tools.CoverageTable
        Panels = struct()   % per panel name: Button (its heading) and Body
        Buttons = struct()  % compute, fromDesign, reset, copy
        FromDesignList      % the input sets of the design, when there are several
        Message             % the message line under the buttons
        Help                % the box with the explanation of an input
    end

    properties (Constant, Access = private)
        PANELS = {'howto', 'sources', 'formulas', 'scope'}
        FORMULA_WIDTH = 520     % widest formula line, pixels (gbd.report.texImage)
        FIGURE_HEIGHT = 320     % height of the drawing tabs, pixels
    end

    properties (Access = private)
        Entry                   % the catalog entry
        SampleLabels = struct() % id -> the label of an input whose default is a sample
        Origins = struct()      % per input: kind 'default', 'user' or 'design', and the
                                % title_tr, title_en of its trace entry
        Design = {}             % {tr, en}: the design and the part of it the values were
                                % last taken from, {} for none
        Sets = []               % the input sets of the shown design
        FromDesignWhy = ''      % the dictionary id of why there are none
        InputsGrid              % the scrollable grid around the inputs
        ResultGrid              % the scrollable grid of the right column
        Rows = struct()         % the row of each part of the right column
        Open = struct()         % per panel: open or not
        FormulaImages = struct()    % per language: the formula page and its height
        FormulaLang = ''        % the language of the formula page shown
        MessageFcn = []         % the message as a function of the language
        Helped = ''             % the input whose explanation is shown, '' for none
        HighlightTimer = []     % ends the highlight of a field
        HighlightBack = []      % the background of the highlighted field
    end

    methods
        function P = CalcPage(parent, ctx, entry)
            P@gbd.tools.Page(parent, ctx, entry.id);
            P.Entry = entry;
            P.Spec = entry.calc();
            lost = takeInputs(P, toolInputs(ctx, P.Id));
            P.Out = toolResult(ctx, P.Id);
            P.Stale = ~isempty(lost) && ~isempty(P.Out);
            build(P);
            lang = language(ctx);
            P.MessageFcn = notListed(P, lost, 'page_kept_not_listed', {});
            showMessage(P);
            showInputs(P, lang);
            showResult(P, lang);
            update(P.Coverage, P.Spec.coverage, lang);
            designChanged(P);
        end

        function delete(P)
            stopTimer(P.HighlightTimer);
        end

        function relabel(P)
            % Every text in the language of the interface, the drawings again.
            relabel@gbd.tools.Page(P);
            lang = language(P.Ctx);
            showInputs(P, lang);
            showResult(P, lang);
            update(P.Coverage, P.Spec.coverage, lang);
            showFromDesign(P, lang);
            showMessage(P);
            showHelp(P, P.Helped);
            for name = P.PANELS
                showPanel(P, name{1}, lang);
            end
        end

        function designChanged(P)
            % The input sets of the shown design; none, and why, when there is no
            % design, when it failed or went stale (fromDesign is then not called). An
            % error of fromDesign is the red message page_from_design_error.
            P.Sets = [];
            P.FromDesignWhy = '';
            if ~isempty(P.Spec.fromDesign)
                res = designResult(P.Ctx);
                if isempty(res)
                    P.FromDesignWhy = 'page_tip_from_design_none';
                elseif isfield(res, 'ok') && ~res.ok
                    P.FromDesignWhy = 'page_tip_from_design_failed';
                elseif designStale(P.Ctx)
                    P.FromDesignWhy = 'page_tip_from_design_stale';
                else
                    try
                        P.Sets = P.Spec.fromDesign(res);
                    catch err
                        P.Sets = [];
                        failed(P, 'page_from_design_error', err);
                    end
                    if isempty(P.Sets)
                        P.FromDesignWhy = 'page_tip_from_design_empty';
                    end
                end
            end
            showFromDesign(P, language(P.Ctx));
        end

        function tf = focusField(P, id)
            % The field of input id scrolled into view, focused (in a visible window)
            % and highlighted for about three seconds; false when there is no such input.
            tf = ischar(id) && isfield(P.Fields, id);
            if ~tf
                return
            end
            h = P.Fields.(id);
            try
                scroll(P.InputsGrid, h);
            catch                                   % a component it cannot scroll to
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
            P.HighlightBack = h.BackgroundColor;
            h.BackgroundColor = P.HIGHLIGHT_COLOR;
            P.HighlightTimer = timer('Tag', 'gbd.tools.CalcPage.highlight', 'StartDelay', 3, ...
                'ExecutionMode', 'singleShot', ...
                'TimerFcn', @(~, ~) highlightEnded(P), 'StopFcn', @(t, ~) delete(t));
            start(P.HighlightTimer);
        end

        function setInput(P, id, v)
            % Input id set to v: a number or text in the language of the page (blank
            % text is no value; text that is no number is refused at the field), the
            % value of a choice, or a table.
            d = inputOf(P, id);
            lang = language(P.Ctx);
            if strcmp(d.type, 'number') && (ischar(v) || isstring(v))
                text = char(v);
                v = gbd.ui.parseNum(text, lang);
                if ~isempty(v) && (~isscalar(v) || isnan(v))
                    refuse(P, d, text, lang);
                    return
                end
            elseif strcmp(d.type, 'choice')
                v = char(v);
            end
            P.In.(id) = v;
            P.Origins.(id) = origin('user', {'', ''});
            P.MessageFcn = [];
            showMessage(P);
            showField(P, d, lang);
            changed(P);
        end

        function setInputs(P, S)
            % The inputs of a project: those S holds, the defaults for the rest. The
            % result is the context's when S is the context's inputs, none otherwise.
            % The shell writes the inputs and their result to the context itself.
            lost = takeInputs(P, S);
            P.Out = [];
            if isequal(S, toolInputs(P.Ctx, P.Id))
                P.Out = toolResult(P.Ctx, P.Id);
            end
            P.Stale = ~isempty(lost) && ~isempty(P.Out);
            P.MessageFcn = notListed(P, lost, 'page_kept_not_listed', {});
            lang = language(P.Ctx);
            showMessage(P);
            showInputs(P, lang);
            showResult(P, lang);
        end

        function compute(P)
            % The calculation with the inputs: its result shown and kept in the context.
            % A programming error of compute, or a result the page cannot show, is a red
            % message and goes to reportError; the result shown before stays.
            try
                out = P.Entry.compute(P.In);
                gbd.calc.validateOut(out, P.Spec);
            catch err
                failed(P, 'page_compute_error', err);
                return
            end
            P.Out = out;
            P.Stale = false;
            setToolInputs(P.Ctx, P.Id, P.In);
            setToolResult(P.Ctx, P.Id, out);
            P.MessageFcn = [];
            showMessage(P);
            showResult(P, language(P.Ctx));
        end

        function takeFromDesign(P, k)
            % The values of input set k of the shown design; the inputs not in the set
            % stay as they are. Each value's source names its trace entry.
            if k < 1 || k > numel(P.Sets)
                return
            end
            s = P.Sets(k);
            res = designResult(P.Ctx);
            lost = cell(0, 2);
            for id = reshape(fieldnames(s.values), 1, [])
                if ~isfield(P.Fields, id{1})
                    continue
                end
                if ~inList(inputOf(P, id{1}), s.values.(id{1}))
                    lost(end + 1, :) = {id{1}, s.values.(id{1})}; %#ok<AGROW>
                    continue
                end
                P.In.(id{1}) = s.values.(id{1});
                P.Origins.(id{1}) = origin('design', traceTitle(s, id{1}, res));
            end
            P.Design = strcat(designName(res), {': '}, {s.label_tr, s.label_en});
            lang = language(P.Ctx);
            showInputs(P, lang);
            changed(P);
            P.MessageFcn = @(l) sprintf(gbd.ui.str('page_taken', l), s.(['label_' l]));
            P.Message.FontColor = P.GREEN;
            if ~isempty(lost)
                P.MessageFcn = notListed(P, lost, 'page_taken_not_listed', {s.label_tr, s.label_en});
            end
            showMessage(P);
        end

        function take(P, given)
            % The inputs another page hands over and, when it has one, their result
            % (gbd.tools.design.FeaPage). given has the fields in, all inputs; titles, per
            % input that comes from a design {tr, en}: where from; design, the design in
            % words {tr, en}; out, the result or [].
            takeInputs(P, given.in);
            for id = reshape(fieldnames(given.titles), 1, [])
                P.Origins.(id{1}) = origin('design', given.titles.(id{1}));
            end
            P.Design = given.design;
            P.Out = given.out;
            P.Stale = false;
            setToolInputs(P.Ctx, P.Id, P.In);
            setToolResult(P.Ctx, P.Id, P.Out);
            key = 'fea_taken';
            if isempty(P.Out)
                key = 'fea_taken_values';
            end
            P.MessageFcn = @(l) sprintf(gbd.ui.str(key, l), P.Design{1 + strcmp(l, 'en')});
            P.Message.FontColor = P.GREEN;
            showMessage(P);
            lang = language(P.Ctx);
            showInputs(P, lang);
            showResult(P, lang);
        end

        function reset(P)
            % Every input back to its default and the result cleared, once confirmed.
            lang = language(P.Ctx);
            if ~confirmAction(P.Ctx, gbd.ui.str('page_reset_confirm', lang), gbd.ui.str('page_reset', lang))
                return
            end
            endHighlight(P);
            takeInputs(P, []);
            P.Out = [];
            P.Stale = false;
            setToolInputs(P.Ctx, P.Id, P.In);
            setToolResult(P.Ctx, P.Id, []);
            P.MessageFcn = [];
            showMessage(P);
            showInputs(P, lang);
            showResult(P, lang);
        end

        function goToWarning(P, k)
            % The field of warning k shown; nothing for a warning without a field.
            if ~isempty(P.Out) && k >= 1 && k <= numel(P.Out.warnings) && ~isempty(P.Out.warnings(k).field)
                focusField(P, P.Out.warnings(k).field);
            end
        end

        function togglePanel(P, name)
            % Panel name opened when closed, closed when open.
            if ~isfield(P.Open, name)
                error('gbd:tools:panel', 'The page has no panel ''%s''.', name);
            end
            P.Open.(name) = ~P.Open.(name);
            showPanel(P, name, language(P.Ctx));
        end

        function tf = isPanelOpen(P, name)
            tf = P.Open.(name);
        end

        function text = copyResult(P)
            % The main result, the summary and the rows of the results table, their
            % cells separated by tabs, to the clipboard; '' when refused or not copied.
            text = '';
            if refused(P)
                return
            end
            lang = language(P.Ctx);
            h = P.Out.headline;
            tab = char(9);
            cause = outputCause(P.Out);
            lines = {strjoin({h.(['label_' lang]), numberText(h.value, lang, cause), h.unit, ...
                gbd.ui.stateWord(h.state, lang)}, tab), P.Out.(['summary_' lang])};
            R = resultRows(P.Out.rows, lang, cause);
            for k = 1:size(R, 1)
                lines{end + 1} = strjoin(R(k, :), tab); %#ok<AGROW>
            end
            text = strjoin(lines, newline);
            try
                copyText(P.Ctx, text);
            catch err
                say(P, @(l) sprintf(gbd.ui.str('export_copy_failed', l), err.message), P.RED);
                text = '';
                return
            end
            say(P, @(l) gbd.ui.str('export_copied', l), P.GREEN);
        end

        function folder = exportCsv(P, folder)
            % All the data as CSV files in folder (asked for when not given).
            if nargin < 2
                folder = '';
            end
            folder = export(P, 'csv', folder);
        end

        function file = exportExcel(P, file)
            % All the data as a workbook.
            if nargin < 2
                file = '';
            end
            file = export(P, 'excel', file);
        end

        function [file, ok] = exportPdf(P, file)
            % The full report as a PDF; ok false when the HTML was written in its place.
            if nargin < 2
                file = '';
            end
            [file, ok] = export(P, 'pdf', file);
        end

        function folder = exportCad(P, root)
            % The CATIA scripts of the part of the calculation, in a new folder inside root
            % (asked for when not given); '' when nothing was written.
            folder = '';
            if refused(P) || ~isfield(P.Out, 'cad')
                return
            end
            if nargin < 2 || isempty(root)
                root = char(chooseOutputFolder(P.Ctx));
            end
            if isempty(root)
                return
            end
            job = gbd.cad.writeJob(P.Out.cad(), root, struct('lang', language(P.Ctx)));
            folder = job.user;
            [~, why] = gbd.cad.lostScripts(job);
            if isempty(why{1})
                say(P, @(l) sprintf(gbd.ui.str('page_cad_written', l), folder), P.GREEN);
            else
                say(P, @(l) why{1 + strcmp(l, 'en')}, P.AMBER);
            end
        end

        function t = titles(P)
            % The title of the calculator.
            t = {P.Entry.title_tr, P.Entry.title_en};
        end

        function B = document(P)
            % The full report of the calculation shown.
            B = [];
            if isempty(exportWhy(P))
                B = gbd.report.calcDocument(P.Entry, P.Spec, P.In, P.Out, P.Origins, P.Design);
            end
        end

        function D = datasets(P)
            % Everything the calculation shown took in and gave out.
            D = [];
            if isempty(exportWhy(P))
                D = gbd.report.calcDatasets(P.Entry, P.Spec, P.In, P.Out, P.Origins);
            end
        end

        function key = exportWhy(P)
            % Why the result cannot be exported now, as a dictionary id; '' when it can.
            key = '';
            if isempty(P.Out)
                key = 'export_need_compute';
            elseif P.Stale
                key = 'export_need_fresh';
            end
        end
    end

    % ================================================================ building
    methods (Access = private)
        function build(P)
            main = uigridlayout(P.Root, [1 2], 'ColumnWidth', {'2x', '3x'}, ...
                'Padding', [12 12 12 12], 'ColumnSpacing', 16, 'BackgroundColor', P.WHITE);
            buildInputs(P, main);
            buildResult(P, main);
        end

        function buildInputs(P, main)
            % The left column: the inputs by section, the box of an explanation, the
            % buttons and the message line.
            S = P.Spec;
            left = uigridlayout(main, [4 1], 'RowHeight', {'fit', '1x', 0, 'fit'}, ...
                'Padding', [0 0 0 0], 'BackgroundColor', P.WHITE);
            heading(P, left, 'page_inputs');
            sections = unique({S.inputs.section_tr}, 'stable');
            pictured = strcmp({S.inputs.type}, 'choice') & cellfun(@(id) gbd.tools.PictureChoice.has(id), {S.inputs.id});
            n = numel(sections) + 2 * numel(S.inputs) + sum(strcmp({S.inputs.type}, 'table')) + sum(pictured);
            % The inputs stand in a grid of their own inside the one that scrolls. In a grid
            % that scrolls itself a table or a picture keeps the width it had before the
            % scroll bar took its place, and the whole column can then be moved sideways.
            P.InputsGrid = uigridlayout(left, [1 1], 'RowHeight', {'fit'}, 'Scrollable', 'on', ...
                'Padding', [0 0 0 0], 'BackgroundColor', P.WHITE);
            g = uigridlayout(P.InputsGrid, [n 4], 'ColumnWidth', {'fit', '1x', 'fit', 'fit'}, ...
                'Padding', [0 4 8 4], 'RowSpacing', 3, 'ColumnSpacing', 6, 'BackgroundColor', P.WHITE);
            heights = cell(1, n);
            r = 0;
            for sec = sections
                group = reshape(S.inputs(strcmp({S.inputs.section_tr}, sec{1})), 1, []);
                r = r + 1;
                heights{r} = 28;
                h = uilabel(g, 'Tag', 'section', 'FontWeight', 'bold', 'FontSize', 13, 'FontColor', P.INK);
                place(h, r, [1 4]);
                first = group(1);
                bind(P, h, 'Text', @(lang) first.(['section_' lang]));
                for d = group
                    r = r + 2;                      % the label, then its field
                    heights([r - 1, r]) = {'fit', 26};
                    label = uilabel(g, 'Tag', ['label.' d.id], 'FontColor', P.INK, 'WordWrap', 'on');
                    place(label, r - 1, [1 4]);
                    if gbd.calc.isSample(d)         % marked until a design or the user gives it
                        label.Interpreter = 'html';
                        bind(P, label, 'Text', @(lang) labelText(P, d, lang));
                        P.SampleLabels.(d.id) = label;
                    else
                        bind(P, label, 'Text', @(lang) d.(['label_' lang]));
                    end
                    place(uilabel(g, 'Text', d.symbol, 'Interpreter', 'tex', 'Tag', ['symbol.' d.id], ...
                        'FontColor', P.INK), r, 1);
                    place(uilabel(g, 'Text', d.unit, 'Tag', ['unit.' d.id], 'FontColor', P.MUTED), r, 3);
                    id = d.id;
                    if ~isempty(gbd.calc.helpText(P.Id, d, 'tr'))
                        b = uibutton(g, 'Text', '?', 'Tag', ['help.' id], 'FontWeight', 'bold', ...
                            'FontColor', P.BLUE, 'BackgroundColor', P.WHITE, ...
                            'ButtonPushedFcn', @(~, ~) safely(P, @() toggleHelp(P, id)));
                        bindText(P, b, 'Tooltip', 'page_tip_help');
                        place(b, r, 4);
                    end
                    switch d.type
                        case 'number'
                            f = uieditfield(g, 'text', 'HorizontalAlignment', 'right', ...
                                'ValueChangedFcn', @(~, e) safely(P, @() setInput(P, id, e.Value)));
                            place(f, r, 2);
                        case 'choice'
                            f = uidropdown(g, 'Items', {}, ...
                                'ValueChangedFcn', @(~, e) safely(P, @() setInput(P, id, e.Value)));
                            place(f, r, 2);
                            if isempty([d.symbol d.unit])   % the list has the whole width
                                f.Layout.Column = [1 3];
                            end
                            if gbd.tools.PictureChoice.has(id)
                                r = r + 1;
                                P.Pictures.(id) = gbd.tools.PictureChoice(g, id, ...
                                    @(v) safely(P, @() setInput(P, id, v)));
                                place(P.Pictures.(id).Component, r, [1 4]);
                                heights{r} = 66;
                            end
                        otherwise
                            f = uitable(g, 'RowName', {}, 'ColumnEditable', true, 'FontSize', 12, ...
                                'CellEditCallback', @(~, e) safely(P, @() editCell(P, id, e)));
                            r = r + 1;
                            heights{r} = tableHeight(height(d.default));
                            place(f, r, [1 4]);
                    end
                    P.Fields.(id) = f;
                end
            end
            g.RowHeight = heights;

            P.Help = uilabel(left, 'Text', '', 'WordWrap', 'on', 'Visible', 'off', ...
                'VerticalAlignment', 'top', 'FontColor', P.INK, 'BackgroundColor', [0.933 0.957 0.988]);

            % The parts of the design stand over the buttons, in the full width of the column:
            % between two buttons their names would be cut on a narrow screen.
            bottom = uigridlayout(left, [3 1], 'RowHeight', {0, 'fit', 'fit'}, 'Padding', [0 0 0 0], ...
                'RowSpacing', 6, 'BackgroundColor', P.WHITE);
            P.FromDesignList = uidropdown(bottom, 'Items', {}, 'Visible', 'off');
            bindText(P, P.FromDesignList, 'Tooltip', 'page_tip_from_design_list');
            row = uigridlayout(bottom, [1 4], 'ColumnWidth', {'fit', 'fit', '1x', 'fit'}, ...
                'Padding', [0 0 0 0], 'BackgroundColor', P.WHITE);
            P.Buttons.compute = button(P, row, 'page_compute', 'page_tip_compute', @() compute(P));
            set(P.Buttons.compute, 'BackgroundColor', P.BLUE, 'FontColor', P.WHITE, 'FontWeight', 'bold');
            P.Buttons.fromDesign = button(P, row, 'page_from_design', '', ...
                @() takeFromDesign(P, chosenSet(P)));
            P.Buttons.reset = button(P, row, 'page_reset', 'page_tip_reset', @() reset(P));
            P.Buttons.reset.Layout.Column = 4;
            P.Message = uilabel(bottom, 'Text', '', 'WordWrap', 'on', 'FontColor', P.RED);
        end

        function buildResult(P, main)
            % The right column: headline, summary, export buttons, warnings, drawings,
            % results, the panels, checks and coverage. The rows of the warnings and the
            % tables take the height of their texts (gbd.tools.HtmlPart).
            n = 6 + 2 * numel(P.PANELS) + 6;
            g = uigridlayout(main, [n + 1 1], 'RowHeight', [repmat({'fit'}, 1, n), {'1x'}], 'Scrollable', 'on', ...
                'Padding', [0 0 8 0], 'RowSpacing', 8, 'BackgroundColor', P.WHITE);
            P.ResultGrid = g;
            r = 1;
            P.Headline = uilabel(g, 'Text', '', 'FontSize', 20, 'FontWeight', 'bold', 'WordWrap', 'on');
            place(P.Headline, r, 1);
            r = r + 1;
            P.Summary = uilabel(g, 'Text', '', 'FontSize', 13, 'WordWrap', 'on', 'FontColor', P.INK);
            place(P.Summary, r, 1);
            r = r + 1;
            exports = uigridlayout(g, [1 4], 'ColumnWidth', {'fit', 'fit', 'fit', '1x'}, ...
                'Padding', [0 0 0 0], 'BackgroundColor', P.WHITE);
            place(exports, r, 1);                   % report, Excel and CSV: beside the title
            P.Buttons.copy = button(P, exports, 'page_copy', '', @() exportSafely(P, @() copyResult(P)));
            P.Buttons.copy.Enable = 'off';
            P.Buttons.cad = button(P, exports, 'page_cad', 'page_tip_cad', @() exportSafely(P, @() exportCad(P)));
            P.Buttons.cad.Visible = 'off';
            P.Buttons.next = uibutton(exports, 'Text', '', 'Visible', 'off', ...
                'ButtonPushedFcn', @(~, ~) safely(P, @() openTool(P.Ctx, P.Out.next.tool)));
            r = r + 1;
            h = heading(P, g, 'page_warnings');
            bindText(P, h, 'Tooltip', 'page_tip_warnings');
            place(h, r, 1);
            r = r + 1;
            P.Warnings = gbd.tools.WarningTable(g, @(field) safely(P, @() focusField(P, field)));
            place(P.Warnings.Table, r, 1);
            r = r + 1;
            P.FigureTabs = uitabgroup(g, 'Visible', 'off');
            place(P.FigureTabs, r, 1);
            P.Rows.figures = r;
            r = r + 1;
            place(heading(P, g, 'page_results'), r, 1);
            r = r + 1;
            P.ResultsTable = gbd.tools.TextTable(g, {'main', 'number', 'word', 'text', 'text'});
            place(P.ResultsTable.Component, r, 1);
            for name = P.PANELS
                buildPanel(P, g, name{1}, r + 1);       % its heading and its body
                r = r + 2;
            end
            r = r + 1;
            place(heading(P, g, 'page_checks'), r, 1);
            r = r + 1;
            P.Checks = gbd.tools.CheckTable(g);
            place(P.Checks.Table, r, 1);
            r = r + 1;
            place(heading(P, g, 'page_coverage'), r, 1);
            r = r + 1;
            P.Coverage = gbd.tools.CoverageTable(g);
            place(P.Coverage.Table, r, 1);
        end

        function buildPanel(P, g, name, r)
            % Panel name: its heading button in row r, its body in the next row.
            S = P.Spec;
            b = uibutton(g, 'HorizontalAlignment', 'left', 'FontWeight', 'bold', ...
                'BackgroundColor', [0.957 0.965 0.976], 'FontColor', P.INK, ...
                'ButtonPushedFcn', @(~, ~) safely(P, @() togglePanel(P, name)));
            place(b, r, 1);
            if strcmp(name, 'formulas')
                body = uihtml(g, 'HTMLSource', '');
            else
                body = uilabel(g, 'WordWrap', 'on', 'VerticalAlignment', 'top', 'FontColor', P.INK);
                bind(P, body, 'Text', @(lang) strcat({'• '}, S.panels.([name '_' lang])));
            end
            place(body, r + 1, 1);
            P.Panels.(name) = struct('Button', b, 'Body', body);
            P.Rows.(name) = r + 1;
            P.Open.(name) = strcmp(name, 'howto');
            showPanel(P, name, language(P.Ctx));
        end

        function h = heading(P, parent, key)
            % A heading of the page, the dictionary text key.
            h = uilabel(parent, 'FontWeight', 'bold', 'FontSize', 14, 'FontColor', P.INK);
            bindText(P, h, 'Text', key);
        end

        function b = button(P, parent, key, tip, action)
            % A button with the dictionary text key and tooltip tip ('' for none); a
            % press runs action, an error of it shown in red.
            b = uibutton(parent);
            bindText(P, b, 'Text', key);
            if ~isempty(tip)
                bindText(P, b, 'Tooltip', tip);
            end
            if ~isempty(action)
                b.ButtonPushedFcn = @(~, ~) safely(P, action);
            end
        end
    end

    % ================================================================ inputs
    methods (Access = private)
        function lost = takeInputs(P, S)
            % The inputs S holds (a struct, or [] for none), the defaults for the rest;
            % a value other than its default reads as the user's. A choice its list does not
            % offer (a project of another version) stays at its default: lost has a row
            % {id, value} for each.
            lost = cell(0, 2);
            P.In = gbd.calc.defaults(P.Spec);
            P.Design = {};
            for d = reshape(P.Spec.inputs, 1, [])
                kind = 'default';
                if isstruct(S) && isfield(S, d.id) && ~inList(d, S.(d.id))
                    lost(end + 1, :) = {d.id, S.(d.id)}; %#ok<AGROW>
                elseif isstruct(S) && isfield(S, d.id)
                    P.In.(d.id) = S.(d.id);
                    if ~isequal(S.(d.id), d.default)
                        kind = 'user';
                    end
                end
                P.Origins.(d.id) = origin(kind, {'', ''});
            end
        end

        function f = notListed(P, lost, key, names)
            % The message that names the fields whose value is not in their list (lost of
            % takeInputs), as a function of the language; [] for none. names is the text the
            % message starts with in both languages, {} for none.
            f = [];
            if isempty(lost)
                return
            end
            P.Message.FontColor = P.AMBER;
            f = @text;

            function t = text(lang)
                fields = cellfun(@(id, v) sprintf('%s (%s)', fieldLabel(P, id, lang), char(string(v))), ...
                    lost(:, 1), lost(:, 2), 'UniformOutput', false);
                args = {strjoin(fields, ', ')};
                if ~isempty(names)
                    args = [names(1 + strcmp(lang, 'en')), args];
                end
                t = sprintf(gbd.ui.str(key, lang), args{:});
            end
        end

        function d = inputOf(P, id)
            d = P.Spec.inputs(strcmp({P.Spec.inputs.id}, id));
            if isempty(d)
                error('gbd:tools:input', 'The page has no input ''%s''.', id);
            end
        end

        function showInputs(P, lang)
            for d = reshape(P.Spec.inputs, 1, [])
                showField(P, d, lang);
            end
            showUnfit(P, lang);
        end

        function s = labelText(P, d, lang)
            % The label of an input whose default is a sample (gbd.calc.isSample), as HTML:
            % while it holds the default, that the value is not of the design.
            s = gbd.ui.esc(d.(['label_' lang]));
            if ~isfield(P.Origins, d.id) || strcmp(P.Origins.(d.id).kind, 'default')
                s = [s '<br><span style="color:#9a6700;font-size:11.5px">' ...
                    gbd.ui.esc(gbd.ui.str('engdata_sample_note', lang)) '</span>'];
            end
        end

        function showUnfit(P, lang)
            % On the cards of a choice, the options the inputs rule out and why (unfit of the
            % definition); the option can still be chosen, its check then says so.
            if ~isfield(P.Spec, 'unfit')
                return
            end
            U = P.Spec.unfit(P.In);
            for id = reshape(fieldnames(P.Pictures), 1, [])
                mine = U(strcmp({U.choice}, id{1}));
                rule(P.Pictures.(id{1}), {mine.value}, {mine.(lang)});
            end
        end

        function showField(P, d, lang)
            % The field of input d with its value in lang, its source and tooltip.
            h = P.Fields.(d.id);
            v = P.In.(d.id);
            switch d.type
                case 'number'
                    h.Value = numberText(v, lang);
                case 'choice'
                    values = reshape(d.choices, 1, []);
                    labels = cellfun(@(c) gbd.ui.str(['choice_' d.id '_' c], lang), values, ...
                        'UniformOutput', false);
                    if isempty(v)
                        values = [{''}, values];
                        labels = [{'—'}, labels];
                        v = '';
                    end
                    set(h, 'Items', labels, 'ItemsData', values, 'Value', v);
                    if isfield(P.Pictures, d.id)
                        show(P.Pictures.(d.id), v, lang);
                    end
                otherwise
                    set(h, 'ColumnName', tableColumns(v, lang), 'ColumnFormat', tableFormats(v, lang), ...
                        'Data', tableData(v, lang));
                    if ~isempty(h.ColumnFormat)     % rows with a name are referred to by number
                        h.RowName = 'numbered';
                    end
            end
            P.Sources.(d.id) = sourceText(P.Origins.(d.id), lang);
            if isfield(P.SampleLabels, d.id)
                P.SampleLabels.(d.id).Text = labelText(P, d, lang);
            end
            h.Tooltip = fieldTip(P, d, lang);
            if strcmp(P.Helped, d.id)
                showHelp(P, d.id);
            end
        end

        function tip = fieldTip(P, d, lang)
            % The tooltip of input d: label and unit, what the input is, where the value
            % comes from, the allowed range, the source of the current value.
            head = d.(['label_' lang]);
            unit = d.unit;
            if strcmp(unit, '–')                    % a number without a unit
                unit = '';
            end
            if ~isempty(unit)
                head = [head ' (' unit ')'];
            end
            tip = {head};
            help = gbd.calc.helpText(P.Id, d, lang);
            if ~isempty(help)
                tip{end + 1} = help;
            end
            tip{end + 1} = sprintf(gbd.ui.str('page_tip_where', lang), d.(['source_' lang]));
            if strcmp(d.type, 'number') && ~isempty(d.lo) && ~isempty(d.hi)
                range = strtrim(sprintf('%s – %s %s', gbd.ui.fmt(d.lo, lang), gbd.ui.fmt(d.hi, lang), unit));
                tip{end + 1} = sprintf(gbd.ui.str('page_tip_range', lang), range);
            elseif strcmp(d.type, 'table')
                tip{end + 1} = gbd.ui.str('page_tip_table', lang);
            end
            tip{end + 1} = sprintf(gbd.ui.str('page_tip_now', lang), P.Sources.(d.id));
        end

        function toggleHelp(P, id)
            % The explanation of input id shown, or hidden when it is the one shown.
            if strcmp(P.Helped, id)
                id = '';
            end
            showHelp(P, id);
        end

        function showHelp(P, id)
            % The box under the inputs with the lines of the tooltip of input id; no box
            % for ''.
            P.Helped = id;
            open = ~isempty(id);
            P.Help.Text = '';
            height = 0;
            if open
                P.Help.Text = fieldTip(P, inputOf(P, id), language(P.Ctx));
                height = 'fit';
            end
            P.Help.Visible = matlab.lang.OnOffSwitchState(open);
            P.Help.Parent.RowHeight{P.Help.Layout.Row} = height;
        end

        function editCell(P, id, e)
            % A cell of table input id edited: a number in the page's language (a blank
            % cell is a missing value), refused at the cell otherwise; in a column of
            % words (gbd.ui.columnWords) the word chosen, any other choice a blank cell.
            d = inputOf(P, id);
            lang = language(P.Ctx);
            t = P.In.(id);
            r = e.Indices(1);
            name = t.Properties.VariableNames{e.Indices(2)};
            text = e.NewData;
            [labels, values] = gbd.ui.columnWords(t, e.Indices(2), lang);
            if ~isempty(labels)
                chosen = [values(strcmp(labels, char(string(text)))), {''}];
                t.(name){r} = chosen{1};
                setInput(P, id, t);
                return
            end
            if isnumeric(text)
                x = text;
            else
                x = gbd.ui.parseNum(char(text), lang);
            end
            if isempty(x)
                x = NaN;
            elseif ~isscalar(x) || isnan(x)
                refuse(P, d, char(string(text)), lang);
                return
            end
            t.(name)(r) = x;
            setInput(P, id, t);
        end

        function refuse(P, d, text, lang)
            % Text that is no number in lang: the field shows its value again, the
            % message says what it expects.
            P.MessageFcn = @(l) sprintf(gbd.ui.str('page_bad_number', l), text, gbd.ui.fmt(1234.5, l));
            P.Message.FontColor = P.RED;
            showMessage(P);
            showField(P, d, lang);
        end

        function changed(P)
            % An input changed: the result shown stale, the inputs kept in the context
            % and the context's result cleared, as it is no longer that of its inputs.
            P.Stale = ~isempty(P.Out);
            showHeadline(P, language(P.Ctx));
            showUnfit(P, language(P.Ctx));
            setToolInputs(P.Ctx, P.Id, P.In);
            if ~isempty(toolResult(P.Ctx, P.Id))
                setToolResult(P.Ctx, P.Id, []);
            end
        end

        function k = chosenSet(P)
            % The input set the list shows; the only one without a list.
            k = 1;
            if strcmp(char(P.FromDesignList.Visible), 'on') && isnumeric(P.FromDesignList.Value)
                k = P.FromDesignList.Value;
            end
        end

        function showFromDesign(P, lang)
            % Take from the design: hidden without fromDesign, off with the reason as
            % its tooltip when there is nothing to take, the list for several sets.
            b = P.Buttons.fromDesign;
            list = P.FromDesignList;
            if isempty(P.Spec.fromDesign)
                b.Visible = 'off';
                showList(P, false);
                return
            end
            b.Visible = 'on';
            n = numel(P.Sets);
            if n == 0
                b.Enable = 'off';
                b.Tooltip = gbd.ui.str(P.FromDesignWhy, lang);
                showList(P, false);
                set(list, 'Items', {}, 'ItemsData', {});
                return
            end
            b.Enable = 'on';
            b.Tooltip = gbd.ui.str('page_tip_from_design', lang);
            k = list.Value;
            if ~isnumeric(k) || isempty(k) || k > n
                k = 1;
            end
            set(list, 'Items', {P.Sets.(['label_' lang])}, 'ItemsData', 1:n, 'Value', k);
            showList(P, n > 1);
        end

        function showList(P, on)
            % The row of the list has a height only while the list is shown.
            P.FromDesignList.Visible = matlab.lang.OnOffSwitchState(on);
            heights = {0, 'fit'};
            P.FromDesignList.Parent.RowHeight{1} = heights{on + 1};
        end
    end

    % ================================================================ result
    methods (Access = private)
        function showResult(P, lang)
            % The headline, summary, tables and drawings of the result in lang.
            showHeadline(P, lang);
            out = P.Out;
            data = cell(0, 5);
            if isempty(out)
                P.Summary.Text = '';
                update(P.Warnings, gbd.calc.warn(), lang, @(f) fieldLabel(P, f, lang), false);
                update(P.Checks, gbd.calc.check(), lang);
                figures = {};
            else
                P.Summary.Text = out.(['summary_' lang]);
                data = resultRows(out.rows, lang, outputCause(out));
                update(P.Warnings, out.warnings, lang, @(f) fieldLabel(P, f, lang));
                update(P.Checks, out.checks, lang, outputCause(out));
                figures = out.figures;
            end
            show(P.ResultsTable, texts({'page_col_quantity', 'page_col_value', 'page_col_unit', ...
                'page_col_method', 'page_col_source'}, lang), data);
            drawFigures(P, figures, lang);
        end

        function showHeadline(P, lang)
            % The main result: its label and value (or state), colored by its state;
            % faint behind the stale mark once an input changed. The export buttons
            % follow it.
            showExports(P, lang);
            h = P.Headline;
            if isempty(P.Out)
                h.Text = gbd.ui.str('page_no_result', lang);
                h.FontColor = P.MUTED;
                return
            end
            line = P.Out.headline;
            [~, ~, text] = gbd.ui.resultCause(P.Out, lang); % ∞ with its cause, or its state
            colors = struct('pass', P.GREEN, 'finding', P.RED, 'not_evaluated', P.AMBER);
            color = colors.(line.state);
            if P.Stale
                text = [gbd.ui.str('ui_stale_mark', lang) ' ' text];
                color = P.FAINT;
            end
            h.Text = text;
            h.FontColor = color;
        end

        function showExports(P, lang)
            % The copy button on with a fresh result, its tooltip saying what it copies; off
            % without one, its tooltip saying why and to compute. The shell does the same with
            % its buttons for the report and the data.
            notify(P, 'ExportsChanged');
            key = exportWhy(P);
            if isempty(key)
                key = 'export_tip_copy';
            end
            P.Buttons.copy.Enable = matlab.lang.OnOffSwitchState(isempty(exportWhy(P)));
            P.Buttons.copy.Tooltip = gbd.ui.str(key, lang);
            P.Buttons.cad.Visible = matlab.lang.OnOffSwitchState(~isempty(P.Out) && isfield(P.Out, 'cad'));
            P.Buttons.cad.Enable = P.Buttons.copy.Enable;
            % the page that goes on with this result (out.next)
            goesOn = ~isempty(P.Out) && isfield(P.Out, 'next');
            P.Buttons.next.Visible = matlab.lang.OnOffSwitchState(goesOn);
            if goesOn
                P.Buttons.next.Text = gbd.ui.str(P.Out.next.text, lang);
                P.Buttons.next.Tooltip = gbd.ui.str(P.Out.next.tip, lang);
            end
        end

        function drawFigures(P, figures, lang)
            % One tab per drawing, its title the one the drawing gives; the tabs hidden
            % when there is none. A drawing that fails is a red message.
            delete(P.FigureTabs.Children);
            for k = 1:numel(figures)
                tab = uitab(P.FigureTabs, 'Title', '');
                g = uigridlayout(tab, [1 1], 'Padding', [4 4 4 4], 'BackgroundColor', P.WHITE);
                ax = uiaxes(g);
                try
                    tab.Title = figures{k}(ax, lang);
                catch err
                    delete(tab);
                    failed(P, 'page_draw_error', err);
                end
            end
            shown = ~isempty(P.FigureTabs.Children);
            P.FigureTabs.Visible = matlab.lang.OnOffSwitchState(shown);
            P.ResultGrid.RowHeight{P.Rows.figures} = shown * P.FIGURE_HEIGHT;
        end

        function s = fieldLabel(P, id, lang)
            % The label of input id with its symbol, as the warnings name their field.
            d = P.Spec.inputs(strcmp({P.Spec.inputs.id}, id));
            if isempty(d)
                s = '—';
                return
            end
            s = withSymbol(d.(['label_' lang]), d.symbol);
        end

        function failed(P, key, err)
            % An unexpected error: the red message key with its text, and reportError.
            P.MessageFcn = @(l) sprintf(gbd.ui.str(key, l), err.message);
            P.Message.FontColor = P.RED;
            showMessage(P);
            reportError(P.Ctx, err);
        end

        function safely(P, action)
            % A callback: an error of action is a red message, never thrown.
            try
                action();
            catch err
                failed(P, 'page_compute_error', err);
            end
        end

        function showMessage(P)
            if isempty(P.MessageFcn)
                P.Message.Text = '';
            else
                P.Message.Text = P.MessageFcn(language(P.Ctx));
            end
        end
    end

    % ================================================================ exports
    methods (Access = private)
        function tf = refused(P)
            % Whether an export is refused now; the message then says why.
            key = exportWhy(P);
            tf = ~isempty(key);
            if tf
                say(P, @(l) gbd.ui.str(key, l), P.RED);
            end
        end

        function exportSafely(P, action)
            % An export button: an unexpected error of action is said as an export
            % error (not as one of the calculation) and goes to reportError.
            try
                action();
            catch err
                say(P, @(l) sprintf(gbd.ui.str('export_error', l), err.message), P.RED);
                reportError(P.Ctx, err);
            end
        end

        function [file, ok] = export(P, kind, place)
            % What the page shows written by gbd.tools.writePage, its message on the page.
            r = gbd.tools.writePage(P, P.Ctx, kind, place);
            [file, ok] = deal(r.file, r.ok);
            if ~isempty(r.text)
                colors = struct('ok', P.GREEN, 'info', P.AMBER, 'error', P.RED);
                say(P, r.text, colors.(r.tone));
            end
        end

        function say(P, text, color)
            % The message line: text @(lang), in color.
            P.MessageFcn = text;
            P.Message.FontColor = color;
            showMessage(P);
        end
    end

    % ================================================================ panels and highlight
    methods (Access = private)
        function showPanel(P, name, lang)
            % Panel name open or closed: the arrow of its heading, its body and the
            % height of its row; the formulas drawn when they are first shown in lang.
            p = P.Panels.(name);
            open = P.Open.(name);
            arrow = '▸ ';
            if open
                arrow = '▾ ';
            end
            p.Button.Text = [arrow gbd.ui.str(['page_panel_' name], lang)];
            height = 0;
            if open
                height = 'fit';
                if strcmp(name, 'formulas')
                    height = showFormulas(P, lang);
                end
            end
            p.Body.Visible = matlab.lang.OnOffSwitchState(open);
            P.ResultGrid.RowHeight{P.Rows.(name)} = height;
        end

        function height = showFormulas(P, lang)
            % The formula lines of lang as images (gbd.report.texImage with the
            % decimals of lang), drawn once per language; the height of the page.
            if ~isfield(P.FormulaImages, lang)
                P.FormulaImages.(lang) = formulaPage(P, P.Spec.panels.(['formulas_' lang]), lang);
            end
            f = P.FormulaImages.(lang);
            if ~strcmp(P.FormulaLang, lang)
                P.Panels.formulas.Body.HTMLSource = f.html;
                P.FormulaLang = lang;
            end
            height = f.height;
        end

        function f = formulaPage(P, lines, lang)
            parts = cell(1, numel(lines));
            height = 8;
            for k = 1:numel(lines)
                file = [tempname '.png'];
                cleaner = onCleanup(@() deleteIfThere(file));
                try
                    gbd.report.texImage(gbd.ui.texLocal(lines{k}, lang), file, P.FORMULA_WIDTH);
                    fid = fopen(file, 'r');
                    bytes = fread(fid, Inf, '*uint8');
                    fclose(fid);
                    info = imfinfo(file);
                    w = round(info.Width / 2);
                    h = round(info.Height / 2);
                    parts{k} = sprintf('<div style="margin:6px 0"><img src="data:image/png;base64,%s" width="%d" height="%d" data-tex="%s"></div>', ...
                        matlab.net.base64encode(bytes), w, h, gbd.ui.esc(lines{k}));
                    height = height + h + 12;
                catch err
                    parts{k} = ['<div style="margin:6px 0;color:#b42318">' ...
                        gbd.ui.esc(sprintf(gbd.ui.str('page_formula_error', lang), err.message)) '</div>'];
                    height = height + 28;
                    reportError(P.Ctx, err);
                end
                clear cleaner
            end
            f = struct('html', ['<!DOCTYPE html><html><body style="margin:0;background:#ffffff;' ...
                'font-family:Segoe UI,Arial,sans-serif;font-size:13px">' [parts{:}] '</body></html>'], ...
                'height', height);
        end

        function endHighlight(P)
            % The highlight (if any) ended before its time.
            stopTimer(P.HighlightTimer);
            P.HighlightTimer = [];
            unhighlight(P);
        end

        function highlightEnded(P)
            % The timer of a highlight: the field back to its own color.
            if isvalid(P)
                P.HighlightTimer = [];
                unhighlight(P);
            end
        end

        function unhighlight(P)
            id = P.Highlighted;
            if isempty(id)
                return
            end
            P.Highlighted = '';
            h = P.Fields.(id);
            if isvalid(h)
                h.BackgroundColor = P.HighlightBack;
            end
        end
    end
end

function tf = inList(d, v)
% Whether the field of input d can show v: a choice only what its list offers, or nothing.
tf = ~strcmp(d.type, 'choice') || isempty(v) || any(strcmp(char(string(v)), d.choices));
end

function o = origin(kind, title)
% The source of an input's value: 'default', 'user' or 'design' with the title of its
% trace entry in both languages.
o = struct('kind', kind, 'title_tr', title{1}, 'title_en', title{2});
end

function s = sourceText(o, lang)
switch o.kind
    case 'default'
        s = gbd.ui.str('src_default', lang);
    case 'user'
        s = gbd.ui.str('src_user', lang);
    otherwise
        s = sprintf(gbd.ui.str('page_source_design', lang), o.(['title_' lang]));
end
end

function t = designName(res)
% The name of a design for a report, {tr, en}: its arrangement, power and propeller speed.
t = {res.arch, res.arch};
if isfield(res, 'params') && all(isfield(res.params, {'P_TO_kW', 'n_prop_rpm'}))
    t = gbd.calc.shared.say('page_design_name', res.arch, res.params.P_TO_kW, res.params.n_prop_rpm);
end
end

function title = traceTitle(s, id, res)
% The title of the trace entry input id of set s comes from; the set's label when the
% entry is not in the trace.
title = {s.label_tr, s.label_en};
if isfield(s, 'entry') && isfield(s.entry, id) && isstruct(res) && isfield(res, 'trace')
    all = reshape(res.trace, 1, []);
    if isfield(res, 'agb') && ~isempty(res.agb) && ~isempty(res.agb.trace)
        all = [all, reshape(res.agb.trace, 1, [])];     % the steps of the accessory gearbox
    end
    e = all(strcmp({all.id}, s.entry.(id)));
    if ~isempty(e)
        title = {e(1).title_tr, e(1).title_en};
    end
end
end

function c = texts(keys, lang)
c = cellfun(@(k) gbd.ui.str(k, lang), keys, 'UniformOutput', false);
end

function data = resultRows(R, lang, cause)
% The cells of the results table: quantity with its symbol, value, unit, method, source;
% an infinite value as ∞ with cause (gbd.ui.valueText).
data = cell(numel(R), 5);
for k = 1:numel(R)
    r = R(k);
    from = gbd.report.calcSource(r.source);
    data(k, :) = {withSymbol(r.(['label_' lang]), r.symbol), numberText(r.value, lang, cause), r.unit, ...
        r.(['method_' lang]), from{1 + strcmp(lang, 'en')}};
end
end

function s = withSymbol(label, symbol)
% A label followed by its symbol in parentheses, as plain text.
s = label;
sym = gbd.ui.symbolText(symbol);
if ~isempty(sym)
    s = [label ' (' sym ')'];
end
end

function s = numberText(x, lang, cause)
% A value in the format of lang, an infinite one as ∞ with its cause ('unbounded' when
% none is given; gbd.ui.valueText); '' for none.
if nargin < 3
    cause = 'unbounded';
end
if isempty(x) || all(isnan(x))
    s = '';
else
    s = gbd.ui.valueText(x, lang, 'Cause', cause);
end
end

function cause = outputCause(out)
% The cause an infinite value of the result out is read with (gbd.ui.resultCause).
cause = gbd.ui.resultCause(out);
end

function names = tableColumns(t, lang)
% The column headings of a table input: each label with its unit.
labels = t.Properties.CustomProperties.(['label_' lang]);
units = t.Properties.VariableUnits;
names = cell(1, width(t));
for j = 1:width(t)
    names{j} = labels{j};
    if numel(units) >= j && ~isempty(units{j})
        names{j} = [labels{j} ' (' units{j} ')'];
    end
end
end

function f = tableFormats(t, lang)
% The formats of the columns of a table input: a list of the words a column of words
% takes (a dash for a blank cell last); {} for a table of numbers.
f = repmat({'char'}, 1, width(t));
for j = 1:width(t)
    labels = gbd.ui.columnWords(t, j, lang);
    if ~isempty(labels)
        f{j} = [labels, {'—'}];
    end
end
if all(cellfun(@ischar, f))
    f = {};
end
end

function data = tableData(t, lang)
% The cells of a table input as text in the format of lang.
data = cell(height(t), width(t));
for j = 1:width(t)
    column = t.(j);
    for i = 1:height(t)
        if iscell(column)
            data{i, j} = gbd.ui.cellWord(t, i, j, lang);
        else
            data{i, j} = numberText(column(i), lang);
        end
    end
end
end

function h = tableHeight(n)
% The height of a table of n rows (one empty row when there is none), pixels.
h = 30 + 24 * max(n, 1);
end

function place(h, row, column)
h.Layout.Row = row;
h.Layout.Column = column;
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

function deleteIfThere(file)
if isfile(file)
    delete(file);
end
end
