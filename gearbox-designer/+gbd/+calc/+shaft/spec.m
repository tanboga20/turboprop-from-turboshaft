function S = spec()
%SPEC The page definition of the shaft calculator.
%   S = gbd.calc.shaft.spec() follows the calculator contract (gbd.calc.validateSpec):
%   the inputs in four sections (geometry, loads, material and factors, criteria), the
%   four panels, the six coverage items and fromDesign, gbd.calc.shaft.designSets (one
%   input set per shaft of a design). Every text comes from data/strings/shaft.csv: the
%   label of input <id> is shaft_in_<id>, its source shaft_src_<id> followed, for a
%   number, by the note on its range (shaft_src_range); the panels the numbered rows
%   shaft_howto_k, shaft_sources_k, shaft_formula_k and shaft_scope_k, the coverage items
%   shaft_cov_k_item and shaft_cov_k_reason.
%   The defaults: a solid 40 mm shaft between bearings 200 mm apart with a disc of 5 kg
%   and 1000 N at mid-span, 200 N·m and 100 N·m in running (limit loads 1.375 times),
%   20000 rpm; the design's material (AISI 4340), notch and Marin factors and criteria.
%   The strength method is the design's (Shigley, Goodman–Marin); the simplified DIN 743
%   path is not offered: no source at hand gives its relations (coverage).

geo = texts('shaft_sec_geometry');
loads = texts('shaft_sec_loads');
mat = texts('shaft_sec_material');
crit = texts('shaft_sec_criteria');

% id, symbol, unit, type, choices, default, lo, hi, section
defs = {
    'shaft_model',  '',                 '',       'choice', {'simply_supported', 'overhung'}, 'simply_supported', [], [], geo
    'do_mm',        'd_o',              'mm',     'number', {}, 40,     1,     1000,  geo
    'di_mm',        'd_i',              'mm',     'number', {}, 0,      0,     999,   geo
    'L_mm',         'L',                'mm',     'number', {}, 200,    1,     1e4,   geo
    'x_mm',         'x',                'mm',     'number', {}, [],     1,     1e4,   geo
    'a_mm',         'a',                'mm',     'number', {}, 100,    1,     1e4,   geo
    'md_kg',        'm_d',              'kg',     'number', {}, 5,      0,     1e4,   geo
    'Fr_N',         'F_r',              'N',      'number', {}, 1000,   0,     1e7,   loads
    'T_Nm',         'T',                'N·m',    'number', {}, 200,    0,     1e6,   loads
    'Malt_Nm',      'M_{alt}',          'N·m',    'number', {}, 100,    0,     1e6,   loads
    'Fa_N',         'F_a',              'N',      'number', {}, 0,      0,     1e7,   loads
    'Tlim_Nm',      'T_{lim}',          'N·m',    'number', {}, 275,    0,     1e6,   loads
    'Mlim_Nm',      'M_{lim}',          'N·m',    'number', {}, 137.5,  0,     1e6,   loads
    'Falim_N',      'F_{a,lim}',        'N',      'number', {}, 0,      0,     1e7,   loads
    'n_rpm',        'n',                'rpm',    'number', {}, 20000,  0,     2e5,   loads
    'Su_MPa',       'S_u',              'MPa',    'number', {}, 1240,   100,   3000,  mat
    'Sy_MPa',       'S_y',              'MPa',    'number', {}, 1080,   100,   3000,  mat
    'E_MPa',        'E',                'MPa',    'number', {}, 205000, 1e4,   5e5,   mat
    'rho_kgm3',     '\rho',             'kg/m³',  'number', {}, 7850,   1000,  25000, mat
    'Kf',           'K_f',              '–',      'number', {}, 2.0,    1,     5,     mat
    'Kfs',          'K_{fs}',           '–',      'number', {}, 1.6,    1,     5,     mat
    'ka',           'k_a',              '–',      'number', {}, [],     0.1,   1,     mat
    'ke',           'k_e',              '–',      'number', {}, 0.753,  0.5,   1,     mat
    'shaft_method', '',                 '',       'choice', {'design'}, 'design', [], [], crit
    'nfmin',        'n_{f,min}',        '–',      'number', {}, gbd.audit.limit('shaft_fatigue', 'N'), 1,     5,     crit
    'kult',         'k_{ult}',          '–',      'number', {}, gbd.audit.limit('ultimate_load', 'U'), 1,     3,     crit
    'ncrmargin',    'k_{crit}',         '–',      'number', {}, gbd.audit.limit('speed_margin', 'N'), 1,     3,     crit
    'ncontmax',     'k_{cont}',         '–',      'number', {}, 1.01,   1,     1.5,   crit
    'ylim_mm',      'y_{lim}',          'mm',     'number', {}, gbd.audit.limit('shaft_deflection', 'N'), 0,     10,    crit
    'ytiplim_mm',   'y_{tip,lim}',      'mm',     'number', {}, [],     0,     10,    crit
    'thetalim_rad', '\theta_{lim}',     'rad',    'number', {}, [],     0,     0.1,   crit
    };
range = texts('shaft_src_range');
inputs = cell(1, size(defs, 1));
for k = 1:size(defs, 1)
    [id, symbol, unit, type, choices, default, lo, hi, section] = defs{k, :};
    label = texts(['shaft_in_' id]);
    source = texts(['shaft_src_' id]);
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
    [panels.([field '_tr']), panels.([field '_en'])] = numbered(['shaft_' name{1} '_']);
end

states = {'supported', 'unsupported', 'partial', 'unsupported', 'unsupported', 'partial', ...
    'partial'};
coverage = cell(1, numel(states));
for k = 1:numel(states)
    item = texts(sprintf('shaft_cov_%d_item', k));
    reason = {'', ''};
    if ~strcmp(states{k}, 'supported')
        reason = texts(sprintf('shaft_cov_%d_reason', k));
    end
    coverage{k} = struct('item_tr', item{1}, 'item_en', item{2}, 'state', states{k}, ...
        'reason_tr', reason{1}, 'reason_en', reason{2});
end
coverage = [coverage{:}];

S = struct('inputs', inputs, 'panels', panels, 'coverage', coverage, ...
    'fromDesign', @(res) gbd.calc.shaft.designSets(res, 'all'));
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
