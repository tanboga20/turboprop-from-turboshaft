classdef ProjectPage < gbd.tools.Page
%PROJECTPAGE The page of the tool Project (Proje), reports.project.
%   P = gbd.tools.reports.ProjectPage(parent, ctx) is the page of reports.project in
%   parent, the panel the shell gives it, with ctx the shell (GearboxDesigner), whose
%   project methods it calls: projectFile, projectChanged, newProject, openProject,
%   saveProject and saveProjectAs.
%
%   At the top the project file (its path, or "Kaydedilmemiş proje" before it is saved
%   or opened) and its state: unsaved changes (amber), saved with no change since
%   (green), or nothing changed yet; under them the buttons New, Open…, Save and Save
%   as…, and a short guide to what the file keeps: the inputs of the design with their
%   sources, the inputs of the tools and the last tool; the results are computed again
%   when it is opened; the question on unsaved work and the recovery copy.
%
%   Besides the methods of gbd.tools.Page:
%     showState(P)    the file and its state as the shell has them now; the shell
%                     calls it when it saves, opens or starts a project, and the page
%                     when it is shown, relabelled or one of its buttons was pressed

    properties (SetAccess = private)
        FileText        % the path of the project file, or that it is not saved
        StateText       % unsaved changes, saved, or nothing changed yet
        Buttons = struct()  % new, open, save, saveAs
        Guide           % what the file keeps and how
    end

    methods
        function P = ProjectPage(parent, ctx)
            P@gbd.tools.Page(parent, ctx, 'reports.project');
            g = uigridlayout(parent, [5 2], 'RowHeight', {'fit', 'fit', 'fit', 36, '1x'}, ...
                'ColumnWidth', {150, '1x'}, 'Padding', [18 16 18 16], 'RowSpacing', 12, ...
                'ColumnSpacing', 12, 'BackgroundColor', P.WHITE);
            intro = place(uilabel(g, 'WordWrap', 'on', 'FontColor', P.MUTED), 1, [1 2]);
            bindText(P, intro, 'Text', 'project_intro');
            label = place(uilabel(g, 'FontWeight', 'bold', 'FontColor', P.INK), 2, 1);
            bindText(P, label, 'Text', 'project_file_label');
            P.FileText = place(uilabel(g, 'Text', '', 'WordWrap', 'on', 'FontColor', P.INK), 2, 2);
            label = place(uilabel(g, 'FontWeight', 'bold', 'FontColor', P.INK), 3, 1);
            bindText(P, label, 'Text', 'project_state_label');
            P.StateText = place(uilabel(g, 'Text', '', 'WordWrap', 'on'), 3, 2);
            row = place(uigridlayout(g, [1 5], 'ColumnWidth', {120, 120, 120, 140, '1x'}, ...
                'Padding', [0 0 0 0], 'ColumnSpacing', 10, 'BackgroundColor', P.WHITE), 4, [1 2]);
            P.Buttons.new = button(P, row, 'new', @() newProject(ctx));
            P.Buttons.open = button(P, row, 'open', @() openProject(ctx));
            P.Buttons.save = button(P, row, 'save', @() saveProject(ctx));
            P.Buttons.saveAs = button(P, row, 'save_as', @() saveProjectAs(ctx));
            text = place(uigridlayout(g, [1 1], 'RowHeight', {'fit'}, 'Scrollable', 'on', ...
                'Padding', [0 0 0 0], 'BackgroundColor', P.WHITE), 5, [1 2]);   % it scrolls in a small window
            P.Guide = uilabel(text, 'WordWrap', 'on', 'VerticalAlignment', 'top', 'FontColor', P.INK);
            bind(P, P.Guide, 'Text', @(lang) guide(lang));
            showState(P);
        end

        function relabel(P)
            relabel@gbd.tools.Page(P);
            showState(P);
        end

        function shown(P, isShown)
            if isShown
                showState(P);
            end
        end

        function showState(P)
            % The project file and whether the work changed since it was saved or opened.
            lang = language(P.Ctx);
            file = projectFile(P.Ctx);
            if isempty(file)
                P.FileText.Text = gbd.ui.str('project_unsaved', lang);
                P.FileText.FontColor = P.MUTED;
            else
                P.FileText.Text = file;
                P.FileText.FontColor = P.INK;
            end
            if projectChanged(P.Ctx)
                [key, color] = deal('project_state_changed', P.AMBER);
            elseif isempty(file)
                [key, color] = deal('project_state_new', P.MUTED);
            else
                [key, color] = deal('project_state_saved', P.GREEN);
            end
            P.StateText.Text = gbd.ui.str(key, lang);
            P.StateText.FontColor = color;
        end
    end

    methods (Access = private)
        function b = button(P, row, key, action)
            % A button of the page: its text and tooltip from the dictionary
            % (project_<key>, project_tip_<key>); a press runs action, then shows the
            % state; an unexpected error goes to the shell (reportError).
            b = uibutton(row, 'ButtonPushedFcn', @(~, ~) pressed(P, action));
            bindText(P, b, 'Text', ['project_' key]);
            bindText(P, b, 'Tooltip', ['project_tip_' key]);
        end

        function pressed(P, action)
            try
                action();
            catch err
                reportError(P.Ctx, err);
            end
            if isvalid(P) && isvalid(P.Root)
                showState(P);
            end
        end
    end
end

% ================================================================ local functions

function c = guide(lang)
% The guide of the page, a paragraph a line with a blank line between.
keys = {'project_guide_saved', 'project_guide_results', 'project_guide_question', ...
    'project_guide_recovery', 'project_guide_versions'};
c = {};
for k = 1:numel(keys)
    c = [c, {gbd.ui.str(keys{k}, lang), ''}]; %#ok<AGROW>
end
c = c(1:end - 1);
end

function h = place(h, row, column)
h.Layout.Row = row;
h.Layout.Column = column;
end
