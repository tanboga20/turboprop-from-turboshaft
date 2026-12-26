function t = chainTable(which, rows, n)
%CHAINTABLE A table of a drive train as the page takes it.
%   t = chainTable('rotors', rows) and t = chainTable('links', rows) make the table input
%   of that name from a cell with a row per rotor or link, with its units, its headings
%   (torsion_col_<column>) and the prefixes of its words (gbd.ui.columnWords).
%   t = chainTable(which, rows, n) adds blank rows up to n.

if strcmp(which, 'rotors')
    names = {'name', 'J_kgm2'};
    units = {'–', 'kg·m²'};
    words = {'torsion_part_', ''};
else
    names = {'name', 'kind', 'i', 'j', 'carrier', 'k', 'rb_i_mm', 'rb_j_mm', 'z_i', 'Ta_Nm'};
    units = {'–', '–', '#', '#', '#', 'N·m/rad | N/m', 'mm', 'mm', '–', 'N·m'};
    words = [{'torsion_link_', 'torsion_kind_'}, repmat({''}, 1, 8)];
    rows(:, size(rows, 2) + 1:numel(names)) = {NaN};    % what the links stand, when nobody says it
end
if nargin > 2
    text = ~cellfun(@isempty, words);
    blank = repmat({NaN}, 1, numel(names));
    blank(text) = {''};
    rows = [rows; repmat(blank, n - size(rows, 1), 1)];
end
t = cell2table(rows, 'VariableNames', names);
t.Properties.VariableUnits = units;
t = addprop(t, {'label_tr', 'label_en', 'words'}, {'variable', 'variable', 'variable'});
label = @(lang) cellfun(@(c) gbd.ui.str(['torsion_col_' c], lang), names, 'UniformOutput', false);
t.Properties.CustomProperties.label_tr = label('tr');
t.Properties.CustomProperties.label_en = label('en');
t.Properties.CustomProperties.words = words;
end
