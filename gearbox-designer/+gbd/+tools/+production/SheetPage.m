classdef SheetPage < gbd.tools.production.PartPage
%SHEETPAGE The page of the tool Production sheet (Üretim föyü), production.sheet.
%   P = gbd.tools.production.SheetPage(parent, ctx)
%
%   The document of a part for the workshop. Its tabs:
%     Preview     the sheet of the part chosen as it is printed (gbd.report.prodSheetHtml)
%     Write       a line per part to tick, the output folder, one PDF per part ticked and the
%                 workbook of all parts. Every file is read back after it is written
%                 (gbd.report.checkPdf, gbd.prod.readWorkbook with compareWorkbook); the line of
%                 the part says how many pages came out, or what is wrong. The work stops
%                 after the sheet being written when asked to; what is written stays
%   and the common ones. Nothing is written from a design whose inputs have changed.
%
%   Besides the methods of gbd.tools.production.PartPage:
%     tick(P, id, tf)          a part to write or not; id 'all' for every part
%     files = writeSheets(P)   the PDFs of the parts ticked, cellstr of what was written
%     file = writeBook(P)      the workbook
%     stopWriting(P)

    properties (SetAccess = private)
        Preview                 % uihtml
        FileTable               % uitable: tick, part, state
        Left = {}               % ids of the parts not ticked
        Results                 % struct array id, file, state, text_tr, text_en
        FolderField
        Busy = false
    end

    properties (Access = private)
        Cancelled = false
        PreviewOf = {}          % what the preview shows
        PreviewTab
    end

    methods
        function P = SheetPage(parent, ctx)
            P@gbd.tools.production.PartPage(parent, ctx, 'production.sheet');
            P.TableName = 'summary';
            P.Results = struct('id', {}, 'file', {}, 'state', {}, 'text_tr', {}, 'text_en', {});
            [g, P.PreviewTab] = tab(P, 'prodoutput_tab_preview', {'1x'});
            P.Preview = uihtml(g, 'HTMLSource', '');
            g = tab(P, 'prodoutput_tab_write', {'fit', 'fit', 'fit', 'fit', '1x'});
            label(P, g, 'prodoutput_sheet_note');
            r = row(P, g, {'fit', '1x', 'fit'});
            h = label(P, r, 'cadpages_folder');
            h.WordWrap = 'off';
            P.FolderField = uieditfield(r, 'text', 'Editable', 'off');
            bindText(P, P.FolderField, 'Placeholder', 'ui_out_folder_none');
            P.Buttons.folder = button(P, r, 'ui_out_choose', '', @() chooseFolder(P));
            r = row(P, g, {'fit', 'fit', 'fit', '1x'});
            P.Buttons.write = button(P, r, 'prodoutput_sheet_write', 'prodoutput_sheet_write_tip', @() writeSheets(P));
            set(P.Buttons.write, 'BackgroundColor', P.BLUE, 'FontColor', P.WHITE, 'FontWeight', 'bold');
            P.Buttons.book = button(P, r, 'prodoutput_sheet_book', 'prodpage_excel_tip', @() writeBook(P));
            P.Buttons.stop = button(P, r, 'cadpages_stop', 'prodoutput_sheet_stop_tip', @() stopWriting(P));
            P.Buttons.stop.Enable = 'off';
            r = row(P, g, {'fit', 'fit', '1x'});
            P.Buttons.all = button(P, r, 'prodoutput_sheet_all', '', @() tick(P, 'all', true));
            P.Buttons.none = button(P, r, 'prodoutput_sheet_none', '', @() tick(P, 'all', false));
            P.FileTable = uitable(g, 'RowName', {}, 'FontSize', 12, 'ColumnEditable', [true false false], ...
                'ColumnWidth', {50, '1x', '2x'}, 'CellEditCallback', @(~, e) safely(P, @() ticked(P, e)));
            roomFor(P, g, 5, 190, 155);
            bind(P, P.FileTable, 'ColumnName', @(lang) {gbd.ui.str('prodoutput_sheet_col_take', lang), ...
                gbd.ui.str('production_col_name', lang), gbd.ui.str('prodoutput_sheet_col_result', lang)});
            commonTabs(P, 'prodoutput_sheet', {'supported', 'supported', 'partial', 'unsupported'});
            P.Tabs.SelectionChangedFcn = @(~, ~) safely(P, @() showPlan(P));
            readPlan(P);
        end

        function tick(P, id, tf)
            S = state(P);
            ids = {id};
            if strcmp(id, 'all')
                ids = arrayfun(@(i) i.part.id, S.Q.items, 'UniformOutput', false);
            end
            P.Left = setdiff(P.Left, ids, 'stable');
            if ~tf
                P.Left = [P.Left, ids];
            end
            showFiles(P, S, language(P.Ctx));
        end

        function files = writeSheets(P)
            files = {};
            if refused(P)
                return
            end
            S = state(P);
            ids = arrayfun(@(i) i.part.id, S.Q.items, 'UniformOutput', false);
            take = find(~ismember(ids, P.Left));
            if isempty(take)
                say(P, 'error', 'prodoutput_sheet_nothing');
                return
            end
            folder = folderFor(P);
            if isempty(folder)
                return
            end
            [P.Busy, P.Cancelled] = deal(true, false);
            showButtons(P);
            done = onCleanup(@() ended(P));
            Q = S.Q;                            % the plan as it was when the button was pressed
            lang = language(P.Ctx);
            bad = 0;
            for n = 1:numel(take)
                k = take(n);
                part = Q.items(k).part;
                say(P, 'info', 'prodoutput_sheet_running', n, numel(take), {part.name_tr, part.name_en});
                drawnow
                if ~isvalid(P) || P.Cancelled
                    break
                end
                file = fullfile(folder, [gbd.tools.production.PartPage.sheetName(part, lang) '.pdf']);
                try
                    [file, ok] = gbd.tools.production.PartPage.printSheet(P.Ctx, Q, k, lang, file);
                catch err
                    if ~strcmp(err.identifier, 'gbd:io:write')
                        rethrow(err);
                    end
                    note(P, part.id, file, 'finding', gbd.calc.shared.say('prodoutput_sheet_failed'));
                    bad = bad + 1;
                    continue
                end
                if ~isvalid(P)
                    return
                end
                files{end + 1} = file; %#ok<AGROW>
                if ~ok
                    note(P, part.id, file, 'not_evaluated', gbd.calc.shared.say('prodoutput_sheet_html'));
                    bad = bad + 1;
                else
                    r = gbd.report.checkPdf(file);
                    if ~r.ok
                        note(P, part.id, file, 'finding', {r.why_tr, r.why_en});
                        bad = bad + 1;
                    elseif isnan(r.pages)
                        note(P, part.id, file, 'pass', gbd.calc.shared.say('prodoutput_sheet_read_whole'));
                    else
                        note(P, part.id, file, 'pass', gbd.calc.shared.say('prodoutput_sheet_read', r.pages));
                    end
                end
                showFiles(P, S, language(P.Ctx));
            end
            if P.Cancelled
                say(P, 'warning', 'prodoutput_sheet_stopped', numel(files), numel(take));
            elseif bad > 0
                say(P, 'warning', 'prodoutput_sheet_some', numel(take) - bad, bad);
            else
                say(P, 'ok', 'prodoutput_sheet_done', numel(files), folder);
            end
        end

        function file = writeBook(P)
            file = '';
            if refused(P)
                return
            end
            folder = folderFor(P);
            if isempty(folder)
                return
            end
            S = state(P);
            lang = language(P.Ctx);
            name = S.Q.project;
            if isempty(name)
                name = 'RGB';
            end
            name = gbd.cad.asciiName([name '-' gbd.ui.str('prodpage_file_workbook', lang) '.xlsx']);
            asked = fullfile(folder, name);
            try
                gbd.report.prodWorkbook(asked, S.Q, lang);
            catch err
                failedWrite(P, asked, err);
                return
            end
            file = asked;
            D = gbd.prod.compareWorkbook(S.Q, gbd.prod.readWorkbook(file));
            if isempty(D)
                say(P, 'ok', 'prodoutput_book_done', file);
            else
                say(P, 'error', 'prodoutput_book_differs', numel(D), {D(1).text_tr, D(1).text_en});
            end
        end

        function stopWriting(P)
            P.Cancelled = true;
            say(P, 'info', 'prodoutput_sheet_stopping');
        end
    end

    methods (Access = protected)
        function [state, head, text] = resultOf(P, it, lang)
            lists = [{it.route.checks.state}, {it.dfm.state}, {it.inspection.state}];
            if ~isempty(it.heat)
                lists = [lists, {it.heat.checks.state}];
            end
            bad = numel(warningsOf(gbd.tools.production.ProdState.of(P.Ctx), it.part.id));
            u = {gbd.tools.production.ProdState.of(P.Ctx).Q.uncovered.part};
            open = nnz(strcmp(lists, 'not_evaluated')) + nnz(strcmp(u, '') | strcmp(u, it.part.id));   % as the sheet counts
            state = 'pass';
            head = gbd.ui.str('prodoutput_sheet_good', lang);
            if bad > 0
                [state, head] = deal('finding', sprintf(gbd.ui.str('prodoutput_sheet_bad', lang), gbd.ui.fmt(bad, lang)));
            elseif open > 0
                [state, head] = deal('not_evaluated', sprintf(gbd.ui.str('prodoutput_sheet_open', lang), gbd.ui.fmt(open, lang)));
            end
            text = gbd.ui.str('production_disclaimer', lang);
        end

        function showPart(P, it, lang)
            S = state(P);
            if isequal(P.Tabs.SelectedTab, P.PreviewTab)
                now = {it, S.Q.uncovered, S.Settings.batch, lang};
                if ~isequaln(now, P.PreviewOf)
                    k = find(arrayfun(@(i) strcmp(i.part.id, it.part.id), S.Q.items), 1);
                    P.Preview.HTMLSource = strrep(gbd.report.prodSheetHtml(S.Q, k, lang), '</head>', ...
                        '<style>@media screen and (max-width:760px){main{zoom:.72}}</style></head>');  % a page of paper on a narrow tab
                    P.PreviewOf = now;
                end
            end
            P.FolderField.Value = char(outputFolder(P.Ctx));
            showFiles(P, S, lang);
            showButtons(P);
        end
    end

    methods (Access = private)
        function showFiles(P, S, lang)
            n = numel(S.Q.items);
            data = cell(n, 3);
            colors = struct('pass', P.GREEN, 'finding', P.RED, 'not_evaluated', P.AMBER);
            removeStyle(P.FileTable);
            for k = 1:n
                p = S.Q.items(k).part;
                r = P.Results(strcmp({P.Results.id}, p.id));
                text = '';
                if ~isempty(r)
                    [~, name, ext] = fileparts(r.file);
                    text = [name ext ': ' r.(['text_' lang])];
                    addStyle(P.FileTable, uistyle('FontColor', colors.(r.state)), 'cell', [k 3]);
                end
                data(k, :) = {~ismember(p.id, P.Left), p.(['name_' lang]), text};
            end
            P.FileTable.Data = data;
        end

        function showButtons(P)
            on = @(tf) matlab.lang.OnOffSwitchState(tf);
            for b = {'write', 'book', 'folder', 'all', 'none'}
                P.Buttons.(b{1}).Enable = on(~P.Busy);
            end
            P.Buttons.stop.Enable = on(P.Busy);
        end

        function ended(P)
            if isvalid(P)
                P.Busy = false;
                showButtons(P);
            end
        end

        function ticked(P, e)
            tick(P, state(P).Q.items(e.Indices(1)).part.id, e.NewData);
        end

        function note(P, id, file, state, text)
            r = struct('id', id, 'file', file, 'state', state, 'text_tr', text{1}, 'text_en', text{2});
            P.Results = [P.Results(~strcmp({P.Results.id}, id)), r];
        end

        function chooseFolder(P)
            chooseOutputFolder(P.Ctx);
            P.FolderField.Value = char(outputFolder(P.Ctx));
        end

        function folder = folderFor(P)
            % The output folder, asked for when there is none.
            folder = char(outputFolder(P.Ctx));
            if isempty(folder) || ~isfolder(folder)
                folder = char(chooseOutputFolder(P.Ctx));
            end
            P.FolderField.Value = folder;
        end
    end
end
