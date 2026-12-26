function S = spec()
%SPEC The page definition of the tolerance stack calculator.
%   S = gbd.calc.stack.spec() follows the calculator contract (gbd.calc.validateSpec): the
%   inputs in five sections (chain and range asked for; gear pair; axial chain and shim;
%   temperature; own chain), the four panels, the coverage items and fromDesign,
%   gbd.calc.stack.designSets (the backlash chain of each mesh of a design).
%   stack_template chooses the chain (gbd.calc.stack.templates); 'custom' takes the table
%   chain, whose cells are numbers as the page edits them: the distribution is 1 (normal)
%   or 2 (uniform), the rows are known by their number and a blank row is not used.
%   Every text comes from data/strings/stack.csv: stack_in_<id> the label of an input,
%   stack_src_<id> its source, followed for a number by the note on its range
%   (stack_src_range), stack_col_<name> the columns of the table; the panels
%   stack_howto_k, stack_sources_k, stack_formula_k, stack_scope_k; the coverage items
%   stack_cov_k_item, stack_cov_k_reason. The values of pair_type are the gear pair's.
%   The defaults: a first stage of 31/110 teeth, module 2 mm and 15° with allowances chosen
%   for that module (gbd.calc.stack.designSets), no temperature change; the other lengths are sample values.

want = texts('stack_sec_range');
pair = texts('stack_sec_pair');
axial = texts('stack_sec_axial');
temp = texts('stack_sec_temperature');
own = texts('stack_sec_custom');

% a sample chain of three rows, the other rows blank
cols = {'nominal', 'upper', 'lower', 'coef', 'dist'};
rows = NaN(10, numel(cols));
rows(1:3, :) = [50 0.05 0 1 1; 45 0 -0.05 -1 1; 4.8 0.05 -0.05 -1 2];
chain = array2table(rows, 'VariableNames', cols);
chain.Properties.VariableUnits = {'mm', 'mm', 'mm', '–', '–'};
chain = addprop(chain, {'label_tr', 'label_en'}, {'variable', 'variable'});
names = cellfun(@(c) texts(['stack_col_' c]), cols, 'UniformOutput', false);
chain.Properties.CustomProperties.label_tr = cellfun(@(t) t{1}, names, 'UniformOutput', false);
chain.Properties.CustomProperties.label_en = cellfun(@(t) t{2}, names, 'UniformOutput', false);

kinds = {'backlash', 'axial', 'shim', 'custom'};
% id, symbol, unit, type, choices, default, lo, hi, section
defs = {
    'stack_template',  '',        '',    'choice', kinds, 'backlash', [], [],          want
    'stack_criterion', '',        '',    'choice', {'worst', 'rss'}, 'worst', [], [],  want
    'lo_mm',       'R_{min}',     'mm',  'number', {}, [],      -1000, 1000,  want
    'hi_mm',       'R_{max}',     'mm',  'number', {}, [],      -1000, 1000,  want
    'nMC',         'N_{MC}',      '–',   'number', {}, 100000,  1000,  1e6,   want
    'pair_type',   '',            '',    'choice', {'external', 'internal'}, 'external', [], [], pair
    'z1',          'z_1',         '–',   'number', {}, 31,      6,     300,   pair
    'z2',          'z_2',         '–',   'number', {}, 110,     6,     1000,  pair
    'mn_mm',       'm_n',         'mm',  'number', {}, 2,       0.5,   50,    pair
    'alphan_deg',  '\alpha_n',    '°',   'number', {}, 20,      14.5,  30,    pair
    'beta_deg',    '\beta',       '°',   'number', {}, 15,      0,     45,    pair
    'x1',          'x_1',         '–',   'number', {}, 0,       -1,    2,     pair
    'x2',          'x_2',         '–',   'number', {}, 0,       -1,    2,     pair
    'Esns1_um',    'E_{sns1}',    'µm',  'number', {}, -70,     -1000, 0,     pair
    'Tsn1_um',     'T_{sn1}',     'µm',  'number', {}, 30,      0,     1000,  pair
    'Esns2_um',    'E_{sns2}',    'µm',  'number', {}, -90,     -1000, 0,     pair
    'Tsn2_um',     'T_{sn2}',     'µm',  'number', {}, 40,      0,     1000,  pair
    'Aa_um',       'A_a',         'µm',  'number', {}, 10,      0,     1000,  pair
    'Fr1_um',      'F_{r1}',      'µm',  'number', {}, 12,      0,     1000,  pair
    'Fr2_um',      'F_{r2}',      'µm',  'number', {}, 14,      0,     1000,  pair
    'LH_mm',       'L_H',         'mm',  'number', {}, 120,     1,     1e4,   axial
    'tLH_mm',      't_H',         'mm',  'number', {}, 0.05,    0,     10,    axial
    'LS_mm',       'L_S',         'mm',  'number', {}, 79.7,    0,     1e4,   axial
    'tLS_mm',      't_S',         'mm',  'number', {}, 0.05,    0,     10,    axial
    'B_mm',        'B',           'mm',  'number', {}, 20,      1,     1000,  axial
    'tB_mm',       't_B',         'mm',  'number', {}, 0.12,    0,     10,    axial
    'gset_mm',     'g_{set}',     'mm',  'number', {}, 0.1,     0,     10,    axial
    'step_mm',     '\Delta s',    'mm',  'number', {}, 0.05,    0.001, 10,    axial
    'TH_C',        '\vartheta_H', '°C',  'number', {}, 20,      -60,   250,   temp
    'TG_C',        '\vartheta_G', '°C',  'number', {}, 20,      -60,   250,   temp
    'alphaH',      '\alpha_H',    '1/K', 'number', {}, 21.5e-6, 0,     5e-5,  temp
    'alphaG',      '\alpha_G',    '1/K', 'number', {}, 11.9e-6, 0,     5e-5,  temp
    'chain',       'x_i',         'mm',  'table',  {}, chain,   [],    [],    own
    };
range = texts('stack_src_range');
inputs = cell(1, size(defs, 1));
for k = 1:size(defs, 1)
    [id, symbol, unit, type, choices, default, lo, hi, section] = defs{k, :};
    label = texts(['stack_in_' id]);
    source = texts(['stack_src_' id]);
    if strcmp(type, 'number')
        source = strcat(source, {' '}, range);
    end
    inputs{k} = struct('id', id, 'label_tr', label{1}, 'label_en', label{2}, 'symbol', symbol, ...
        'unit', unit, 'type', type, 'choices', {choices}, 'default', {default}, 'lo', lo, 'hi', hi, ...
        'section_tr', section{1}, 'section_en', section{2}, 'source_tr', source{1}, ...
        'source_en', source{2});
end
inputs = [inputs{:}];
% whole numbers (the teeth and the samples): gbd.calc.shared.checkInputs rejects a fraction
[inputs.integer] = deal(false);
[inputs(ismember({inputs.id}, {'z1', 'z2', 'nMC'})).integer] = deal(true);

panels = struct();
for name = {'howto', 'sources', 'formula', 'scope'}
    field = name{1};
    if strcmp(field, 'formula')
        field = 'formulas';
    end
    [panels.([field '_tr']), panels.([field '_en'])] = numbered(['stack_' name{1} '_']);
end

states = {'supported', 'supported', 'partial', 'unsupported', 'unsupported'};
coverage = cell(1, numel(states));
for k = 1:numel(states)
    item = texts(sprintf('stack_cov_%d_item', k));
    reason = {'', ''};
    if ~strcmp(states{k}, 'supported')
        reason = texts(sprintf('stack_cov_%d_reason', k));
    end
    coverage{k} = struct('item_tr', item{1}, 'item_en', item{2}, 'state', states{k}, ...
        'reason_tr', reason{1}, 'reason_en', reason{2});
end
coverage = [coverage{:}];

S = struct('inputs', inputs, 'panels', panels, 'coverage', coverage, ...
    'fromDesign', @(res) gbd.calc.stack.designSets(res, 'all'));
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
