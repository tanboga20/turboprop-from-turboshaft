classdef AboutDialog < handle
%ABOUTDIALOG The About window: the version, its release notes and the error report.
%   D = gbd.tools.AboutDialog(ctx, err, settingsFile) opens a modal window with the
%   version of the app (gbd.version), the release notes of every version in the
%   language of the context (gbd.about.changelog), the licence of the source code with
%   the copyright line of MATLAB, whose licence asks for it wherever that of an
%   application stands, the button "Hata raporu oluştur" and Close. The button asks
%   for a file (askSaveFile(ctx, '.zip', name)) and writes the error report there
%   (gbd.about.errorReport with err, the last unexpected error (an MException) or [],
%   and settingsFile, the path of the settings file or ''); the line under the buttons
%   says where it was written, or in red why it was not. ctx is the context of the
%   pages (the window, or a stand-in in the tests); its texts are in the language of
%   the context when it opens.
%   D = gbd.tools.AboutDialog(..., 'Visible', 'off') builds it hidden (tests, a hidden
%   window).
%
%   file = writeReport(D) is the button: the file written, '' when the user gave up or
%   it could not be written. close(D) closes the window, as Close and its title bar do;
%   deleting D closes it too.

    properties (SetAccess = private)
        Figure          % the modal uifigure
        VersionText     % the name of the app and its version
        Notes           % uihtml: the release notes
        Notice          % the licence of the source code and the copyright line of MATLAB
        ReportButton    % "Hata raporu oluştur"
        CloseButton
        Message         % where the report was written, or why not
    end

    properties (Access = private)
        Ctx
        Err
        SettingsFile
    end

    methods
        function D = AboutDialog(ctx, err, settingsFile, opts)
            arguments
                ctx
                err
                settingsFile
                opts.Visible = 'on'
            end
            D.Ctx = ctx;
            D.Err = err;
            D.SettingsFile = char(settingsFile);
            lang = language(ctx);
            fig = uifigure('Visible', 'off', 'WindowStyle', 'modal', 'Color', gbd.tools.Page.WHITE, ...
                'Name', gbd.ui.str('project_about_title', lang), 'Position', centered([560 520]), ...
                'Resize', 'off', 'CloseRequestFcn', @(~, ~) close(D));
            D.Figure = fig;
            g = uigridlayout(fig, [6 1], 'RowHeight', {'fit', 'fit', '1x', 'fit', 34, 'fit'}, ...
                'Padding', [18 16 18 14], 'RowSpacing', 10, 'BackgroundColor', gbd.tools.Page.WHITE);
            D.VersionText = uilabel(g, 'FontSize', 16, 'FontWeight', 'bold', 'FontColor', gbd.tools.Page.INK, ...
                'Text', sprintf('%s — %s', gbd.ui.str('ui_title', lang), ...
                sprintf(gbd.ui.str('project_about_version', lang), gbd.version())));
            uilabel(g, 'Text', gbd.ui.str('project_about_notes', lang), 'FontWeight', 'bold', ...
                'FontColor', gbd.tools.Page.MUTED);
            D.Notes = uihtml(g, 'HTMLSource', gbd.about.changelog(lang));
            D.Notice = uilabel(g, 'WordWrap', 'on', 'FontSize', 11, 'FontColor', gbd.tools.Page.MUTED, ...
                'Text', {gbd.ui.str('project_about_licence', lang), ...
                sprintf(gbd.ui.str('project_about_address', lang), gbd.homepage()), ...
                gbd.ui.str('project_about_matlab', lang)});
            row = uigridlayout(g, [1 3], 'ColumnWidth', {'fit', '1x', 100}, 'Padding', [0 0 0 0], ...
                'BackgroundColor', gbd.tools.Page.WHITE);
            D.ReportButton = uibutton(row, 'Text', gbd.ui.str('project_about_report', lang), ...
                'Tooltip', gbd.ui.str('project_about_report_tip', lang), ...
                'ButtonPushedFcn', @(~, ~) writeReport(D));
            D.CloseButton = uibutton(row, 'Text', gbd.ui.str('project_about_close', lang), ...
                'ButtonPushedFcn', @(~, ~) close(D));
            D.CloseButton.Layout.Column = 3;
            D.Message = uilabel(g, 'Text', '', 'WordWrap', 'on', 'FontColor', gbd.tools.Page.MUTED);
            fig.Visible = opts.Visible;
        end

        function file = writeReport(D)
            % The error report into the file the user chooses; '' when given up or not
            % written (the line under the buttons says why).
            lang = language(D.Ctx);
            file = '';
            target = gbd.ui.str('project_about_report_name', lang);
            try
                target = askSaveFile(D.Ctx, '.zip', target);
                if isempty(target)
                    return
                end
                file = gbd.about.errorReport(target, D.Err, D.SettingsFile);
                D.Message.Text = sprintf(gbd.ui.str('project_about_report_written', lang), file);
                D.Message.FontColor = gbd.tools.Page.GREEN;
            catch
                file = '';                  % why, in the words of the dictionary
                D.Message.Text = sprintf(gbd.ui.str('project_about_report_failed', lang), char(target));
                D.Message.FontColor = gbd.tools.Page.RED;
            end
        end

        function close(D)
            % The window closed.
            if ~isempty(D.Figure) && isvalid(D.Figure)
                delete(D.Figure);
            end
        end

        function delete(D)
            close(D);
        end
    end
end

function pos = centered(size)
% A window of size [width height] in the middle of the screen.
screen = get(groot, 'ScreenSize');
pos = [max(1, round((screen(3:4) - size) / 2)), size];
end
