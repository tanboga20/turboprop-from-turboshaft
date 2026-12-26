function S = spec()
%SPEC The page definition of the special cases of an aircraft gearbox.
%   S = gbd.calc.special.spec() follows the calculator contract (gbd.calc.validateSpec): the
%   inputs in seven sections (propeller control fault; overtorque; overspeed; without oil; safety
%   factors; the parts, six tables; the thermal network, five tables), the four panels, the
%   coverage and fromDesign, gbd.calc.special.designSets. gbd.calc.special.readParts and
%   gbd.calc.thermal.readTables say what the tables hold.
%   Every text comes from data/strings/special.csv: special_in_<id> the label of an input,
%   special_help_<id> what it is, special_src_<id> its source, followed for a number by the note
%   on its range (special_src_range), special_col_<name> the columns; the panels special_howto_k,
%   special_sources_k, special_formula_k and special_scope_k; the coverage special_cov_k_item and
%   special_cov_k_reason.
%   The defaults are a gearbox of one planetary stage (data/special/example), a design of the app.
%   nover_pct and need_min have no default of their own meaning: they are the limit of the engine
%   maker and the wish of the user. Without them there is no verdict on overspeed and on running
%   without oil, but the page still says from which speed on a part yields and for how many
%   minutes the gearbox runs.

fault = say('special_sec_fault');
over = say('special_sec_over');
speed = say('special_sec_speed');
dry = say('special_sec_dry');
limit = say('special_sec_limit');
parts = say('special_sec_parts');
heat = say('special_sec_heat');
ex = example();

% id, symbol, unit, type, choices, default, lo, hi, section
defs = {
    'kprop',      'k_{prop}',    '–',    'number', {}, 2,            1,    5,    fault
    'kult',       'k_u',         '–',    'number', {}, gbd.audit.limit('ultimate_load', 'U'), 1,    3,    fault
    'kover',      'k_{over}',    '–',    'number', {}, ex.kover,     1,    3,    over
    'tover_min',  't_{over}',    'min',  'number', {}, 15,           0.1,  600,  over
    'Thot_C',     'T_{in}',      '°C',   'number', {}, ex.Thot_C,    -40,  180,  over
    'Tscuff_C',   'T_{S}',       '°C',   'number', {}, [],           80,   500,  over
    'nover_pct',  'n_{over}',    '%',    'number', {}, [],           100,  300,  speed
    'dry_pct',    'T_{dry}',     '%',    'number', {}, 50,           1,    200,  dry
    'need_min',   't_{need}',    'min',  'number', {}, [],           0,    240,  dry
    'special_oil', '',           '',     'choice', {'mil23699', 'mil7808', 'dod85734'}, 'mil23699', [], [], dry
    'Tin_C',      'T_{feed}',    '°C',   'number', {}, ex.Tin_C,     -40,  200,  dry
    'Tair_C',     'T_{air}',     '°C',   'number', {}, ex.Tair_C,    -60,  150,  dry
    'tooth_steel', '',           '',     'choice', {'p53', 'c9310'}, 'p53', [], [], dry
    'gear_HRC',   'H_{1}',       'HRC',  'number', {}, 60,           50,   68,   dry
    'brg_steel',  '',            '',     'choice', {'s52100', 'm50'}, 's52100', [], [], dry
    'brg_HRC',    'H_{2}',       'HRC',  'number', {}, 62,           58.5, 68,   dry
    'brg_class',  '',            '',     'choice', {'unknown', 'CN', 'C3', 'C4'}, 'C4', [], [], dry
    'liner_mm',   't_{l}',       'mm',   'number', {}, ex.liner_mm,  0,    30,   dry
    'liner_pm',   'i_{l}',       '‰',    'number', {}, 1.2,          0,    3,    dry
    'SHmin',      'S_{H,min}',   '–',    'number', {}, gbd.audit.limit('pitting', 'N'), 0.5,  5,    limit
    'SFmin',      'S_{F,min}',   '–',    'number', {}, gbd.audit.limit('root_endless', 'N'), 0.5,  5,    limit
    's0min',      's_{0,min}',   '–',    'number', {}, gbd.audit.limit('bearing_static', 'L'), 0.5,  10,   limit
    'teeth',      'S_{H}, S_{F}',   '',     'table',  {}, ex.teeth,     [],   [],   parts
    'shafting',   'T, M, F',     '',     'table',  {}, ex.shafting,  [],   [],   parts
    'carriers',   'N, a',        '',     'table',  {}, ex.carriers,  [],   [],   parts
    'rotors',     'r_{o}, n',     '',     'table',  {}, ex.rotors,    [],   [],   parts
    'rollers',    'C_{0}, P_{0}',   '',     'table',  {}, ex.rollers,   [],   [],   parts
    'joints',     'A_{s}, D_{t}',   '',     'table',  {}, ex.joints,    [],   [],   parts
    'Tref_C',     'T_{ref}',     '°C',   'number', {}, ex.Tref_C,    -30,  200,  heat
    'top_pct',    'P_{TO}',      '%',    'number', {}, 100,          50,   300,  heat
    'nodes',      'C',           '',     'table',  {}, ex.nodes,     [],   [],   heat
    'links',      'R',           '',     'table',  {}, ex.links,     [],   [],   heat
    'oilways',    'w',           '',     'table',  {}, ex.oilways,   [],   [],   heat
    'pairs',      'j_{bn}',      '',     'table',  {}, ex.pairs,     [],   [],   heat
    'bearings',   'S',           '',     'table',  {}, ex.bearings,  [],   [],   heat
    };
[~, metals] = gbd.calc.thermal.metals([]);
at = find(strcmp(defs(:, 1), 'SHmin'));
for k = 1:size(metals, 1)
    defs = [defs(1:at + k - 2, :); [metals(k, 1), {'', '', 'choice'}, metals(k, 2:3), {[], [], dry}]; defs(at + k - 1:end, :)];
end
range = say('special_src_range');
inputs = cell(1, size(defs, 1));
for k = 1:size(defs, 1)
    [id, symbol, unit, type, choices, default, lo, hi, section] = defs{k, :};
    label = say(['special_in_' id]);
    source = say(['special_src_' id]);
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
    [panels.([field '_tr']), panels.([field '_en'])] = numbered(['special_' name{1} '_']);
end

states = {'supported', 'supported', 'supported', 'supported', 'partial', 'partial', 'partial', 'unsupported', 'unsupported'};
coverage = cell(1, numel(states));
for k = 1:numel(states)
    item = say(sprintf('special_cov_%d_item', k));
    reason = {'', ''};
    if ~strcmp(states{k}, 'supported')
        reason = say(sprintf('special_cov_%d_reason', k));
    end
    coverage{k} = struct('item_tr', item{1}, 'item_en', item{2}, 'state', states{k}, 'reason_tr', reason{1}, ...
        'reason_en', reason{2});
end
S = struct('inputs', inputs, 'panels', panels, 'coverage', [coverage{:}], 'fromDesign', @gbd.calc.special.designSets);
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
