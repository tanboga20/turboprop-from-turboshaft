function S = spec()
%SPEC The page definition of the propeller blade calculator.
%   S = gbd.calc.blade.spec() follows the calculator contract (gbd.calc.validateSpec): the
%   inputs in six sections (the blade; take-off; climb; cruise; loiter; the aircraft), the four
%   panels, the coverage and fromDesign, gbd.calc.blade.designSets. Every text comes from
%   data/strings/blade.csv: blade_in_<id> the label of an input, blade_src_<id> its source,
%   followed for a number by the note on its range (blade_src_range), blade_help_<id> what it
%   is, the panels blade_howto_k, blade_sources_k, blade_formula_k and blade_scope_k, the
%   coverage blade_cov_k_item and blade_cov_k_reason.
%   The default is the T700 example. Climb and loiter are left out while their speed is empty,
%   and the thrust the aircraft needs is judged only with its mass and its lift over drag.

blade = texts('blade_sec_blade');
start = texts('blade_sec_takeoff');
climb = texts('blade_sec_climb');
cruise = texts('blade_sec_cruise');
loiter = texts('blade_sec_loiter');
craft = texts('blade_sec_craft');
materials = cellstr(gbd.blade.data().materials.id)';

% id, symbol, unit, type, choices, default, lo, hi, section, whole
defs = {
    'bl_way',      '',            '',     'choice', {'own', 'clark', 'high'}, 'own', [], [], blade, false
    'bl_use',      '',            '',     'choice', {'cruise', 'climb', 'loiter', 'mixed'}, 'cruise', [], [], blade, false
    'bl_blades',   'B',           '–',    'number', {}, 5,    2,    8,     blade, true
    'bl_D_m',      'D',           'm',    'number', {}, 2.67, 0.5,  6.5,   blade, false
    'bl_n_rpm',    'n_{p}',       'rpm',  'number', {}, 1700, 300,  8000,  blade, false
    'bl_family',   '',            '',     'choice', {'naca16', 'clarky'}, 'naca16', [], [], blade, false
    'bl_material', '',            '',     'choice', materials, 'aluminium', [], [], blade, false
    'bl_lift',     'c_{l}',       '–',    'number', {}, [],   0.2,  0.8,   blade, false
    'bl_M_max',    'M_{tip,max}', '–',    'number', {}, 0.85, 0.5,  1,     blade, false
    'bl_to_V',     'V_{1}',       'km/h', 'number', {}, 100,  40,   400,   start, false
    'bl_to_h',     'h_{1}',       'm',    'number', {}, 0,    0,    4500,  start, false
    'bl_to_P',     'P_{1}',       'kW',   'number', {}, 895,  5,    12000, start, false
    'bl_up_V',     'V_{2}',       'km/h', 'number', {}, [],   50,   950,   climb, false
    'bl_up_h',     'h_{2}',       'm',    'number', {}, 0,    0,    11000, climb, false
    'bl_up_P',     'P_{2}',       'kW',   'number', {}, 895,  5,    12000, climb, false
    'bl_up_t',     't_{2}',       '%',    'number', {}, 20,   0,    100,   climb, false
    'bl_cr_V',     'V_{3}',       'km/h', 'number', {}, 450,  50,   950,   cruise, false
    'bl_cr_h',     'h_{3}',       'm',    'number', {}, 6000, 0,    11000, cruise, false
    'bl_cr_P',     'P_{3}',       'kW',   'number', {}, 447.5, 5,   12000, cruise, false
    'bl_cr_n',     'n_{3}/n_{p}', '%',    'number', {}, 100,  50,   100,   cruise, false
    'bl_cr_t',     't_{3}',       '%',    'number', {}, 80,   0,    100,   cruise, false
    'bl_lo_V',     'V_{4}',       'km/h', 'number', {}, [],   50,   950,   loiter, false
    'bl_lo_h',     'h_{4}',       'm',    'number', {}, 0,    0,    11000, loiter, false
    'bl_lo_P',     'P_{4}',       'kW',   'number', {}, [],   5,    12000, loiter, false
    'bl_lo_t',     't_{4}',       '%',    'number', {}, 0,    0,    100,   loiter, false
    'bl_m_kg',     'm',           'kg',   'number', {}, 5000, 100,  250000, craft, false
    'bl_LD',       'L/D',         '–',    'number', {}, [],   3,    40,    craft, false
    'bl_span_m',   'b',           'm',    'number', {}, [],   2,    100,   craft, false
    'bl_engines',  'N',           '–',    'number', {}, 1,    1,    8,     craft, true
    'bl_climb_ms', 'w',           'm/s',  'number', {}, [],   0,    40,    craft, false
    };
range = texts('blade_src_range');
inputs = cell(1, size(defs, 1));
for k = 1:size(defs, 1)
    [id, symbol, unit, type, choices, default, lo, hi, section, whole] = defs{k, :};
    label = texts(['blade_in_' id]);
    source = texts(['blade_src_' id]);
    if strcmp(type, 'number')
        source = strcat(source, {' '}, range);
    end
    inputs{k} = struct('id', id, 'label_tr', label{1}, 'label_en', label{2}, 'symbol', symbol, ...
        'unit', unit, 'type', type, 'choices', {choices}, 'default', {default}, 'lo', lo, 'hi', hi, ...
        'section_tr', section{1}, 'section_en', section{2}, 'source_tr', source{1}, ...
        'source_en', source{2}, 'integer', whole);
end
inputs = [inputs{:}];

panels = struct();
for name = {'howto', 'sources', 'formula', 'scope'}
    field = name{1};
    if strcmp(field, 'formula')
        field = 'formulas';
    end
    [panels.([field '_tr']), panels.([field '_en'])] = numbered(['blade_' name{1} '_']);
end

states = {'supported', 'partial', 'partial', 'partial', 'partial', 'unsupported', 'unsupported', 'unsupported'};
coverage = cell(1, numel(states));
for k = 1:numel(states)
    item = texts(sprintf('blade_cov_%d_item', k));
    reason = {'', ''};
    if ~strcmp(states{k}, 'supported')
        reason = texts(sprintf('blade_cov_%d_reason', k));
    end
    coverage{k} = struct('item_tr', item{1}, 'item_en', item{2}, 'state', states{k}, ...
        'reason_tr', reason{1}, 'reason_en', reason{2});
end
coverage = [coverage{:}];

S = struct('inputs', inputs, 'panels', panels, 'coverage', coverage, ...
    'fromDesign', @gbd.calc.blade.designSets);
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
