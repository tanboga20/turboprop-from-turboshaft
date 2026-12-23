function S = spec()
%SPEC The page definition of the torsional dynamics tool.
%   S = gbd.calc.torsion.spec() follows the calculator contract (gbd.calc.validateSpec): the
%   inputs in six sections (operating point; propeller and its shaft; sudden stop and
%   torque step; the second method; whose turbine; the drive train), the four panels, the coverage and
%   fromDesign, gbd.calc.torsion.designSets (the whole drive train of a design).
%   The drive train is two tables, rotors and links (gbd.calc.torsion.readChain); blank
%   rows are for rotors of the user's own. Every text comes from data/strings/torsion.csv:
%   torsion_in_<id> the label of an input, torsion_src_<id> its source, followed for a
%   number by the note on its range (torsion_src_range), torsion_col_<name> the columns,
%   torsion_part_, torsion_link_ and torsion_kind_<value> the words of the tables; the
%   panels torsion_howto_k, torsion_sources_k, torsion_formula_k and torsion_scope_k; the
%   coverage torsion_cov_k_item and torsion_cov_k_reason.
%   The defaults are the drive train of the earlier project for the T700 with its
%   generator branch (turboprop-from-turboshaft, calc/torsion), its four planets as one
%   rotor, the values to five digits.

point = texts('torsion_sec_point');
prop = texts('torsion_sec_prop');
events = texts('torsion_sec_events');
second = texts('torsion_sec_second');
engine = texts('torsion_sec_engine');
train = texts('torsion_sec_train');

rotors = chainTable('rotors', {
    'turbine',        0.084
    'coupling_front', 0.0006
    'coupling',       0.0006
    'pinion',         0.00070831
    'gear',           0.050423
    'accessory_gear', 0.00069138
    'generator',      0.012
    'sun',            0.0026546
    'planets',        0.004872
    'carrier',        0.091037
    'propeller',      15}, 12);
links = chainTable('links', {
    'turbine_stub',   'shaft',    1,  2,  0,  3.379e5,  0,      0,      0
    'floating_shaft', 'shaft',    2,  3,  0,  45719,    0,      0,      0
    'coupling_shaft', 'shaft',    3,  4,  0,  1.4651e5, 0,      0,      0
    'mesh1',          'external', 4,  5,  0,  1.04e9,   30.032, 106.57, 31
    'mesh_accessory', 'external', 5,  6,  0,  2e8,      106.57, 55.221, 110
    'quill_shaft',    'shaft',    6,  7,  0,  3491.6,   0,      0,      0
    'mid_shaft',      'shaft',    5,  8,  0,  1.8571e5, 0,      0,      0
    'sun_mesh',       'sun',      8,  9,  10, 4.8e9,    42.286, 34.769, 45
    'ring_mesh',      'ring',     9,  0,  10, 4.8e9,    34.769, 111.82, 37
    'prop_shaft',     'shaft',    10, 11, 0,  1.3737e6, 0,      0,      0}, 12);

% id, symbol, unit, type, choices, default, lo, hi, section
defs = {
    'n1_rpm',     'n_{1}',         'rpm', 'number', {}, 22000, 100,   2e5,  point
    'T1_Nm',      'T_{1}',         'N·m', 'number', {}, 388.5, 0.1,   1e6,  point
    'nlo_pct',    'n_{lo}',        '%',   'number', {}, 90,    10,    150,  point
    'nhi_pct',    'n_{hi}',        '%',   'number', {}, 101,   10,    150,  point
    'margin_pct', 'p_{min}',       '%',   'number', {}, 10,    0,     100,  point
    'blades',     'n_{B}',         '–',   'number', {}, 5,     2,     12,   prop
    'prop_pct',   'p_{P}',         '%',   'number', {}, 7.5,   0,     50,   prop
    'gear_pct',   'p_{G}',         '%',   'number', {}, 1,     0,     20,   prop
    'dop_mm',     'd_{o}',         'mm',  'number', {}, 120,   5,     1000, prop
    'dip_mm',     'd_{i}',         'mm',  'number', {}, 100,   0,     990,  prop
    'Rey_MPa',    'R_{e}',         'MPa', 'number', {}, 1100,  100,   3000, prop
    'tstop_s',    't_{stop}',      's',   'number', {}, 0.22,  0.005, 60,   events
    'kstep',      'K_{step}',      '–',   'number', {}, 1.375, 1,     5,    events
    'tramp_s',    't_{r}',         's',   'number', {}, 0.1,   0,     60,   events
    'Kover',      'K_{tr}',        '–',   'number', {}, 1.375, 1,     5,    events
    'zeta',       '\zeta',         '–',   'number', {}, 0.02,  0,     0.3,  events
    'compare',    '',              '',    'choice', {'none', 'simscape'}, 'none', [], [], second
    'backlash_mm', 'j_{bn}',       'mm',  'number', {}, 0.1,   0,     2,    second
    'torsion_engine', '',          '',    'choice', {'t700', 'own'}, 't700', [], [], engine
    'rotors',     'J',             '',    'table',  {}, rotors, [],  [],    train
    'links',      'k',             '',    'table',  {}, links, [],   [],    train
    };
range = texts('torsion_src_range');
inputs = cell(1, size(defs, 1));
for k = 1:size(defs, 1)
    [id, symbol, unit, type, choices, default, lo, hi, section] = defs{k, :};
    label = texts(['torsion_in_' id]);
    source = texts(['torsion_src_' id]);
    if strcmp(type, 'number')
        source = strcat(source, {' '}, range);
    end
    inputs{k} = struct('id', id, 'label_tr', label{1}, 'label_en', label{2}, 'symbol', symbol, ...
        'unit', unit, 'type', type, 'choices', {choices}, 'default', {default}, 'lo', lo, 'hi', hi, ...
        'section_tr', section{1}, 'section_en', section{2}, 'source_tr', source{1}, ...
        'source_en', source{2});
end
inputs = [inputs{:}];
[inputs.integer] = deal(false);
inputs(strcmp({inputs.id}, 'blades')).integer = true;

panels = struct();
for name = {'howto', 'sources', 'formula', 'scope'}
    field = name{1};
    if strcmp(field, 'formula')
        field = 'formulas';
    end
    [panels.([field '_tr']), panels.([field '_en'])] = numbered(['torsion_' name{1} '_']);
end

states = {'supported', 'supported', 'supported', 'partial', 'partial', 'partial', 'unsupported'};
coverage = cell(1, numel(states));
for k = 1:numel(states)
    item = texts(sprintf('torsion_cov_%d_item', k));
    reason = {'', ''};
    if ~strcmp(states{k}, 'supported')
        reason = texts(sprintf('torsion_cov_%d_reason', k));
    end
    coverage{k} = struct('item_tr', item{1}, 'item_en', item{2}, 'state', states{k}, ...
        'reason_tr', reason{1}, 'reason_en', reason{2});
end
coverage = [coverage{:}];

S = struct('inputs', inputs, 'panels', panels, 'coverage', coverage, ...
    'fromDesign', @gbd.calc.torsion.designSets);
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
