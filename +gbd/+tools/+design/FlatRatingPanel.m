classdef FlatRatingPanel < handle
%FLATRATINGPANEL The panel "Flat rating nedir?" of the engine's page.
%   FP = gbd.tools.design.FlatRatingPanel(parent, onClose) builds the panel in parent (a
%   cell of the engine's page), hidden; onClose() is called by its Kapat button. Four
%   parts, each on a tab of its own (Tabs, 1x4), so none needs a scroll bar:
%     1. what flat rating is, why it is done (hot day and airfield performance, the life
%        of the hot section, a lighter gearbox), how (the fuel control cuts the power
%        before the torque or turbine temperature limit) and which engine data change
%        and which do not (Intro), with the model the app uses and its sources
%        (ModelLabel);
%     2. the plot (Axes): the power the engine gives against the ambient temperature at
%        the airfield (gbd.phys.flatRatingCurve, ISA−10 to ISA+50 °C at h_TO_m), its
%        own rating, the flat-rated power (the chosen rating, else the recommended one)
%        with its corner point, and the power the aircraft needs on the hottest day;
%     3. the real engines of data/flat_rating_examples.csv (Table, one row per row of
%        the file, its source in the language; the full source of a selected row in
%        SourceLabel) and the typical range computed from it (Typical): the smallest
%        and the largest derating of the derated engines and the range of the corner
%        temperatures;
%     4. the calculation for this engine (Summary, gbd.ui.flatRatingRows) with the
%        notes that apply (Notes, amber).
%   refresh(FP, F, S, lang) shows the flat rating F of the values S
%   (gbd.phys.flatRatingOf) in lang; the texts are all written there, so a language
%   switch is a refresh. Every text comes from the dictionary (flat_*).

    properties (SetAccess = private)
        Root            % the panel, hidden until opened
        CloseButton     % "Kapat"
        Tabs            % 1x4 the tabs of the four parts
        Intro           % 1: what, why, how, which data
        Axes            % 2: the power against the ambient temperature
        ModelLabel      % the model of the plot and its sources
        ExamplesTitle
        Table           % 3: the real engines, one row per row of the file
        Typical         % the typical range computed from the table
        SourceLabel     % the full source of the selected row
        SummaryTitle
        Summary         % 4: the calculation for this engine, one line per row
        Notes           % the notes that apply (amber)
    end

    properties (Access = private)
        Lang = 'tr'
    end

    properties (Constant, Access = private)
        INK = [0.114 0.153 0.200]
        MUTED = [0.357 0.400 0.459]
        AMBER = [0.604 0.404 0]
        BLUE = [0.106 0.361 0.659]
        GREEN = [0.086 0.475 0.290]
        RED = [0.706 0.137 0.094]
        GREY = [0.478 0.525 0.588]
    end

    methods
        function FP = FlatRatingPanel(parent, onClose)
            FP.Root = uipanel(parent, 'Visible', 'off', 'BackgroundColor', [1 1 1], ...
                'FontWeight', 'bold', 'FontSize', 13.5, 'ForegroundColor', FP.INK, ...
                'AutoResizeChildren', 'off', 'SizeChangedFcn', @(~, ~) fitTexts(FP));
            % the rows of wrapped texts get their height from their text (setText): a
            % grid cannot fit a wrapped label to its width
            g = uigridlayout(FP.Root, [2 1], 'RowHeight', {'fit', '1x'}, 'Padding', [10 8 10 10], ...
                'RowSpacing', 6, 'BackgroundColor', [1 1 1]);
            top = uigridlayout(g, [1 2], 'ColumnWidth', {'1x', 'fit'}, 'Padding', [0 0 0 0], ...
                'BackgroundColor', [1 1 1]);
            uilabel(top, 'Text', '');
            FP.CloseButton = uibutton(top, 'ButtonPushedFcn', @(~, ~) onClose());
            group = uitabgroup(g);
            FP.Tabs = gobjects(1, 4);
            for k = 1:4
                FP.Tabs(k) = uitab(group, 'BackgroundColor', [1 1 1]);
            end
            pad = {'Padding', [12 10 12 10], 'RowSpacing', 8, 'BackgroundColor', [1 1 1]};
            % 1. what, why, how, which data; the model and its sources
            t = uigridlayout(FP.Tabs(1), [2 1], 'RowHeight', {100, '1x'}, pad{:});
            FP.Intro = uilabel(t, 'WordWrap', 'on', 'FontColor', FP.INK, 'VerticalAlignment', 'top');
            FP.ModelLabel = uilabel(t, 'WordWrap', 'on', 'FontSize', 11, 'FontColor', FP.MUTED, ...
                'VerticalAlignment', 'top');
            % 2. the plot
            t = uigridlayout(FP.Tabs(2), [1 1], pad{:});
            FP.Axes = uiaxes(t, 'Box', 'on', 'FontSize', 11);
            FP.Axes.Toolbar.Visible = 'off';
            disableDefaultInteractivity(FP.Axes);
            % 3. the real engines, the typical range, the source of the selected row
            t = uigridlayout(FP.Tabs(3), [4 1], 'RowHeight', {'fit', '1x', 40, 30}, pad{:});
            FP.ExamplesTitle = uilabel(t, 'FontWeight', 'bold', 'FontColor', FP.INK);
            FP.Table = uitable(t, 'RowName', {}, 'ColumnEditable', false, 'FontSize', 11.5, ...
                'ColumnWidth', {92, 92, 70, 72, 'auto'}, ...
                'CellSelectionCallback', @(~, e) showSource(FP, e.Indices));
            FP.Typical = uilabel(t, 'WordWrap', 'on', 'FontColor', FP.INK, 'VerticalAlignment', 'top');
            FP.SourceLabel = uilabel(t, 'WordWrap', 'on', 'FontSize', 11, 'FontColor', FP.MUTED, ...
                'VerticalAlignment', 'top');
            % 4. the calculation for this engine and its notes
            t = uigridlayout(FP.Tabs(4), [3 1], 'RowHeight', {'fit', 260, '1x'}, pad{:});
            FP.SummaryTitle = uilabel(t, 'FontWeight', 'bold', 'FontColor', FP.INK);
            FP.Summary = uilabel(t, 'WordWrap', 'on', 'FontColor', FP.INK, 'VerticalAlignment', 'top');
            FP.Notes = uilabel(t, 'WordWrap', 'on', 'FontColor', FP.AMBER, 'VerticalAlignment', 'top');
        end

        function refresh(FP, F, S, lang)
            % Every part in lang for the flat rating F of the values S.
            FP.Lang = lang;
            T = gbd.ui.str(lang);
            FP.Root.Title = T.flat_what;
            FP.CloseButton.Text = T.flat_close;
            tabs = {'flat_tab_what', 'flat_tab_plot', 'flat_tab_examples', 'flat_tab_summary'};
            for k = 1:4
                FP.Tabs(k).Title = T.(tabs{k});
            end
            setText(FP, FP.Intro, T.flat_panel_intro);
            FP.ModelLabel.Text = T.flat_panel_model;      % the rest of the tab
            FP.ExamplesTitle.Text = T.flat_examples_title;
            FP.SummaryTitle.Text = T.flat_summary_title;
            fillTable(FP, T);
            plotPower(FP, F, S, T);
            [rows, notes] = gbd.ui.flatRatingRows(F, S, lang);
            lines = arrayfun(@(r) sprintf('%s: %s', r.label, valueText(r, lang)), rows, ...
                'UniformOutput', false);
            if isempty(lines)
                lines = {T.flat_status_needs_request};
            end
            setText(FP, FP.Summary, lines);
            if isempty(notes)                       % the notes take the rest of the tab
                FP.Notes.Text = '';
            else
                FP.Notes.Text = notes;
            end
        end
    end

    methods (Access = private)
        function setText(FP, label, text)
            % The wrapped text of label (a text or a cell of lines, one each) and the
            % height of its row of its grid (fitRow); no height for no text.
            grid = label.Parent;
            row = label.Layout.Row;
            lines = cellstr(text);
            lines = lines(~cellfun(@isempty, lines));
            if isempty(lines)
                label.Text = '';
                grid.RowHeight{row} = 0;
                return
            end
            if isscalar(lines)
                lines = lines{1};                       % one text, not a list
            end
            label.Text = lines;
            fitRow(FP, label);
        end

        function fitTexts(FP)
            % The rows of the wrapped texts fitted again to the width of the panel.
            for label = [FP.Intro, FP.Typical, FP.SourceLabel, FP.Summary]
                if ~isempty(label.Text)
                    fitRow(FP, label);
                end
            end
        end

        function fitRow(FP, label)
            % The height of the row of label for its text over the width of the panel:
            % about 0.48 of the font size a character, lines of 1.4 times the font size.
            lines = cellstr(label.Text);
            width = FP.Root.InnerPosition(3) - 50;      % the paddings of the panel and tab
            if width < 300
                width = 560;                            % not laid out yet: the usual column
            end
            perLine = max(20, floor(width / (0.48 * label.FontSize)));
            rows = sum(cellfun(@(s) max(1, ceil(numel(s) / perLine)), lines));
            height = ceil(1.4 * label.FontSize * rows + 6);
            grid = label.Parent;
            if ~isequal(grid.RowHeight{label.Layout.Row}, height)
                grid.RowHeight{label.Layout.Row} = height;
            end
        end

        function fillTable(FP, T)
            % The real engines, their source in the language, and the typical range from them.
            E = gbd.phys.flatRatingData().examples;
            source = E.source;
            if strcmp(FP.Lang, 'en')
                source = E.source_en;
            end
            f = @(x) gbd.ui.fmt(x, FP.Lang);
            FP.Table.ColumnName = {T.flat_col_engine, T.flat_col_power, T.flat_col_corner, ...
                T.flat_col_derating, T.flat_col_source};
            FP.Table.Data = [cellstr(E.engine), arrayfun(f, E.P_TO_kW, 'UniformOutput', false), ...
                arrayfun(f, E.T_corner_C, 'UniformOutput', false), ...
                arrayfun(f, E.derating_pct, 'UniformOutput', false), cellstr(source)];
            derated = E.derating_pct(E.derating_pct > 0);
            setText(FP, FP.Typical, sprintf(T.flat_typical, f(min(derated)), f(max(derated)), ...
                f(min(E.T_corner_C)), f(max(E.T_corner_C))));
            setText(FP, FP.SourceLabel, T.flat_source_pick);
        end

        function showSource(FP, indices)
            % The full source of the selected row.
            if ~isempty(indices)
                setText(FP, FP.SourceLabel, sprintf('%s: %s', FP.Table.Data{indices(1, 1), 1}, ...
                    FP.Table.Data{indices(1, 1), 5}));
            end
        end

        function plotPower(FP, F, S, T)
            % The power the engine gives against the ambient temperature at the airfield,
            % its rating, the flat-rated power with its corner and the power needed.
            ax = FP.Axes;
            cla(ax);
            f = @(x) gbd.ui.fmt(x, FP.Lang);
            if ~F.engine || isnan(F.T_isa)
                title(ax, '');
                return
            end
            P_c = S.P_TO_kW;
            T_c = number(S, 'T_corner_C');
            h = number(S, 'h_TO_m');
            T_amb = F.T_isa + (-10:0.5:50);
            P_th = gbd.phys.flatRatingCurve(P_c, T_c, h, T_amb);
            hold(ax, 'on');
            h1 = plot(ax, T_amb, P_th, '--', 'Color', FP.BLUE, 'LineWidth', 1.2);
            h2 = plot(ax, T_amb([1 end]), [P_c P_c], ':', 'Color', FP.GREY, 'LineWidth', 1.2);
            handles = [h1 h2];
            names = {T.flat_legend_th, T.flat_legend_own};
            R = F.R;
            if isnan(R.T_corner_new_dT)             % no valid rating chosen: the recommended
                R = F.rec;
            end
            if ~isempty(R) && ~isnan(R.T_corner_new_dT)
                P_r = R.P_rated;
                h3 = plot(ax, T_amb, min(P_r, P_th), '-', 'Color', FP.GREEN, 'LineWidth', 2);
                h4 = plot(ax, F.T_isa + R.T_corner_new_dT, P_r, 'o', 'MarkerSize', 8, ...
                    'MarkerFaceColor', FP.GREEN, 'MarkerEdgeColor', FP.GREEN);
                handles = [handles h3 h4];
                names = [names, {T.flat_legend_rated, T.flat_legend_corner}];
            end
            P_req = number(S, 'P_req_kW');
            if ~isnan(P_req) && ~isnan(F.T_hot)
                h5 = plot(ax, F.T_hot, P_req, 's', 'MarkerSize', 8, 'MarkerFaceColor', FP.RED, ...
                    'MarkerEdgeColor', FP.RED);
                handles = [handles h5];
                names = [names, {T.flat_legend_req}];
            end
            hold(ax, 'off');
            xlim(ax, T_amb([1 end]));
            top = max([P_c, P_th(1)]);
            ylim(ax, [0, 1.1 * top]);
            xlabel(ax, T.flat_axis_T);
            ylabel(ax, T.flat_axis_P);
            title(ax, sprintf(T.flat_plot_title, f(h), f(F.T_isa)), 'FontWeight', 'normal', 'FontSize', 11);
            legend(ax, handles, names, 'Location', 'southoutside', 'NumColumns', 2, 'FontSize', 10);
            grid(ax, 'on');
        end
    end
end

function s = valueText(r, lang)
% A row of gbd.ui.flatRatingRows as its value reads: a text as it is, a number with its
% unit (a percent in the order of the language), the row's none text for NaN.
if ischar(r.value) || isstring(r.value)
    s = char(r.value);
elseif isnan(r.value)
    s = r.none;
elseif strcmp(r.unit, '°C')
    s = [gbd.ui.fmt(r.value, lang, 'Significant', 3) ' °C'];
elseif strcmp(r.unit, '%')
    if strcmp(lang, 'tr')
        s = ['%' gbd.ui.fmt(r.value, lang, 'Significant', 3)];
    else
        s = [gbd.ui.fmt(r.value, lang, 'Significant', 3) ' %'];
    end
else
    s = [gbd.ui.fmt(r.value, lang) ' ' r.unit];
end
end

function x = number(S, id)
% The value of id in S as a scalar, NaN when it is not given.
x = NaN;
if isfield(S, id) && isnumeric(S.(id)) && isscalar(S.(id))
    x = double(S.(id));
end
end
