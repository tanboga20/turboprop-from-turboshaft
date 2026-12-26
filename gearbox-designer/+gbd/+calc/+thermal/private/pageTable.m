function t = pageTable(which, rows)
%PAGETABLE A table input of the temperature tool as the page takes it.
%   t = pageTable(which, rows) makes the table which, 'nodes', 'links', 'oilways', 'pairs',
%   'bearings' or 'shafts', from a cell with a row per entry, with its units, its headings
%   (thermal_col_<column>) and the prefixes of its words (gbd.ui.columnWords). What the
%   columns hold stands in gbd.calc.thermal.readTables.
%   names = pageTable(which) is the list of its columns.

switch which
    case 'nodes'
        names = {'part', 'spot', 'C_JK', 'Qmesh_W', 'Qload_W', 'Qfix_W', 'Qdrag_W', 'Qwind_W', 'Qfilm_W', 'y_mm', 'r0_mm', ...
            'r1_mm', 'z0_mm', 'z1_mm'};
        units = [{'–', '–', 'J/K'}, repmat({'W'}, 1, 6), repmat({'mm'}, 1, 5)];
    case 'links'
        names = {'i', 'j', 'way', 'R_KW', 'A_mm2'};
        units = {'#', '#', '–', 'K/W', 'mm²'};
    case 'oilways'
        names = {'from', 'past', 'to', 'c_WK', 'A_mm2', 'share'};
        units = {'#', '#', '#', 'W/K', 'mm²', '–'};
    case 'pairs'
        names = {'pair', 'kind', 'g1', 'g2', 't1', 't2', 'f1', 'f2', 'z1', 'z2', 'mn_mm', 'alphan_deg', 'beta_deg', ...
            'x1', 'x2', 'b_mm', 'da1_mm', 'da2_mm', 'T1_Nm', 'n1_rpm', 'K', 'Es1_um', 'Ts1_um', 'Es2_um', 'Ts2_um', ...
            'Aa_um', 'Fr1_um', 'Fr2_um'};
        units = [{'–', '–'}, repmat({'#'}, 1, 6), {'–', '–', 'mm', '°', '°', '–', '–', 'mm', 'mm', 'mm', 'N·m', 'rpm', ...
            '–'}, repmat({'µm'}, 1, 7)];
    case 'bearings'
        names = {'part', 'type', 'ni', 'nw', 'no', 'ns', 'nh', 'd_mm', 'D_mm', 'Di_mm', 'De_mm', 'Dw_mm', 'bore_mm', ...
            'boss_mm', 'n_rpm', 'Ilo_um', 'Ihi_um', 'Olo_um', 'Ohi_um', 'Slo_um', 'Shi_um', 'Tmax_C', ...
            'wall_mm', 'Llo_um', 'Lhi_um'};
        units = [{'–', '–'}, repmat({'#'}, 1, 5), repmat({'mm'}, 1, 7), {'rpm'}, repmat({'µm'}, 1, 6), {'°C', 'mm', 'µm', 'µm'}];
    case 'shafts'
        names = {'part', 'L_mm', 's1', 's2', 'h1', 'h2'};
        units = {'–', 'mm', '#', '#', '#', '#'};
end
if nargin < 2
    t = names;
    return
end
words = repmat({''}, 1, numel(names));
prefix = {'part', 'thermal_part_'; 'spot', 'thermal_spot_'; 'way', 'thermal_way_'; 'share', 'thermal_share_'; ...
    'pair', 'thermal_pair_'; 'kind', 'thermal_kind_'; 'type', 'thermal_type_'};
for k = 1:size(prefix, 1)
    words(strcmp(names, prefix{k, 1})) = prefix(k, 2);
end
t = cell2table(rows, 'VariableNames', names);
t.Properties.VariableUnits = units;
t = addprop(t, {'label_tr', 'label_en', 'words'}, {'variable', 'variable', 'variable'});
label = @(lang) cellfun(@(c) gbd.ui.str(['thermal_col_' c], lang), names, 'UniformOutput', false);
t.Properties.CustomProperties.label_tr = label('tr');
t.Properties.CustomProperties.label_en = label('en');
t.Properties.CustomProperties.words = words;
end
