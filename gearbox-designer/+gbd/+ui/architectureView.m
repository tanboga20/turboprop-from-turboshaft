function v = architectureView(parent)
%ARCHITECTUREVIEW The comparison of the architectures of a run, as a component.
%   v = gbd.ui.architectureView(parent)
%
%   Builds in the container parent (a panel or a grid layout) a few sentences on what the
%   comparison is and how to read it, the table of
%   gbd.ui.architectureRows, under it the full state of the selected row and, last, notes on
%   the columns: that the lightest design comes first, what the efficiency stands
%   for and what the two words of the validation mean. The last row of the grid is free for what the
%   page puts under it. v is a
%   struct with its components, grid, intro, table, detail and notes, and the function
%   update(res, lang), which shows the result res of gbd.run ([] for none) in lang 'tr'
%   or 'en': the texts, the column names and the rows in that language, the row of
%   the selected design highlighted (bold green on light green), no row selected and,
%   under the table, a prompt to select a row; without a row, that there is no run yet
%   (res []) or that the run stopped before it screened the architectures. A row the
%   user selects shows its code and the state of its candidate under the table, as the
%   summary writes it (gbd.report.candidateText), the reason whole. The page of the
%   Architecture comparison tool (gbd.tools.design.ArchPage) hosts it and calls update for
%   every result the window shows and on a language switch. The component starts with update([], 'tr').
%   Error gbd:ui:lang from update for a language other than 'tr' and 'en'.

g = uigridlayout(parent, [5 1], 'RowHeight', {'fit', 176, 'fit', 'fit', 24}, 'Padding', [14 12 14 12], ...
    'RowSpacing', 10, 'BackgroundColor', [1 1 1], 'Scrollable', 'on');     % five rows, whole in every window
intro = uilabel(g, 'Text', '', 'WordWrap', 'on', 'FontSize', 13, 'FontColor', [0.114 0.153 0.200]);
tbl = uitable(g, 'RowName', {}, 'FontSize', 12, 'SelectionType', 'row', 'Multiselect', 'off');
detail = uilabel(g, 'Text', '', 'WordWrap', 'on', 'VerticalAlignment', 'top', 'FontSize', 12.5, ...
    'FontColor', [0.114 0.153 0.200]);
notes = uilabel(g, 'Text', '', 'WordWrap', 'on', 'VerticalAlignment', 'top', 'FontSize', 12, ...
    'FontColor', [0.357 0.400 0.459]);
tbl.SelectionChangedFcn = @(src, ~) showDetail(src, detail);
v = struct('grid', g, 'intro', intro, 'table', tbl, 'detail', detail, 'notes', notes, ...
    'update', @(res, lang) update(tbl, intro, detail, notes, res, lang));
v.update([], 'tr');
end

function update(tbl, intro, detail, notes, res, lang)
% Shows the result res in lang: the texts, the rows and the highlight of the selected
% design; no row selected and the prompt (or why there is no row) under the table.
T = gbd.ui.str(lang);
[t, selected, lines] = gbd.ui.architectureRows(res, lang);
columns = {'ui_arch_col_code', 'ui_arch_col_name', 'ui_arch_col_axis', 'ui_arch_col_rotation', ...
    'ui_arch_col_status', 'ui_arch_col_rank', 'ui_arch_col_mass', 'ui_arch_col_dm', ...
    'ui_arch_col_eta', 'ui_arch_col_label', 'ui_arch_col_reason'};
intro.Text = T.ui_arch_intro;
notes.Text = strjoin({T.ui_arch_order_note, T.ui_arch_label_note, T.ui_arch_eta_note}, newline);
tbl.Data = t;
tbl.ColumnName = cellfun(@(id) T.(id), columns, 'UniformOutput', false);
widths = struct('tr', {{40, 176, 100, 96, 112, 40, 74, 100, 70, 84, 'auto'}}, ...   % each heading whole
    'en', {{44, 168, 96, 102, 98, 44, 70, 106, 92, 78, 'auto'}});
tbl.ColumnWidth = widths.(lang);
tbl.Selection = [];
removeStyle(tbl);
if ~isempty(selected)
    addStyle(tbl, uistyle('BackgroundColor', [0.890 0.965 0.918], 'FontColor', [0.086 0.475 0.290], ...
        'FontWeight', 'bold'), 'row', selected);
end
if height(t) > 0
    note = T.ui_arch_pick;
elseif isempty(res)
    note = T.ui_arch_none;
else
    note = T.ui_arch_unscreened;
end
tbl.UserData = struct('lines', lines, 'note', note);
detail.Text = note;
end

function showDetail(tbl, detail)
% The code and state of the selected row under the table; the prompt when none is.
r = tbl.Selection;
if isempty(r) || r(1) > numel(tbl.UserData.lines)
    detail.Text = tbl.UserData.note;
else
    detail.Text = char(tbl.UserData.lines(r(1)));
end
end
