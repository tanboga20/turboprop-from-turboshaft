function S = spec()
%SPEC The page definition of the noise calculator.
%   S = gbd.calc.noise.spec() follows the calculator contract (gbd.calc.validateSpec): the
%   inputs in four sections (operating point; tip relief; comparing; gear meshes), the four
%   panels, the coverage and fromDesign, gbd.calc.noise.designSets (the whole design). Every text
%   comes from data/strings/noise.csv: noise_in_<id> the label of an input, noise_src_<id> its
%   source, followed for a number by the note on its range (noise_src_range), noise_help_<id>
%   what it is, noise_col_<name> the columns, the panels noise_howto_k, noise_sources_k,
%   noise_formula_k and noise_scope_k, the coverage noise_cov_k_item and noise_cov_k_reason.
%   The default is the T700 example at its maximum continuous power: the first stage and the two
%   meshes of the planetary stage. A row of the table whose count is 0 takes no part.

op = texts('noise_sec_point');
relief = texts('noise_sec_relief');
own = texts('noise_sec_compare');
gears = texts('noise_sec_mesh');

mesh = columns({'z1', 'z2', 'mn_mm', 'beta_deg', 'b_mm', 'ring', 'T1_Nm', 'n1_rpm', 'count', 'z_c'}, ...
    {'–', '–', 'mm', '°', 'mm', '1/0', 'N·m', 'rpm', '–', '–'}, ...
    [300, 1000, 50, Inf, 1000, Inf, 1e7, 2e5, 100, 1000], [
    31, 112, 2,    15, 52, 0, 388.48, 22000,  1, 0
    31, 39,  2.25, 0,  56, 0, 223.13, 5526.7, 5, 39
    31, 101, 2.25, 0,  56, 1, 223.13, 5526.7, 5, 101]);

% id, symbol, unit, type, choices, default, lo, hi, section
defs = {
    'nz_P_kW',     'P',                          'kW',  'number', {}, 895,  1,   50000, op
    'nz_n_rpm',    'n_{p}',                      'rpm', 'number', {}, 1700, 50,  20000, op
    'nz_share',    'f_{T}',                      '%',   'number', {}, 50,   0,   200,   op
    'nz_relief',   '',                           '',    'choice', {'max', 'cruise', 'none', 'own'}, 'max', [], [], relief
    'nz_Ca_um',    'C_{a}',                      'µm',  'number', {}, 20,   0,   500,   relief
    'nz_ref_dB',   'I_{ref}',                    'dB',  'number', {}, [],   -200, 200,  own
    'nz_limit_dB', 'L_{W,max}',                  'dB',  'number', {}, [],   50,  200,   own
    'nz_mesh',     'z, m_{n}, T_{1}, n_{1}, z_{c}', 'mm, N·m', 'table', {}, mesh, [], [], gears
    };
range = texts('noise_src_range');
inputs = cell(1, size(defs, 1));
for k = 1:size(defs, 1)
    [id, symbol, unit, type, choices, default, lo, hi, section] = defs{k, :};
    label = texts(['noise_in_' id]);
    source = texts(['noise_src_' id]);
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
    [panels.([field '_tr']), panels.([field '_en'])] = numbered(['noise_' name{1} '_']);
end

states = {'supported', 'partial', 'partial', 'partial', 'partial', 'unsupported', 'unsupported', 'unsupported'};
coverage = cell(1, numel(states));
for k = 1:numel(states)
    item = texts(sprintf('noise_cov_%d_item', k));
    reason = {'', ''};
    if ~strcmp(states{k}, 'supported')
        reason = texts(sprintf('noise_cov_%d_reason', k));
    end
    coverage{k} = struct('item_tr', item{1}, 'item_en', item{2}, 'state', states{k}, ...
        'reason_tr', reason{1}, 'reason_en', reason{2});
end
coverage = [coverage{:}];

S = struct('inputs', inputs, 'panels', panels, 'coverage', coverage, ...
    'fromDesign', @gbd.calc.noise.designSets);
end

function t = columns(names, units, hi, values)
% A table input with the headings noise_col_<name> in both languages and the upper limit hi
% of each column.
t = array2table(values, 'VariableNames', names);
t.Properties.VariableUnits = units;
t = addprop(t, {'label_tr', 'label_en', 'hi'}, {'variable', 'variable', 'variable'});
t.Properties.CustomProperties.hi = hi;
heads = cellfun(@(c) texts(['noise_col_' c]), names, 'UniformOutput', false);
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
