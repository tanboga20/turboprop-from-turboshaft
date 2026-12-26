function S = spec()
%SPEC The page definition of the temperature and expansion tool.
%   S = gbd.calc.thermal.spec() follows the calculator contract (gbd.calc.validateSpec): the
%   inputs in seven sections (oil and surroundings; power; cold start; bearings and their seats;
%   materials (gbd.calc.thermal.metals); limits; the gearbox as six tables), the four panels, the coverage and fromDesign,
%   gbd.calc.thermal.designSets. gbd.calc.thermal.readTables says what the tables hold.
%   Every text comes from data/strings/thermal.csv: thermal_in_<id> the label of an input,
%   thermal_help_<id> what it is, thermal_src_<id> its source, followed for a number by the note
%   on its range (thermal_src_range), thermal_col_<name> the columns; the panels
%   thermal_howto_k, thermal_sources_k, thermal_formula_k and thermal_scope_k; the coverage
%   thermal_cov_k_item and thermal_cov_k_reason.
%   The defaults are a gearbox of one offset stage (data/thermal/example), a design of the app
%   for 200 kW with cooler oil, liners with a stop, class m5 under the rollers of the input shaft
%   and the ball bearing of the propeller shaft, class n5 under the ball bearing of the input shaft
%   (gbd.size.seatOf: with m5 its ring comes loose in the worst cold start), and a clearance class
%   that suits it, so that every check passes.

oil = say('thermal_sec_oil');
power = say('thermal_sec_power');
cold = say('thermal_sec_cold');
brg = say('thermal_sec_brg');
metal = say('thermal_sec_metal');
limit = say('thermal_sec_limit');
box = say('thermal_sec_box');
ex = example();

% id, symbol, unit, type, choices, default, lo, hi, section
defs = {
    'thermal_oil', '',             '',    'choice', {'mil23699', 'mil7808', 'dod85734'}, 'mil23699', [], [], oil
    'Tin_C',       'T_{in}',       '°C',  'number', {}, ex.Tin_C,  -40,  200, oil
    'flow_pct',    'q_V',          '%',   'number', {}, 100,       20,   400, oil
    'margin',      'k_p',          '–',   'number', {}, ex.margin, 1,    3,   oil
    'Tair_C',      'T_{air}',      '°C',  'number', {}, ex.Tair_C, -60,  150, oil
    'Teng_C',      'T_{eng}',      '°C',  'number', {}, [],        -60,  400, oil
    'top_pct',     'P_{TO}',       '%',   'number', {}, 100,       50,   300, power
    'cruise_pct',  'T_{cr}',       '%',   'number', {}, [],        5,    300, power
    'idleT_pct',   'T_{idle}',     '%',   'number', {}, 10,        1,    100, power
    'idlen_pct',   'n_{idle}',     '%',   'number', {}, 60,        10,   100, power
    'Tcold_C',     'T_{cold}',     '°C',  'number', {}, -40,       -60,  20,  cold
    'Tok_C',       'T_{ok}',       '°C',  'number', {}, 10.6,      -30,  80,  cold
    'twarm_min',   't_{w}',        'min', 'number', {}, 10,        1,    60,  cold
    'brg_class',   '',             '',    'choice', {'unknown', 'CN', 'C3', 'C4'}, 'C4', [], [], brg
    'liner_mm',    't_{l}',        'mm',  'number', {}, 10,        0,    30,  brg
    'liner_pm',    'i_{l}',        '‰',   'number', {}, 1.2,       0,    3,   brg
    'ring_held',   '',             '',    'choice', {'no', 'yes'}, 'yes', [], [], brg
    'room_mm',     's_{max}',      'mm',  'number', {}, 0.5,       0.05, 20,  brg
    'Tgear_C',     'T_{lim,1}',    '°C',  'number', {}, 200,       80,   600, limit
    'Tring_C',     'T_{lim,2}',    '°C',  'number', {}, 450,       80,   600, limit
    'Tbrg_C',      'T_{lim,3}',    '°C',  'number', {}, 150,       80,   600, limit
    'Tcase_C',     'T_{lim,4}',    '°C',  'number', {}, 150,       60,   400, limit
    'Toil_C',      'T_{lim,5}',    '°C',  'number', {}, [],        60,   300, limit
    'Tscuff_C',    'T_{S}',        '°C',  'number', {}, [],        80,   500, limit
    'Ra_um',       'Ra',           'µm',  'number', {}, 0.3,       0.05, 1.1, limit
    'tip_relief',  '',             '',    'choice', {'yes', 'no'}, 'yes', [], [], limit
    'Tref_C',      'T_{ref}',      '°C',  'number', {}, ex.Tref_C, -30,  200, box
    'nodes',       'C',            '',    'table',  {}, ex.nodes,    [], [], box
    'links',       'R',            '',    'table',  {}, ex.links,    [], [], box
    'oilways',     'w',            '',    'table',  {}, ex.oilways,  [], [], box
    'pairs',       'j_{bn}',       '',    'table',  {}, ex.pairs,    [], [], box
    'bearings',    'S',            '',    'table',  {}, ex.bearings, [], [], box
    'shafts',      'L',            '',    'table',  {}, ex.shafts,   [], [], box
    };
[~, metals] = gbd.calc.thermal.metals([]);
at = find(strcmp(defs(:, 1), 'Tgear_C'));
for k = 1:size(metals, 1)
    defs = [defs(1:at + k - 2, :); [metals(k, 1), {'', '', 'choice'}, metals(k, 2:3), {[], [], metal}]; defs(at + k - 1:end, :)];
end
range = say('thermal_src_range');
inputs = cell(1, size(defs, 1));
for k = 1:size(defs, 1)
    [id, symbol, unit, type, choices, default, lo, hi, section] = defs{k, :};
    label = say(['thermal_in_' id]);
    source = say(['thermal_src_' id]);
    if strcmp(type, 'number')
        source = strcat(source, {' '}, range);
    end
    inputs{k} = struct('id', id, 'label_tr', label{1}, 'label_en', label{2}, 'symbol', symbol, ...
        'unit', unit, 'type', type, 'choices', {choices}, 'default', {default}, 'lo', lo, 'hi', hi, ...
        'section_tr', section{1}, 'section_en', section{2}, 'source_tr', source{1}, 'source_en', source{2});
end
inputs = [inputs{:}];

panels = struct();
for name = {'howto', 'sources', 'formula', 'scope'}
    field = name{1};
    if strcmp(field, 'formula')
        field = 'formulas';
    end
    [panels.([field '_tr']), panels.([field '_en'])] = numbered(['thermal_' name{1} '_']);
end

states = {'supported', 'supported', 'supported', 'supported', 'partial', 'partial', 'partial', 'partial', 'unsupported', ...
    'unsupported', 'partial'};
coverage = cell(1, numel(states));
for k = 1:numel(states)
    item = say(sprintf('thermal_cov_%d_item', k));
    reason = {'', ''};
    if ~strcmp(states{k}, 'supported')
        reason = say(sprintf('thermal_cov_%d_reason', k));
    end
    coverage{k} = struct('item_tr', item{1}, 'item_en', item{2}, 'state', states{k}, 'reason_tr', reason{1}, ...
        'reason_en', reason{2});
end
S = struct('inputs', inputs, 'panels', panels, 'coverage', [coverage{:}], 'fromDesign', @gbd.calc.thermal.designSets);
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
