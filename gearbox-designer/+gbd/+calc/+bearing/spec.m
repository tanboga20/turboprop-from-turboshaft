function S = spec()
%SPEC The page definition of the rolling bearing calculator.
%   S = gbd.calc.bearing.spec() follows the calculator contract (gbd.calc.validateSpec):
%   the inputs in five sections (mode and type, the bearing of the check mode, load and
%   speed, requirements, oil and cleanliness), the four panels, the nine coverage items
%   and fromDesign, gbd.calc.bearing.designSets (one input set per main bearing of a
%   design). Every text comes from data/strings/bearing.csv: the label of input <id> is
%   bearing_in_<id>, its source bearing_src_<id> followed, for a number, by the note on
%   its range (bearing_src_range); the columns of the load spectrum bearing_col_<name>;
%   the panels the numbered rows bearing_howto_k, bearing_sources_k, bearing_formula_k
%   and bearing_scope_k, the coverage items bearing_cov_k_item and bearing_cov_k_reason.
%   The defaults: the selector for a deep groove ball bearing on a 40 mm shaft; in the
%   check mode the 6308 of the Koyo/JTEKT examples (C 50.9 kN, C0 24.0 kN, f0 13.2,
%   40 x 90 mm); one load step of 2000 N radial and 500 N axial at 800 rpm; the
%   design's requirements (12000 h, s0 2, overspeed 1.10, DN 2e6 mm·rpm); Eastman Turbo
%   Oil 2380 at 90 °C, normal cleanliness, 90 % reliability.

persistent kept                             % the same in the whole session
if isempty(kept)
    kept = contents();
end
S = kept;
end

function S = contents()
mode = texts('bearing_sec_mode');
brg = texts('bearing_sec_bearing');
loads = texts('bearing_sec_load');
req = texts('bearing_sec_req');
oil = texts('bearing_sec_oil');

cols = {'share_pct', 'Fr_N', 'Fa_N'};
spectrum = table(100, 2000, 500, 'VariableNames', cols);
spectrum.Properties.VariableUnits = {'%', 'N', 'N'};
spectrum = addprop(spectrum, {'label_tr', 'label_en'}, {'variable', 'variable'});
names = cellfun(@(c) texts(['bearing_col_' c]), cols, 'UniformOutput', false);
spectrum.Properties.CustomProperties.label_tr = cellfun(@(t) t{1}, names, 'UniformOutput', false);
spectrum.Properties.CustomProperties.label_en = cellfun(@(t) t{2}, names, 'UniformOutput', false);

types = {'deep_groove', 'cyl_roller', 'angular_40', 'four_point'};
reliability = {'r90', 'r95', 'r96', 'r97', 'r98', 'r99'};
classes = {'extreme', 'high', 'normal', 'slight', 'typical', 'severe', 'very_severe'};

% id, symbol, unit, type, choices, default, lo, hi, section
defs = {
    'brg_mode',      '',                       '',       'choice', {'select', 'check'}, 'select', [], [], mode
    'brg_type',      '',                       '',       'choice', types, 'deep_groove', [], [], mode
    'd_mm',          'd',                      'mm',     'number', {}, 40,     3,    1000, mode
    'C_N',           'C',                      'N',      'number', {}, 50900,  1,    1e7,  brg
    'C0_N',          'C_0',                    'N',      'number', {}, 24000,  1,    1e7,  brg
    'Cu_N',          'C_u',                    'N',      'number', {}, [],     0,    1e6,  brg
    'f0',            'f_0',                    '–',      'number', {}, 13.2,   5,    20,   brg
    'D_mm',          'D',                      'mm',     'number', {}, 90,     3,    1000, brg
    'nlim_rpm',      'n_{lim}',                'rpm',    'number', {}, [],     1,    1e6,  brg
    'load_spectrum', 't_j, F_{r,j}, F_{a,j}',  '%, N',   'table',  {}, spectrum, [], [], loads
    'n_rpm',         'n',                      'rpm',    'number', {}, 800,    1,    1e6,  loads
    'Fr0_N',         'F_{r0}',                 'N',      'number', {}, 2000,   0,    1e7,  loads
    'Fa0_N',         'F_{a0}',                 'N',      'number', {}, 500,    0,    1e7,  loads
    'kos',           'k_{os}',                 '–',      'number', {}, 1.10,   1,    2,    loads
    'shaft_tilt_mrad', '\psi_s',             'mrad',   'number', {}, [],     0,    5,    loads
    'case_tilt_mrad', '\psi_h',              'mrad',   'number', {}, [],     0,    5,    loads
    'gap_um',        'S',                      'µm',     'number', {}, [],     0,    500,  loads
    'L10req_h',      'L_{10,req}',             'h',      'number', {}, gbd.audit.limit('bearing_life', 'N'), 1,    1e6,  req
    's0min',         's_{0,min}',              '–',      'number', {}, gbd.audit.limit('bearing_static', 'L'), 0.5,  10,   req
    'reliability',   'a_1',                    '',       'choice', reliability, 'r90', [], [], req
    'DNmax',         'DN_{max}',               'mm·rpm', 'number', {}, gbd.audit.limit('bearing_dn', 'N'), 1e5,  1e7,  req
    'Dmax_mm',       'D_{max}',                'mm',     'number', {}, [],     1,    2000, req
    'Bmax_mm',       'B_{max}',                'mm',     'number', {}, [],     1,    2000, req
    'nu40_cSt',      '\nu_{40}',               'mm²/s',  'number', {}, 24.2,   1,    1000, oil
    'nu100_cSt',     '\nu_{100}',              'mm²/s',  'number', {}, 4.97,   1,    1000, oil
    'Top_C',         'T_{op}',                 '°C',     'number', {}, 90,     -40,  200,  oil
    'nuop_cSt',      '\nu',                    'mm²/s',  'number', {}, [],     1,    1000, oil
    'cleanliness',   'e_C',                    '',       'choice', classes, 'normal', [], [], oil
    'steel',         '',                       '',       'choice', {'normal', 'S1', 'M50'}, 'normal', [], [], oil
    'shaft_brg_steel',     '',                       '',       'choice', gbd.calc.bearing.steel(), 'catalogue', [], [], req
    'brg_steel_a',   'a_S',                    '–',      'number', {}, 1,      1,    20,   req
    };
range = texts('bearing_src_range');
inputs = cell(1, size(defs, 1));
for k = 1:size(defs, 1)
    [id, symbol, unit, type, choices, default, lo, hi, section] = defs{k, :};
    label = texts(['bearing_in_' id]);
    source = texts(['bearing_src_' id]);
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
    [panels.([field '_tr']), panels.([field '_en'])] = numbered(['bearing_' name{1} '_']);
end

states = {'supported', 'partial', 'supported', 'partial', 'unsupported', 'unsupported', ...
    'unsupported', 'partial', 'unsupported'};
coverage = cell(1, numel(states));
for k = 1:numel(states)
    item = texts(sprintf('bearing_cov_%d_item', k));
    reason = {'', ''};
    if ~strcmp(states{k}, 'supported')
        reason = texts(sprintf('bearing_cov_%d_reason', k));
    end
    coverage{k} = struct('item_tr', item{1}, 'item_en', item{2}, 'state', states{k}, ...
        'reason_tr', reason{1}, 'reason_en', reason{2});
end
coverage = [coverage{:}];

S = struct('inputs', inputs, 'panels', panels, 'coverage', coverage, ...
    'fromDesign', @(res) gbd.calc.bearing.designSets(res, 'all'), 'unfit', @gbd.calc.bearing.unfit);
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
