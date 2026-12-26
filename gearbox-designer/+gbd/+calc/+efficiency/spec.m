function S = spec()
%SPEC The page definition of the efficiency and heat calculator.
%   S = gbd.calc.efficiency.spec() follows the calculator contract
%   (gbd.calc.validateSpec): the inputs in four sections (power; oil and flanks; meshes;
%   bearings and turning gears), the four panels, the coverage and fromDesign,
%   gbd.calc.efficiency.designSets (the whole design at its maximum continuous power).
%   Every text comes from data/strings/efficiency.csv: the label of input <id> is
%   efficiency_in_<id>, its source efficiency_src_<id> followed, for a number, by the note
%   on its range (efficiency_src_range); a table column efficiency_col_<name>; the panels
%   the numbered rows efficiency_howto_k, efficiency_sources_k, efficiency_formula_k and
%   efficiency_scope_k; the coverage efficiency_cov_k_item and efficiency_cov_k_reason.
%   The default is a sample gearbox of 895 kW: a helical first stage and a planetary
%   second stage, its bearings and gears, in round numbers near those of the example. In a
%   table a row whose count is 0 takes no part. The upper limits of the table columns
%   (gbd.calc.shared.checkInputs) are, like the ranges of the fields, wide limits of the
%   app; the ring mark and the helix angle are left to the row check of compute (Inf).

power = texts('efficiency_sec_power');
oil = texts('efficiency_sec_oil');
gears = texts('efficiency_sec_mesh');
turning = texts('efficiency_sec_bearing');

mesh = columns({'z1', 'z2', 'mn_mm', 'beta_deg', 'b_mm', 'ring', 'T1_Nm', 'n1_rpm', 'count'}, ...
    {'–', '–', 'mm', '°', 'mm', '1/0', 'N·m', 'rpm', '–'}, ...
    [300, 1000, 50, Inf, 1000, Inf, 1e7, 2e5, 100], [
    31, 112, 2,   15, 52, 0, 388.5, 22000, 1
    31, 39,  2.5, 0,  46, 0, 280,   5500,  4
    31, 101, 2.5, 0,  46, 1, 280,   5500,  4]);
bearing = columns({'dm_mm', 'n_rpm', 'Ft_N', 'F0_N', 'f0', 'f1', 'count'}, ...
    {'mm', 'rpm', 'N', 'N', '–', '–', '–'}, [2000, 2e5, 1e7, 1e7, 100, 0.1, 100], [
    60,  22000, 7000,  0,     2, 0.0003, 2
    60,  22000, 5000,  0,     9, 0.0005, 1
    80,  6090,  7000,  0,     2, 0.0003, 2
    80,  6090,  5000,  0,     9, 0.0005, 1
    45,  5500,  15000, 1500,  11.6, 0.0005, 4
    130, 1700,  27000, 0,     9, 0.0005, 1
    130, 1700,  0,     10000, 2, 0.0003, 2]);
disc = columns({'d_mm', 'b_mm', 'n_rpm', 'count'}, {'mm', 'mm', 'rpm', '–'}, [5000, 1000, 2e5, 100], [
    64,  52, 22000, 1
    232, 52, 6090,  1
    98,  46, 6090,  1
    78,  46, 3800,  4
    253, 69, 1700,  1]);

% id, symbol, unit, type, choices, default, lo, hi, section
defs = {
    'P_kW',      'P',                 'kW',         'number', {}, 895, 0,    50000, power
    'fT_pct',    'f_T',               '%',          'number', {}, 100, 0,    200,   power
    'Pextra_W',  'P_{ext}',           'W',          'number', {}, 0,   0,    1e6,   power
    'eff_oil',   '',                  '',           'choice', {'mil23699', 'mil7808', 'dod85734'}, 'mil23699', [], [], oil
    'Toil_C',    'T_{oil}',           '°C',         'number', {}, 115, 20,   200,   oil
    'Ra_um',     'Ra',                'µm',         'number', {}, 0.3, 0.05, 5,     oil
    'XL',        'X_L',               '–',          'number', {}, 0.8, 0.3,  2,     oil
    'eff_mesh',  'z, m_{n}, T_{1}, n_{1}', 'mm, N·m',    'table',  {}, mesh, [],  [],    gears
    'eff_brg',   'd_{m}, n, F_{t}, F_{0}', 'mm, N',      'table',  {}, bearing, [], [],  turning
    'eff_disc',  'd, b, n',           'mm, rpm',    'table',  {}, disc, [],  [],    turning
    };
range = texts('efficiency_src_range');
inputs = cell(1, size(defs, 1));
for k = 1:size(defs, 1)
    [id, symbol, unit, type, choices, default, lo, hi, section] = defs{k, :};
    label = texts(['efficiency_in_' id]);
    source = texts(['efficiency_src_' id]);
    if strcmp(type, 'number')
        source = strcat(source, {' '}, range);
    end
    inputs{k} = struct('id', id, 'label_tr', label{1}, 'label_en', label{2}, 'symbol', symbol, ...
        'unit', unit, 'type', type, 'choices', {choices}, 'default', {default}, 'lo', lo, 'hi', hi, ...
        'section_tr', section{1}, 'section_en', section{2}, 'source_tr', source{1}, ...
        'source_en', source{2});
end
inputs = [inputs{:}];

panels = struct();
for name = {'howto', 'sources', 'formula', 'scope'}
    field = name{1};
    if strcmp(field, 'formula')
        field = 'formulas';
    end
    [panels.([field '_tr']), panels.([field '_en'])] = numbered(['efficiency_' name{1} '_']);
end

states = {'partial', 'partial', 'supported', 'partial', 'unsupported', 'unsupported'};
coverage = cell(1, numel(states));
for k = 1:numel(states)
    item = texts(sprintf('efficiency_cov_%d_item', k));
    reason = {'', ''};
    if ~strcmp(states{k}, 'supported')
        reason = texts(sprintf('efficiency_cov_%d_reason', k));
    end
    coverage{k} = struct('item_tr', item{1}, 'item_en', item{2}, 'state', states{k}, ...
        'reason_tr', reason{1}, 'reason_en', reason{2});
end
coverage = [coverage{:}];

S = struct('inputs', inputs, 'panels', panels, 'coverage', coverage, ...
    'fromDesign', @gbd.calc.efficiency.designSets);
end

function t = columns(names, units, hi, values)
% A table input with the headings efficiency_col_<name> in both languages and the upper
% limit hi of each column.
t = array2table(values, 'VariableNames', names);
t.Properties.VariableUnits = units;
t = addprop(t, {'label_tr', 'label_en', 'hi'}, {'variable', 'variable', 'variable'});
t.Properties.CustomProperties.hi = hi;
heads = cellfun(@(c) texts(['efficiency_col_' c]), names, 'UniformOutput', false);
t.Properties.CustomProperties.label_tr = cellfun(@(h) h{1}, heads, 'UniformOutput', false);
t.Properties.CustomProperties.label_en = cellfun(@(h) h{2}, heads, 'UniformOutput', false);
end

function t = texts(key)
% The dictionary text key in both languages, {tr, en}.
t = {gbd.ui.str(key, 'tr'), gbd.ui.str(key, 'en')};
end

function [tr, en] = numbered(prefix)
% The rows prefix1, prefix2, ... of the dictionary, in both languages.
T = gbd.ui.str('tr');
tr = {};
en = {};
k = 1;
while isfield(T, sprintf('%s%d', prefix, k))
    t = texts(sprintf('%s%d', prefix, k));
    tr{end + 1} = t{1}; %#ok<AGROW>
    en{end + 1} = t{2}; %#ok<AGROW>
    k = k + 1;
end
end
