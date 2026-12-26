function t = pageTable(which, rows, n)
%PAGETABLE A table input of the housing tool as the page takes it.
%   t = pageTable(which, rows) makes the table which, 'outline', 'walls', 'seats', 'masses'
%   or 'meshes', from a cell with a row per entry, with its units, its headings
%   (housingfea_col_<column>) and the prefixes of its words (gbd.ui.columnWords).
%   t = pageTable(which, rows, n) adds blank rows up to n.

switch which
    case 'outline'
        names = {'x_mm', 'y_mm', 'D_mm'};
        units = {'mm', 'mm', 'mm'};
    case 'walls'
        names = {'z_mm'};
        units = {'mm'};
    case 'seats'
        names = {'part', 'role', 'x_mm', 'y_mm', 'D_mm', 'B_mm', 'z0_mm', 'Fx_N', 'Fy_N', 'Fz_N', 'Mz_Nm', ...
            'ring_mm', 'liner_mm', 'play_um', 'spread_um'};
        units = {'–', '–', 'mm', 'mm', 'mm', 'mm', 'mm', 'N', 'N', 'N', 'N·m', 'mm', 'mm', 'µm', 'µm'};
    case 'masses'
        names = {'part', 'm_kg', 'z_mm', 'Id_kgm2'};
        units = {'–', 'kg', 'mm', 'kg·m²'};
    case 'meshes'
        names = {'a', 'b', 'b_mm', 'dir_deg', 'w_Nmm', 'c_gb', 'KHb', 'SH', 'SF', 'fm_Hz', 'helix_um', 'crown_um', 'KHb_made'};
        units = {'–', '–', 'mm', '°', 'N/mm', 'N/(mm·µm)', '–', '–', '–', 'Hz', 'µm', 'µm', '–'};
end
words = repmat({''}, 1, numel(names));
words(ismember(names, {'part', 'a', 'b'})) = {'housingfea_part_'};
words(strcmp(names, 'role')) = {'housingfea_role_'};
if nargin > 2
    blank = repmat({NaN}, 1, numel(names));
    blank(~cellfun(@isempty, words)) = {''};
    rows = [rows; repmat(blank, n - size(rows, 1), 1)];
end
t = cell2table(rows, 'VariableNames', names);
t.Properties.VariableUnits = units;
t = addprop(t, {'label_tr', 'label_en', 'words'}, {'variable', 'variable', 'variable'});
label = @(lang) cellfun(@(c) gbd.ui.str(['housingfea_col_' c], lang), names, 'UniformOutput', false);
t.Properties.CustomProperties.label_tr = label('tr');
t.Properties.CustomProperties.label_en = label('en');
t.Properties.CustomProperties.words = words;
end
