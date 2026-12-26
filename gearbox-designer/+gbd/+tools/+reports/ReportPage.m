classdef ReportPage < gbd.tools.Page
%REPORTPAGE The page of the tool Report (Rapor), reports.report.
%   P = gbd.tools.reports.ReportPage(parent, ctx) is the page of reports.report in
%   parent, the panel the shell gives it, with ctx the shell (GearboxDesigner). The
%   shell builds it at its first use (its opening, or a hook of the window that reaches
%   it) and gives it the message of the outputs and which outputs can be written now.
%
%   A sentence on the outputs; the output folder the output pages share (the folder of
%   the context, outputFolder; "Seç…" asks for another, chooseOutputFolder); a row per
%   output, its button and what it writes: the HTML report (report/index.html) with its
%   PDF beside it (report/report.pdf, printed by Microsoft Edge), and the figures
%   (figures/*.png); under them the message of the outputs (Status). A button is off
%   while its output cannot be written; a press is the window's (outputAction).
%   P = gbd.tools.reports.ReportPage(parent, ctx, id, kinds) is the same page for the
%   tool id with the outputs kinds ('report', 'figures', 'script'), the PDF beside the
%   report; gbd.tools.reports.ScriptPage is the page of the script so.
%
%   Besides the methods of gbd.tools.Page:
%     showFolder(P, folder)       the output folder ('' for none)
%     showMessage(P, text, color) the message of the outputs in color (RGB)
%     enableOutputs(P, allowed)   each button on when allowed(kind) is true ('report',
%                                 'pdf', 'figures', 'script')

    properties (SetAccess = private)
        FolderField             % the output folder, not editable
        FolderButton            % "Seç…": another output folder
        Buttons = struct()      % kind -> the button of each output
        Status                  % the message of the outputs
    end

    methods
        function P = ReportPage(parent, ctx, id, kinds)
            if nargin < 3
                [id, kinds] = deal('reports.report', {'report', 'figures'});
            end
            P@gbd.tools.Page(parent, ctx, id);
            n = numel(kinds);
            g = uigridlayout(parent, [3 + n, 3], 'RowHeight', [{'fit', 30}, repmat({36}, 1, n), {'1x'}], ...
                'ColumnWidth', {200, '1x', 110}, 'Padding', [18 16 18 16], 'RowSpacing', 12, ...
                'ColumnSpacing', 12, 'BackgroundColor', P.WHITE);
            intro = place(uilabel(g, 'WordWrap', 'on', 'FontColor', P.MUTED), 1, [1 3]);
            bindText(P, intro, 'Text', 'ui_out_intro');
            label = place(uilabel(g, 'FontWeight', 'bold'), 2, 1);
            bindText(P, label, 'Text', 'ui_out_folder');
            P.FolderField = place(uieditfield(g, 'text', 'Editable', 'off'), 2, 2);
            bindText(P, P.FolderField, 'Placeholder', 'ui_out_folder_none');
            P.FolderButton = place(uibutton(g, 'ButtonPushedFcn', @(~, ~) chooseFolder(P)), 2, 3);
            bindText(P, P.FolderButton, 'Text', 'ui_out_choose');
            for j = 1:n
                outputRow(P, g, kinds{j}, 2 + j);
            end
            P.Status = place(uilabel(g, 'Text', '', 'WordWrap', 'on', 'VerticalAlignment', 'top'), ...
                3 + n, [1 3]);
            showFolder(P, outputFolder(ctx));
        end

        function showFolder(P, folder)
            P.FolderField.Value = char(folder);
        end

        function showMessage(P, text, color)
            setIf(P.Status, 'Text', text);
            setIf(P.Status, 'FontColor', color);
        end

        function enableOutputs(P, allowed)
            for kind = reshape(fieldnames(P.Buttons), 1, [])
                setIf(P.Buttons.(kind{1}), 'Enable', onOff(allowed(kind{1})));
            end
        end
    end

    methods (Access = private)
        function chooseFolder(P)
            % "Seç…": another output folder (chooseOutputFolder); an error is the red
            % status bar (reportError), never one of the callback.
            try
                chooseOutputFolder(P.Ctx);
            catch err
                reportError(P.Ctx, err);
            end
        end

        function outputRow(P, g, kind, r)
            % The button of output kind in row r of g, what it writes beside it; the PDF
            % in the last column of the report's row.
            columns = [2 3];
            if strcmp(kind, 'report')
                columns = 2;
                P.Buttons.pdf = place(uibutton(g, 'FontWeight', 'bold', 'Enable', 'off', ...
                    'ButtonPushedFcn', @(~, ~) outputAction(P.Ctx, 'pdf')), r, 3);
                bindText(P, P.Buttons.pdf, 'Text', 'page_pdf');
                bindText(P, P.Buttons.pdf, 'Tooltip', 'export_tip_pdf_report');
            end
            P.Buttons.(kind) = place(uibutton(g, 'FontWeight', 'bold', 'Enable', 'off', ...
                'ButtonPushedFcn', @(~, ~) outputAction(P.Ctx, kind)), r, 1);
            bindText(P, P.Buttons.(kind), 'Text', ['ui_out_' kind]);
            desc = place(uilabel(g, 'WordWrap', 'on', 'FontColor', P.MUTED), r, columns);
            bindText(P, desc, 'Text', ['ui_out_' kind '_desc']);
        end
    end
end

% ================================================================ local functions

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

function s = onOff(tf)
if tf
    s = 'on';
else
    s = 'off';
end
end
