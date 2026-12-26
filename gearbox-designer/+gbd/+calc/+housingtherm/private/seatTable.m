function t = seatTable(rows, n)
%SEATTABLE The seats of the housing with the heat that enters them, as the page takes them.
%   t = seatTable(rows) makes the table input seats from a cell with a row per seat: part, role
%   (the words of gbd.calc.housingfea), x_mm, y_mm, D_mm, B_mm, z0_mm and Q_W.
%   t = seatTable(rows, n) adds blank rows up to n.

names = {'part', 'role', 'x_mm', 'y_mm', 'D_mm', 'B_mm', 'z0_mm', 'Q_W'};
if nargin > 1
    rows = [rows; repmat([{'', ''}, repmat({NaN}, 1, 6)], n - size(rows, 1), 1)];
end
t = cell2table(rows, 'VariableNames', names);
t.Properties.VariableUnits = {'–', '–', 'mm', 'mm', 'mm', 'mm', 'mm', 'W'};
t = addprop(t, {'label_tr', 'label_en', 'words'}, {'variable', 'variable', 'variable'});
label = @(lang) cellfun(@(c) gbd.ui.str(['housingfea_col_' c], lang), names(1:7), 'UniformOutput', false);
t.Properties.CustomProperties.label_tr = [label('tr'), {gbd.ui.str('housingtherm_col_Q_W', 'tr')}];
t.Properties.CustomProperties.label_en = [label('en'), {gbd.ui.str('housingtherm_col_Q_W', 'en')}];
t.Properties.CustomProperties.words = [{'housingfea_part_', 'housingfea_role_'}, repmat({''}, 1, 6)];
end
