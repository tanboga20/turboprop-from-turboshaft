classdef ExcelPage < gbd.tools.Page
%EXCELPAGE The Excel workbook tool: the design and the calculators with a result in one file.
%   P = gbd.tools.reports.ExcelPage(parent, ctx) draws the page of the tool
%   reports.excel in parent with ctx its context (gbd.tools.Page):
%     - a sentence on what the workbook holds and how it is written;
%     - the output folder the Report, MATLAB script and Excel pages share (the folder of
%       the context, outputFolder; Choose asks for another, chooseOutputFolder);
%     - Write the workbook, and under it the list of what the workbook will hold: the
%       sheets of the design (or that there is none, or that it is stale), the sheets of
%       its production plan and the calculators with a result in the context;
%     - the message line of the page; every message also goes to the shared output
%       line of the shell (showOutputMessage), and the shell's line comes back to it
%       (showSharedMessage), so a message of another output page or the empty line of
%       a new run replaces a stale one.
%   P = gbd.tools.reports.ExcelPage(parent, ctx, 'Tools', T) takes the calculators from
%   the tools T (gbd.tools.catalog) instead of the catalog; the tests give a stand-in.
%
%   file = exportWorkbook(P, folder) writes folder/gearbox_workbook.xlsx
%   (gbd.report.writeWorkbook in the language of the interface): the design result of
%   the context (designResult), the routes, inspections and cost of its production plan
%   (gbd.tools.production.ProdState) and one sheet per calculator whose result the context
%   holds (toolResult; its inputs those of the context, toolInputs, the defaults of
%   its definition for an input the context does not hold). With folder '' the folder
%   of the context, asked for when there is none. It is refused, with the message
%   saying why and nothing written, while the design result is stale and when there is
%   no result at all; file is then '', as when the folder is not given. A file that
%   cannot be written is a red message, never an error.

    properties (SetAccess = private)
        FolderField     % the output folder, not editable
        FolderButton    % Choose…
        WriteButton     % Write the workbook
        Contents        % the list of what the workbook will hold
        Message         % the message line of the page
    end

    properties (Constant)
        FILE = 'gearbox_workbook.xlsx'      % the name of the workbook in the folder
    end

    properties (Access = private)
        Tools               % the tools whose calculators may have a sheet
        MessageFcn = []     % the message as a function of the language
    end

    methods
        function P = ExcelPage(parent, ctx, opts)
            arguments
                parent
                ctx
                opts.Tools = []
            end
            P@gbd.tools.Page(parent, ctx, 'reports.excel');
            P.Tools = opts.Tools;
            if isempty(P.Tools)
                P.Tools = gbd.tools.catalog();
            end
            build(P);
            showFolder(P);
            showContents(P);
        end

        function relabel(P)
            relabel@gbd.tools.Page(P);
            showContents(P);
            if ~isempty(P.MessageFcn)           % the shell's line it refreshes itself
                showMessage(P);
            end
        end

        function showSharedMessage(P, text, color)
            % The shared output line of the shell, text in color, as the message line.
            P.MessageFcn = [];
            P.Message.Text = text;
            P.Message.FontColor = color;
        end

        function designChanged(P)
            showContents(P);
        end

        function shown(P, isShown)
            % The folder and the list as they are now: another page may have changed them.
            if isShown
                showFolder(P);
                showContents(P);
            end
        end

        function file = exportWorkbook(P, folder)
            % The workbook into folder ('' for the folder of the context, asked for when
            % there is none); '' when refused or no folder is given.
            file = '';
            if nargin < 2
                folder = '';
            end
            res = designResult(P.Ctx);
            calcs = calculators(P);
            if designStale(P.Ctx)
                say(P, @(l) gbd.ui.str('ui_out_need_fresh', l), 'error');
                return
            elseif isempty(res) && isempty(calcs)
                say(P, @(l) gbd.ui.str('export_wb_nothing', l), 'error');
                return
            end
            if isempty(folder)
                folder = outputFolder(P.Ctx);
            end
            if isempty(folder)
                folder = chooseOutputFolder(P.Ctx);
            end
            showFolder(P);
            if isempty(folder)
                return
            end
            target = fullfile(char(folder), P.FILE);
            try
                if ~isfolder(folder)
                    mkdir(folder);
                end
                gbd.report.writeWorkbook(target, res, calcs, language(P.Ctx), ...
                    toolResult(P.Ctx, 'design.sensitivity'), productionPlan(P), gbd.status.now(P.Ctx), gbd.failure.now(P.Ctx));
            catch err
                if strcmp(err.identifier, 'gbd:io:write') || startsWith(err.identifier, 'MATLAB:MKDIR')
                    say(P, @(l) sprintf(gbd.ui.str('export_write_failed', l), target), 'error');
                else
                    say(P, @(l) sprintf(gbd.ui.str('export_error', l), err.message), 'error');
                    reportError(P.Ctx, err);
                end
                return
            end
            file = target;
            say(P, @(l) sprintf(gbd.ui.str('export_written', l), target), 'ok');
        end
    end

    methods (Access = private)
        function build(P)
            g = uigridlayout(P.Root, [5 3], 'RowHeight', {'fit', 30, 36, 'fit', '1x'}, ...
                'ColumnWidth', {200, '1x', 110}, 'Padding', [18 16 18 16], 'RowSpacing', 12, ...
                'ColumnSpacing', 12, 'BackgroundColor', P.WHITE);
            intro = place(uilabel(g, 'WordWrap', 'on', 'FontColor', P.MUTED), 1, [1 3]);
            bindText(P, intro, 'Text', 'export_wb_intro');
            folder = place(uilabel(g, 'FontWeight', 'bold', 'FontColor', P.INK), 2, 1);
            bindText(P, folder, 'Text', 'ui_out_folder');
            P.FolderField = place(uieditfield(g, 'text', 'Editable', 'off'), 2, 2);
            bindText(P, P.FolderField, 'Placeholder', 'ui_out_folder_none');
            P.FolderButton = place(uibutton(g, 'ButtonPushedFcn', @(~, ~) safely(P, @() chooseFolder(P))), 2, 3);
            bindText(P, P.FolderButton, 'Text', 'ui_out_choose');
            P.WriteButton = place(uibutton(g, 'FontWeight', 'bold', 'BackgroundColor', P.BLUE, ...
                'FontColor', P.WHITE, 'ButtonPushedFcn', @(~, ~) safely(P, @() exportWorkbook(P, ''))), 3, 1);
            bindText(P, P.WriteButton, 'Text', 'export_wb_write');
            bindText(P, P.WriteButton, 'Tooltip', 'export_wb_tip_write');
            P.Contents = place(uilabel(g, 'WordWrap', 'on', 'VerticalAlignment', 'top', 'FontColor', P.INK), ...
                4, [1 3]);
            P.Message = place(uilabel(g, 'Text', '', 'WordWrap', 'on', 'VerticalAlignment', 'top'), 5, [1 3]);
        end

        function chooseFolder(P)
            chooseOutputFolder(P.Ctx);
            showFolder(P);
        end

        function showFolder(P)
            P.FolderField.Value = char(outputFolder(P.Ctx));
        end

        function showContents(P)
            % What the workbook will hold, in the language of the interface.
            lang = language(P.Ctx);
            if isempty(designResult(P.Ctx))
                design = gbd.ui.str('export_wb_design_none', lang);
            elseif designStale(P.Ctx)
                design = gbd.ui.str('export_wb_design_stale', lang);
            else
                keys = {'export_sheet_summary', 'export_sheet_inputs', 'export_sheet_arch', ...
                    'export_sheet_stages', 'export_sheet_shafts', 'export_sheet_bearings', ...
                    'export_sheet_mass', 'export_sheet_trace'};
                if gbd.sens.isCurrent(toolResult(P.Ctx, 'design.sensitivity'), designResult(P.Ctx))
                    keys{end + 1} = 'sensitivity_sheet';
                end
                design = sprintf(gbd.ui.str('export_wb_design', lang), strjoin(cellfun(@(k) ...
                    gbd.ui.str(k, lang), keys, 'UniformOutput', false), ', '));
            end
            calcs = calculators(P);
            if isempty(calcs)
                tools = gbd.ui.str('export_wb_calcs_none', lang);
            else
                titles = arrayfun(@(c) c.entry.(['title_' lang]), calcs, 'UniformOutput', false);
                tools = sprintf(gbd.ui.str('export_wb_calcs', lang), strjoin(titles, ', '));
            end
            production = {};
            if hasDesign(P)
                names = cellfun(@(k) gbd.ui.str(['production_sheet_' k], lang), {'route', 'inspection', 'cost'}, ...
                    'UniformOutput', false);
                production = {['• ' sprintf(gbd.ui.str('export_wb_production', lang), strjoin(names, ', '))], ...
                    ['• ' gbd.ui.str('export_wb_status', lang)]};
            end
            P.Contents.Text = [{gbd.ui.str('export_wb_contents', lang), ['• ' design]}, production, {['• ' tools]}];
        end

        function tf = hasDesign(P)
            % Whether the context holds a design of now, whose parts can be planned.
            res = designResult(P.Ctx);
            tf = isstruct(res) && isfield(res, 'ok') && isequal(res.ok, true) && ~designStale(P.Ctx);
        end

        function Q = productionPlan(P)
            % The production plan of the design with what the user set on the production
            % pages; [] without one. A plan that cannot be made is reported and left out.
            Q = [];
            if ~hasDesign(P)
                return
            end
            S = gbd.tools.production.ProdState.of(P.Ctx);
            designChanged(S, P.Ctx);
            if ~isempty(S.Failure)
                reportError(P.Ctx, S.Failure);
            end
            Q = S.Q;
        end

        function calcs = calculators(P)
            % The calculators whose result the context holds, in menu order, with their
            % definition and inputs (the context's, the defaults for the rest).
            calcs = struct('entry', {}, 'spec', {}, 'in', {}, 'out', {});
            for e = reshape(P.Tools, 1, [])
                if isempty(e.calc)
                    continue
                end
                out = toolResult(P.Ctx, e.id);
                if isempty(out)
                    continue
                end
                spec = e.calc();
                in = gbd.calc.defaults(spec);
                held = toolInputs(P.Ctx, e.id);
                if isstruct(held)
                    for id = reshape(intersect(fieldnames(held), fieldnames(in)), 1, [])
                        in.(id{1}) = held.(id{1});
                    end
                end
                calcs(end + 1) = struct('entry', e, 'spec', spec, 'in', in, 'out', out); %#ok<AGROW>
            end
        end

        function say(P, text, tone)
            % The message text @(lang) in the tone of the shell ('ok' or 'error'): on
            % this page, and on the shared output line of the shell.
            P.MessageFcn = text;
            colors = struct('ok', P.GREEN, 'error', P.RED);
            P.Message.FontColor = colors.(tone);
            showMessage(P);
            showOutputMessage(P.Ctx, text, tone);
        end

        function showMessage(P)
            if isempty(P.MessageFcn)
                P.Message.Text = '';
            else
                P.Message.Text = P.MessageFcn(language(P.Ctx));
            end
        end

        function safely(P, action)
            % A callback: an unexpected error is a red message and goes to reportError.
            try
                action();
            catch err
                say(P, @(l) sprintf(gbd.ui.str('export_error', l), err.message), 'error');
                reportError(P.Ctx, err);
            end
        end
    end
end

function h = place(h, row, column)
h.Layout.Row = row;
h.Layout.Column = column;
end
