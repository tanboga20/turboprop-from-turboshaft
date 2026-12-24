function S = spec()
%SPEC The page definition of the heat treatment calculator.
%   S = gbd.calc.heat.spec() follows the calculator contract (gbd.calc.validateSpec): the
%   inputs in four sections (gear and its load; depth asked for; hardness; carburizing and
%   grinding), the four panels, the coverage and fromDesign, gbd.calc.heat.designSets (every
%   gear of the meshes of a design). Every text comes from data/strings/heat.csv: the label of
%   input <id> is heat_in_<id>, its source heat_src_<id> followed, for a number, by a note on
%   the limits of the field (heat_src_range), both without the heat_ an id starts with; the
%   panels the numbered rows heat_howto_k, heat_sources_k, heat_formula_k and heat_scope_k; the
%   coverage heat_cov_k_item and heat_cov_k_reason.
%   The default is a planet of the T700 example in size (37 teeth, module 2 mm) at 1200 MPa. The
%   two depths are optional: empty, the app chooses them (gbd.prod.caseDesign).

gear = texts('heat_sec_gear');
depth = texts('heat_sec_depth');
hard = texts('heat_sec_hard');
furnace = texts('heat_sec_furnace');

% id, symbol, unit, type, choices, default, lo, hi, section
defs = {
    'heat_process', '',           '',    'choice', {'carburize', 'nitride'}, 'carburize', [], [], gear
    'heat_quality', '',           '',    'choice', {'ML', 'MQ', 'ME'}, 'MQ', [], [], gear
    'mn_mm',     'm_n',           'mm',  'number', {}, 2,    0.5,  40,   gear
    'san_mm',    's_{an}',        'mm',  'number', {}, 1.51, 0.05, 50,   gear
    'p0_MPa',    'p_0',           'MPa', 'number', {}, 1200, 100,  5000, gear
    'R_mm',      'R',             'mm',  'number', {}, 7,    0.5,  2000, gear
    'E_GPa',     'E',             'GPa', 'number', {}, 206,  50,   400,  gear
    'k_need',    'k',             '–',   'number', {}, 2,    1,    10,   depth
    'dlo_mm',    'd_{min}',       'mm',  'number', {}, [],   0.02, 10,   depth
    'dhi_mm',    'd_{max}',       'mm',  'number', {}, [],   0.02, 10,   depth
    'surf_HV',   'HV',            'HV',  'number', {}, 700,  200,  1300, hard
    'core_HRC',  'HRC_c',         'HRC', 'number', {}, 35,   20,   60,   hard
    'stock_mm',  'q',             'mm',  'number', {}, 0.15, 0,    1,    furnace
    'Tc_C',      'T',             '°C',  'number', {}, 927,  800,  1000, furnace
    'Cs_pct',    'C_s',           '%',   'number', {}, 0.80, 0.45, 1.4,  furnace
    'C0_pct',    'C_0',           '%',   'number', {}, 0.10, 0,    0.35, furnace
    };
range = texts('heat_src_range');
inputs = cell(1, size(defs, 1));
for k = 1:size(defs, 1)
    [id, symbol, unit, type, choices, default, lo, hi, section] = defs{k, :};
    name = regexprep(id, '^heat_', '');
    label = texts(['heat_in_' name]);
    source = texts(['heat_src_' name]);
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
    [panels.([field '_tr']), panels.([field '_en'])] = numbered(['heat_' name{1} '_']);
end

states = {'supported', 'partial', 'partial', 'unsupported', 'unsupported'};
coverage = cell(1, numel(states));
for k = 1:numel(states)
    item = texts(sprintf('heat_cov_%d_item', k));
    reason = {'', ''};
    if ~strcmp(states{k}, 'supported')
        reason = texts(sprintf('heat_cov_%d_reason', k));
    end
    coverage{k} = struct('item_tr', item{1}, 'item_en', item{2}, 'state', states{k}, ...
        'reason_tr', reason{1}, 'reason_en', reason{2});
end
coverage = [coverage{:}];

S = struct('inputs', inputs, 'panels', panels, 'coverage', coverage, ...
    'fromDesign', @gbd.calc.heat.designSets);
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
