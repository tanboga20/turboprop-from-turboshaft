function S = spec()
%SPEC The page definition of the oil film and scuffing tool.
%   S = gbd.calc.film.spec() follows the calculator contract (gbd.calc.validateSpec): the
%   inputs of one gear mesh in six sections (gear pair; load; temperatures; flanks; hardened
%   layer; limits), the four panels, the coverage and fromDesign, gbd.calc.film.designSets (a set
%   per mesh).
%   Every text comes from data/strings/film.csv: film_in_<id> the label of an input,
%   film_help_<id> what it is, film_src_<id> its source, followed for a number by the note on its
%   range (film_src_range); the panels film_howto_k, film_sources_k, film_formula_k and
%   film_scope_k; the coverage film_cov_k_item and film_cov_k_reason.
%   The defaults are the gear pair of the example in P. Lynwander, Gear Technology, May/June
%   1985, Table 2, whose results are published. Its teeth were not measured: Tteeth_C is an
%   assumption, and the hardened layer is an example of the app. An empty Tteeth_max_C stands for
%   Tteeth_C, an empty Tscuff_C for the value of the oil. lambda_min has no default: how thick the
%   film must be is a rule of each company.

pair = say('film_sec_pair');
load = say('film_sec_load');
oil = say('film_sec_oil');
flank = say('film_sec_flank');
layer = say('film_sec_layer');
limit = say('film_sec_limit');

% id, symbol, unit, type, choices, default, lo, hi, section
defs = {
    'pair_type',  '',              '',     'choice', {'external', 'internal'}, 'external', [], [], pair
    'z1',         'z_1',           '–',    'number', {}, 25,     6,    300,  pair
    'z2',         'z_2',           '–',    'number', {}, 85,     6,    1000, pair
    'mn_mm',      'm_n',           'mm',   'number', {}, 2.54,   0.5,  50,   pair
    'alphan_deg', '\alpha_n',      '°',    'number', {}, 25,     14.5, 30,   pair
    'beta_deg',   '\beta',         '°',    'number', {}, 0,      0,    45,   pair
    'b_mm',       'b',             'mm',   'number', {}, 25.4,   1,    1000, pair
    'x1',         'x_1',           '–',    'number', {}, 0,      -1,   2,    pair
    'x2',         'x_2',           '–',    'number', {}, 0,      -1,   2,    pair
    'da1_mm',     'd_{a1}',        'mm',   'number', {}, [],     1,    1e5,  pair
    'da2_mm',     'd_{a2}',        'mm',   'number', {}, [],     1,    1e5,  pair
    'film_driver', '',             '',     'choice', {'gear1', 'gear2'}, 'gear1', [], [], pair
    'T1_Nm',      'T_1',           'N·m',  'number', {}, 163.7,  0.1,  1e7,  load
    'n1_rpm',     'n_1',           'rpm',  'number', {}, 12223,  1,    2e5,  load
    'K',          'K_{\gamma}',    '–',    'number', {}, 1,      1,    5,    load
    'K_rest',     'K_R',           '–',    'number', {}, 1,      1,    10,   load
    'film_oil',   '',              '',     'choice', {'mil23699', 'mil7808', 'dod85734'}, 'mil23699', [], [], oil
    'Tb_C',       'T_b',           '°C',   'number', {}, 71,     -40,  200,  oil
    'Tteeth_C',   'T_M',           '°C',   'number', {}, 95,     -40,  400,  oil
    'Tteeth_max_C', 'T_{M,max}',   '°C',   'number', {}, [],     -40,  500,  oil
    'mp_class',   '',              '',     'choice', {'low', 'medium', 'high'}, 'low', [], [], oil
    'Ra_um',      'Ra',            'µm',   'number', {}, 0.46,   0.05, 1.1,  flank
    'tip_relief', '',              '',     'choice', {'yes', 'no'}, 'yes', [], [], flank
    'film_case',  '',              '',     'choice', {'carburized', 'other'}, 'carburized', [], [], layer
    'CHD_mm',     'CHD',           'mm',   'number', {}, 0.5,    0.05, 10,   layer
    'HV_surface', 'HV_s',          'HV',   'number', {}, 700,    300,  1200, layer
    'HV_core',    'HV_c',          'HV',   'number', {}, 400,    100,  700,  layer
    'Tscuff_C',   'T_S',           '°C',   'number', {}, [],     80,   500,  limit
    'lambda_min', '\lambda_{min}', '–',    'number', {}, [],     0.1,  10,   limit
    };
range = say('film_src_range');
inputs = cell(1, size(defs, 1));
for k = 1:size(defs, 1)
    [id, symbol, unit, type, choices, default, lo, hi, section] = defs{k, :};
    label = say(['film_in_' id]);
    source = say(['film_src_' id]);
    if strcmp(type, 'number')
        source = strcat(source, {' '}, range);
    end
    inputs{k} = struct('id', id, 'label_tr', label{1}, 'label_en', label{2}, 'symbol', symbol, ...
        'unit', unit, 'type', type, 'choices', {choices}, 'default', {default}, 'lo', lo, 'hi', hi, ...
        'section_tr', section{1}, 'section_en', section{2}, 'source_tr', source{1}, 'source_en', source{2});
end
inputs = [inputs{:}];
[inputs.integer] = deal(false);
[inputs(ismember({inputs.id}, {'z1', 'z2'})).integer] = deal(true);

panels = struct();
for name = {'howto', 'sources', 'formula', 'scope'}
    field = name{1};
    if strcmp(field, 'formula')
        field = 'formulas';
    end
    [panels.([field '_tr']), panels.([field '_en'])] = numbered(['film_' name{1} '_']);
end

states = {'supported', 'supported', 'supported', 'partial', 'partial', 'partial', 'unsupported', 'partial'};
coverage = cell(1, numel(states));
for k = 1:numel(states)
    item = say(sprintf('film_cov_%d_item', k));
    reason = {'', ''};
    if ~strcmp(states{k}, 'supported')
        reason = say(sprintf('film_cov_%d_reason', k));
    end
    coverage{k} = struct('item_tr', item{1}, 'item_en', item{2}, 'state', states{k}, 'reason_tr', reason{1}, ...
        'reason_en', reason{2});
end
S = struct('inputs', inputs, 'panels', panels, 'coverage', [coverage{:}], 'fromDesign', @gbd.calc.film.designSets);
end

function t = say(key)
% The dictionary text key in both languages, {tr, en}.
t = {gbd.ui.str(key, 'tr'), gbd.ui.str(key, 'en')};
end

function [tr, en] = numbered(prefix)
% The rows prefix1, prefix2, ... of the dictionary, in both languages.
T = gbd.ui.str('tr');
[tr, en] = deal({});
k = 1;
while isfield(T, sprintf('%s%d', prefix, k))
    t = say(sprintf('%s%d', prefix, k));
    tr{end + 1} = t{1}; %#ok<AGROW>
    en{end + 1} = t{2}; %#ok<AGROW>
    k = k + 1;
end
end
