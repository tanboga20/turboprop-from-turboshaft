function S = spec()
%SPEC The page definition of the gear pair calculator.
%   S = gbd.calc.gearpair.spec() follows the calculator contract (gbd.calc.validateSpec):
%   the inputs of a cylindrical involute gear pair in five sections (geometry, load,
%   material and life, criteria, backlash), the four panels, the ten coverage items
%   and fromDesign, gbd.calc.gearpair.designSets (one input set per mesh of a design).
%   Every text comes from data/strings/gearpair.csv: the label of input <id> is
%   gearpair_in_<id>, its source gearpair_src_<id> followed, for a number, by the note
%   on its range (gearpair_src_range); the panels are the numbered rows gearpair_howto_k,
%   gearpair_sources_k, gearpair_formula_k and gearpair_scope_k, the coverage items
%   gearpair_cov_k_item and gearpair_cov_k_reason (items 5 and 6: gearpair_cov_5_reason_least and
%   gearpair_cov_6_reason_trochoid).
%   The defaults: a helical external pair of the design's first stage kind, 25/80 teeth,
%   module 3 mm, 15 deg, 60 mm wide, unshifted, on the standard basic rack of ISO 53:1998,
%   Table 2 (Annex A, Table A.1, profile A: 20 deg, 1, 1.25, 0.38 modules), 400 N·m at
%   20000 rpm, with the design's rating factors and limits (rgb_inputs), the tooth
%   root by Method B of ISO 6336-3:2019 ('iso_b'; 'design' is the design's approach,
%   which designSets takes); the optional inputs (working centre distance, tip diameters,
%   tooth thickness deviations, least backlash) empty.

geo = texts('gearpair_sec_geometry');
loads = texts('gearpair_sec_load');
mat = texts('gearpair_sec_material');
crit = texts('gearpair_sec_criteria');
back = texts('gearpair_sec_backlash');

% id, symbol, unit, type, choices, default, lo, hi, section
defs = {
    'pair_type',   '',                 '',    'choice', {'external', 'internal'}, 'external', [], [], geo
    'z1',          'z_1',              '–',    'number', {}, 25,    6,     300,   geo
    'z2',          'z_2',              '–',    'number', {}, 80,    6,     1000,  geo
    'mn_mm',       'm_n',              'mm',   'number', {}, 3,     0.5,   50,    geo
    'alphan_deg',  '\alpha_n',         '°',    'number', {}, 20,    14.5,  30,    geo
    'beta_deg',    '\beta',            '°',    'number', {}, 15,    0,     45,    geo
    'b_mm',        'b',                'mm',   'number', {}, 60,    1,     1000,  geo
    'x1',          'x_1',              '–',    'number', {}, 0,     -1,    2,     geo
    'x2',          'x_2',              '–',    'number', {}, 0,     -1,    2,     geo
    'aw_mm',       'a_w',              'mm',   'number', {}, [],    1,     1e5,   geo
    'da1_mm',      'd_{a1}',           'mm',   'number', {}, [],    1,     1e5,   geo
    'da2_mm',      'd_{a2}',           'mm',   'number', {}, [],    1,     1e5,   geo
    'haP',         'h_{aP}^*',         '–',    'number', {}, 1,     0.5,   1.5,   geo
    'hfP',         'h_{fP}^*',         '–',    'number', {}, 1.25,  0.8,   1.6,   geo
    'rhofP',       '\rho_{fP}^*',      '–',    'number', {}, 0.38,  0,     0.5,   geo
    'T1_Nm',       'T_1',              'N·m',  'number', {}, 400,   0,     1e7,   loads
    'n1_rpm',      'n_1',              'rpm',  'number', {}, 20000, 0,     2e5,   loads
    'KA',          'K_A',              '–',    'number', {}, 1.25,  1,     3,     loads
    'Kv',          'K_v',              '–',    'number', {}, 1.1,   1,     3,     loads
    'KHb',         'K_{H\beta}',       '–',    'number', {}, gbd.audit.limit('load_spread', 'N'), 1,     3,     loads
    'KHa',         'K_{H\alpha}',      '–',    'number', {}, 1,     1,     3,     loads
    'Kgam',        'K_\gamma',         '–',    'number', {}, 1,     1,     2,     loads
    'Kst',         'K_{st}',           '–',    'number', {}, 1.375, 1,     1000,  loads
    'ZE',          'Z_E',              '√MPa', 'number', {}, 189.8, 100,   300,   mat
    'sHlim1_MPa',  '\sigma_{Hlim1}',   'MPa',  'number', {}, 1500,  200,   2000,  mat
    'sHlim2_MPa',  '\sigma_{Hlim2}',   'MPa',  'number', {}, 1500,  200,   2000,  mat
    'sFlim1_MPa',  '\sigma_{Flim1}',   'MPa',  'number', {}, 500,   100,   1000,  mat
    'sFlim2_MPa',  '\sigma_{Flim2}',   'MPa',  'number', {}, 500,   100,   1000,  mat
    'YM1',         'Y_{M1}',           '–',    'number', {}, 1,     0.5,   1,     mat
    'YM2',         'Y_{M2}',           '–',    'number', {}, 1,     0.5,   1,     mat
    'ZNT1',        'Z_{NT1}',          '–',    'number', {}, 0.85,  0.5,   3,     mat
    'ZNT2',        'Z_{NT2}',          '–',    'number', {}, 0.85,  0.5,   3,     mat
    'YNT1',        'Y_{NT1}',          '–',    'number', {}, 0.85,  0.5,   3,     mat
    'YNT2',        'Y_{NT2}',          '–',    'number', {}, 0.85,  0.5,   3,     mat
    'ZNTst1',      'Z_{NT1,st}',       '–',    'number', {}, 1.6,   0.5,   3,     mat
    'ZNTst2',      'Z_{NT2,st}',       '–',    'number', {}, 1.6,   0.5,   3,     mat
    'YNTst1',      'Y_{NT1,st}',       '–',    'number', {}, 2.5,   0.5,   3,     mat
    'YNTst2',      'Y_{NT2,st}',       '–',    'number', {}, 2.5,   0.5,   3,     mat
    'ZLvR',        'Z_{LvR}',          '–',    'number', {}, 0.95,  0.5,   1.2,   mat
    'fZCa',        'f_{ZCa}',          '–',    'number', {}, 1,     1,     1.5,   mat
    'SHmin',       'S_{H,min}',        '–',    'number', {}, gbd.audit.limit('pitting', 'N'), 0.5,   5,     crit
    'SFmin',       'S_{F,min}',        '–',    'number', {}, gbd.audit.limit('root_endless', 'N'), 0.5,   5,     crit
    'SHminst',     'S_{H,min,st}',     '–',    'number', {}, [],    0.5,   5,     crit
    'SFminst',     'S_{F,min,st}',     '–',    'number', {}, [],    0.5,   5,     crit
    'vmax_ms',     'v_{max}',          'm/s',  'number', {}, gbd.audit.limit('pitch_line_helical', 'N'), 1,     400,   crit
    'root_method', '',                 '',    'choice', {'design', 'iso_b'}, 'iso_b', [], [], crit
    'Asn1_mm',     'A_{sn1}',          'mm',   'number', {}, [],    -1,    0,     back
    'Asn2_mm',     'A_{sn2}',          'mm',   'number', {}, [],    -1,    0,     back
    'Aa_mm',       'A_a',              'mm',   'number', {}, 0,     -1,    1,     back
    'jmin_mm',     'j_{n,min}',        'mm',   'number', {}, [],    0,     5,     back
    };
range = texts('gearpair_src_range');
inputs = cell(1, size(defs, 1));
for k = 1:size(defs, 1)
    [id, symbol, unit, type, choices, default, lo, hi, section] = defs{k, :};
    label = texts(['gearpair_in_' id]);
    source = texts(['gearpair_src_' id]);
    if strcmp(type, 'number')
        source = strcat(source, {' '}, range);
    end
    inputs{k} = struct('id', id, 'label_tr', label{1}, 'label_en', label{2}, 'symbol', symbol, ...
        'unit', unit, 'type', type, 'choices', {choices}, 'default', {default}, 'lo', lo, 'hi', hi, ...
        'section_tr', section{1}, 'section_en', section{2}, 'source_tr', source{1}, ...
        'source_en', source{2});
end
inputs = [inputs{:}];
% whole numbers (the tooth counts): gbd.calc.shared.checkInputs rejects a fraction
[inputs.integer] = deal(false);
[inputs(ismember({inputs.id}, {'z1', 'z2'})).integer] = deal(true);

panels = struct();
for name = {'howto', 'sources', 'formula', 'scope'}
    field = name{1};
    if strcmp(field, 'formula')
        field = 'formulas';
    end
    [panels.([field '_tr']), panels.([field '_en'])] = numbered(['gearpair_' name{1} '_']);
end

states = {'supported', 'partial', 'partial', 'supported', 'partial', 'partial', ...
    'supported', 'unsupported', 'unsupported', 'partial'};
% the reason rows: gearpair_cov_k_reason, or the row named here
reasons = arrayfun(@(k) sprintf('gearpair_cov_%d_reason', k), 1:numel(states), ...
    'UniformOutput', false);
reasons{5} = 'gearpair_cov_5_reason_least';
reasons{6} = 'gearpair_cov_6_reason_trochoid';
coverage = cell(1, numel(states));
for k = 1:numel(states)
    item = texts(sprintf('gearpair_cov_%d_item', k));
    reason = {'', ''};
    if ~strcmp(states{k}, 'supported')
        reason = texts(reasons{k});
    end
    coverage{k} = struct('item_tr', item{1}, 'item_en', item{2}, 'state', states{k}, ...
        'reason_tr', reason{1}, 'reason_en', reason{2});
end
coverage = [coverage{:}];

S = struct('inputs', inputs, 'panels', panels, 'coverage', coverage, ...
    'fromDesign', @(res) gbd.calc.gearpair.designSets(res, 'all'));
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
