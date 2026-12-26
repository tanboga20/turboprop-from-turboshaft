function t = pageTable(which, rows)
%PAGETABLE A table of parts of the special cases page as the page takes it.
%   t = pageTable(which, rows) makes the table which, 'teeth', 'shafting', 'carriers', 'rotors',
%   'rollers' or 'joints', from a cell with a row per part, with its units, its headings
%   (special_col_<column>) and the prefix of the names of the parts (special_part_). What the
%   columns hold stands in gbd.calc.special.readParts.
%   names = pageTable(which) is the list of its columns.

switch which
    case 'teeth'
        names = {'part', 'SH', 'SF', 'Z_st', 'Y_st', 'cyc_min', 'dTt_K', 'dTtmax_K', 'dT_K', 'stage'};
        units = {'–', '–', '–', '–', '–', '1/min', 'K', 'K', 'K', '#'};
    case 'shafting'
        names = {'part', 'd_o', 'd_i', 'T', 'M_T', 'M_0', 'F_T', 'F_0', 'Re', 'Rm'};
        units = {'–', 'mm', 'mm', 'N·m', 'N·m', 'N·m', 'N', 'N', 'MPa', 'MPa'};
    case 'carriers'
        names = {'part', 'N', 'a', 'T', 'Kg', 'd_pin', 'd_bore', 'L', 'b', 'post_w', 'post_t', 't', 'R_o', ...
            'R_i', 'm', 'n', 'Re', 'Rm'};
        units = [{'–', '–', 'mm', 'N·m', '–'}, repmat({'mm'}, 1, 9), {'kg', 'rpm', 'MPa', 'MPa'}];
    case 'rotors'
        names = {'part', 'r_o', 'n', 'Re'};
        units = {'–', 'mm', 'rpm', 'MPa'};
    case 'rollers'
        names = {'part', 'C0', 'P_T', 'P_0', 'F_c', 'n', 'stage'};
        units = {'–', 'N', 'N', 'N', 'N', 'rpm', '#'};
    case 'joints'
        names = {'part', 'n', 'A_s', 'D_t', 'T', 'F_A', 'Re', 'Rm'};
        units = {'–', '–', 'mm²', 'mm', 'N·m', 'N', 'MPa', 'MPa'};
end
if nargin < 2
    t = names;
    return
end
t = cell2table(rows, 'VariableNames', names);
if isempty(rows)                            % a design without planets has no carriers
    t = array2table(zeros(0, numel(names)), 'VariableNames', names);
    t.part = cell(0, 1);
end
t.Properties.VariableUnits = units;
t = addprop(t, {'label_tr', 'label_en', 'words'}, {'variable', 'variable', 'variable'});
label = @(lang) cellfun(@(c) gbd.ui.str(['special_col_' c], lang), names, 'UniformOutput', false);
t.Properties.CustomProperties.label_tr = label('tr');
t.Properties.CustomProperties.label_en = label('en');
t.Properties.CustomProperties.words = [{'special_part_'}, repmat({''}, 1, numel(names) - 1)];
end
