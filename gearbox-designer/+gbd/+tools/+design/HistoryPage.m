classdef HistoryPage < gbd.tools.Page
%HISTORYPAGE The page of the tool History (Geçmiş), design.history.
%   P = gbd.tools.design.HistoryPage(parent, ctx) is the page of design.history in
%   parent, the panel the shell gives it, with ctx the shell (GearboxDesigner). The
%   shell builds it at its first use (its opening, or a hook of the window that reaches
%   it) and gives it the history it keeps with show.
%
%   A sentence on what the history keeps, the table of the runs (gbd.history.rows: one
%   row per run, newest first) and the actions on the selected row: load the inputs,
%   show the result, delete; compare two selected rows; and clear the history. The actions
%   on a row are on while one row is selected and no run is going on, Compare while two are,
%   Clear history while there is a run in the history; a press is the window's
%   (historyAction).
%
%   Besides the methods of gbd.tools.Page:
%     show(P, H, busy, keepSelection)   the history H (newest first), busy while a run
%                             is going on; the selected row kept when keepSelection,
%                             else none selected
%     setBusy(P, busy)        the actions while a run is going on (busy) or not
%     r = selectedRun(P)      the row selected (its run H(r)); [] for none or several
%     r = selectedRuns(P)     every row selected, in the order of the table
%     relabel(P)              the table in the language of the interface, the selected
%                             row kept

    properties (SetAccess = private)
        HistoryTable            % one row per run, newest first
        HistoryLoadButton       % load the inputs of the selected run
        HistoryShowButton       % show its result
        HistoryDeleteButton     % delete it
        HistoryCompareButton    % compare the two selected runs
        HistoryClearButton      % clear the history, after asking
    end

    properties (Access = private)
        H                       % the history shown
        Busy = false            % a run is going on
    end

    methods
        function P = HistoryPage(parent, ctx)
            P@gbd.tools.Page(parent, ctx, 'design.history');
            P.H = gbd.history.empty();
            g = uigridlayout(parent, [3 6], 'RowHeight', {'fit', '1x', 32}, ...
                'ColumnWidth', {'fit', 'fit', 'fit', 'fit', '1x', 'fit'}, 'Padding', [14 12 14 12], ...
                'RowSpacing', 10, 'ColumnSpacing', 10, 'BackgroundColor', P.WHITE);
            intro = place(uilabel(g, 'WordWrap', 'on', 'FontColor', P.MUTED), 1, [1 6]);
            bindText(P, intro, 'Text', 'ui_hist_intro');
            P.HistoryTable = place(uitable(g, 'RowName', {}, 'FontSize', 12, ...
                'Data', gbd.history.rows(P.H, language(ctx)), 'SelectionType', 'row', ...
                'Multiselect', 'on', 'ColumnWidth', {34, 118, 228, 92, 240, 26, 74, 'auto'}, ...
                'SelectionChangedFcn', @(~, ~) refreshButtons(P)), 2, [1 6]);
            bind(P, P.HistoryTable, 'ColumnName', @(lang) cellfun(@(id) gbd.ui.str(id, lang), ...
                {'ui_hist_col_no', 'ui_hist_col_time', 'ui_hist_col_inputs', 'ui_hist_col_arch', ...
                'ui_hist_col_teeth', 'ui_hist_col_n', 'ui_hist_col_mass', 'ui_hist_col_state'}, ...
                'UniformOutput', false));
            kinds = {'load', 'show', 'delete', 'compare', '', 'clear'};
            buttons = gobjects(1, 6);
            for j = [1 2 3 4 6]
                kind = kinds{j};
                buttons(j) = place(uibutton(g, 'Enable', 'off', ...
                    'ButtonPushedFcn', @(~, ~) historyAction(ctx, kind)), 3, j);
                key = ['ui_hist_' kind];
                if strcmp(kind, 'compare')
                    key = 'comparepage_hist_button';
                    bindText(P, buttons(j), 'Tooltip', 'comparepage_hist_tip');
                end
                bindText(P, buttons(j), 'Text', key);
            end
            [P.HistoryLoadButton, P.HistoryShowButton, P.HistoryDeleteButton, P.HistoryCompareButton, ...
                P.HistoryClearButton] = deal(buttons(1), buttons(2), buttons(3), buttons(4), buttons(6));
        end

        function show(P, H, busy, keepSelection)
            % The table of the history H in the language of the interface; the selected
            % row kept when keepSelection, else none selected; the actions as busy allows.
            P.H = H;
            notify(P, 'ExportsChanged');
            P.Busy = busy;
            selected = P.HistoryTable.Selection;
            P.HistoryTable.Data = gbd.history.rows(H, language(P.Ctx));
            if keepSelection && ~isempty(selected) && all(selected <= numel(H))
                P.HistoryTable.Selection = selected;
            else
                P.HistoryTable.Selection = [];
            end
            refreshButtons(P);
        end

        function setBusy(P, busy)
            P.Busy = busy;
            refreshButtons(P);
        end

        function r = selectedRun(P)
            % The row selected in the table (its run H(r)); [] for none or several.
            r = selectedRuns(P);
            if ~isscalar(r)
                r = [];
            end
        end

        function r = selectedRuns(P)
            % The rows selected in the table, in its order.
            r = sort(reshape(P.HistoryTable.Selection, 1, []));
            r = r(r <= numel(P.H));
        end

        function relabel(P)
            relabel@gbd.tools.Page(P);
            show(P, P.H, P.Busy, true);
        end
    end

    methods (Access = private)
        function refreshButtons(P)
            % The actions on a row while a row is selected and no run is going on; Clear
            % history while there is a run in it.
            r = selectedRun(P);
            for h = [P.HistoryLoadButton, P.HistoryShowButton, P.HistoryDeleteButton]
                setIf(h, 'Enable', onOff(~isempty(r) && ~P.Busy));
            end
            setIf(P.HistoryCompareButton, 'Enable', onOff(numel(selectedRuns(P)) == 2 && ~P.Busy));
            setIf(P.HistoryClearButton, 'Enable', onOff(~isempty(P.H) && ~P.Busy));
        end
    end

    methods
        function B = document(P)
            % The report of the history.
            B = [];
            if isempty(exportWhy(P))
                B = gbd.report.pages.history(P.H);
            end
        end

        function D = datasets(P)
            % Its numbers.
            D = [];
            if isempty(exportWhy(P))
                [~, D] = gbd.report.pages.history(P.H);
            end
        end

        function id = exportWhy(P)
            % Why there is nothing to write now; '' when there is.
            id = '';
            if isempty(P.H)
                id = 'page_export_none';
            end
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
