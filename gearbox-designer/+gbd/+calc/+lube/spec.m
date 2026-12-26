function S = spec()
%SPEC The page definition of the lubrication system calculator.
%   S = gbd.calc.lube.spec() follows the calculator contract (gbd.calc.validateSpec): the
%   inputs in six sections (oil and heat; jets; pumps; lines; housing and cooler; tank), the
%   four panels, the coverage and fromDesign, gbd.calc.lube.designSets (the heat items of
%   the design). Every text comes from data/strings/lube.csv: the label of input <id> is
%   lube_in_<id>, its source lube_src_<id> (the default, the sensible range and where they
%   come from) followed, for a number, by a note on the limits of the field
%   (lube_src_range); a table column lube_col_<name>; the panels the numbered rows
%   lube_howto_k, lube_sources_k, lube_formula_k and lube_scope_k; the coverage
%   lube_cov_k_item and lube_cov_k_reason.
%   The default is a sample gearbox of about 900 kW with one helical stage and a planetary
%   stage of four planets. The kinds of the heat table are 1 a mesh with jets on both sides,
%   2 a mesh with one jet, 3 a bearing, 4 a spline and 5 heat without a jet of its own. A
%   row whose count is 0 takes no part. Its columns have upper limits
%   (gbd.calc.shared.checkInputs), wide ones of the app; the kind is left to the row check
%   of compute (Inf).

persistent page                             % its texts and numbers stay the same
if isempty(page)
    page = described();
end
S = page;
end

function S = described()
oil = texts('lube_sec_oil');
jet = texts('lube_sec_jet');
pump = texts('lube_sec_pump');
line = texts('lube_sec_line');
cool = texts('lube_sec_cool');
tank = texts('lube_sec_tank');

heat = columns({'kind', 'heat_W', 'count', 'Qmin_Lmin'}, {'1–5', 'W', '–', 'L/min'}, [Inf, 1e6, 100, 500], [
    1, 3400, 1, 0
    1, 3800, 4, 0
    3, 600,  4, 0
    3, 1500, 3, 0
    3, 600,  3, 0
    3, 700,  3, 0]);

% id, symbol, unit, type, choices, default, lo, hi, section
defs = {
    'lube_oil',   '',                   '',           'choice', {'mil23699', 'mil7808', 'dod85734'}, 'mil23699', [], [], oil
    'Tin_C',      'T_{in}',             '°C',         'number', {}, 100,    20,    180,   oil
    'dT_K',       '\Delta T',           'K',          'number', {}, 30,     1,     100,   oil
    'lube_heat',  'P_{k}, n_{k}, Q_{min}', 'W, L/min',   'table',  {}, heat,   [],    [],    oil
    'dpjet_kPa',  '\Delta p_{jet}',     'kPa',        'number', {}, 400,    50,    5000,  jet
    'Cd_jet',     'C_d',                '–',          'number', {}, 0.7,    0.4,   1,     jet
    'dmin_mm',    'd_{min}',            'mm',         'number', {}, 0.6,    0.2,   5,     jet
    'dmax_mm',    'd_{max}',            'mm',         'number', {}, 2,      0.2,   10,    jet
    'into_pct',   's_{in}',             '%',          'number', {}, 30,     0,     100,   jet
    'Qbrg_Lmin',  'Q_{brg}',            'L/min',      'number', {}, 0.2,    0,     50,    jet
    'Qspl_Lmin',  'Q_{spl}',            'L/min',      'number', {}, 0.15,   0,     50,    jet
    'Qext_Lmin',  'Q_{ext}',            'L/min',      'number', {}, 0,      0,     500,   pump
    'leak_pct',   's_{leak}',           '%',          'number', {}, 10,     0,     100,   pump
    'margin',     'k_p',                '–',          'number', {}, 1.3,    1,     5,     pump
    'npump_rpm',  'n_p',                'rpm',        'number', {}, 6000,   100,   30000, pump
    'dpcomp_kPa', '\Delta p_{comp}',    'kPa',        'number', {}, 150,    0,     5000,  pump
    'eta_v',      '\eta_v',             '–',          'number', {}, 0.85,   0.05,  1,     pump
    'eta_hm',     '\eta_{hm}',          '–',          'number', {}, 0.3,    0.05,  1,     pump
    'kscav',      'k_s',                '–',          'number', {}, 2.5,    1,     10,    pump
    'dpscav_kPa', '\Delta p_{sc}',         'kPa',        'number', {}, 220,    0,     2000,  pump
    'eta_scav',   '\eta_s',             '–',          'number', {}, 0.2,    0.05,  1,     pump
    'ds_mm',      'd_s',                'mm',         'number', {}, 18,     1,     300,   line
    'Ls_m',       'L_s',                'm',          'number', {}, 1,      0,     100,   line
    'dp_mm',      'd_p',                'mm',         'number', {}, 8,      1,     300,   line
    'Lp_m',       'L_p',                'm',          'number', {}, 3,      0,     100,   line
    'dr_mm',      'd_r',                'mm',         'number', {}, 12,     1,     300,   line
    'Lr_m',       'L_r',                'm',          'number', {}, 3,      0,     100,   line
    'rough_mm',   '\epsilon',           'mm',         'number', {}, 0.0015, 0,     0.5,   line
    'Ahouse_m2',  'A',                  'm²',         'number', {}, 0,      0,     50,    cool
    'khouse',     'k',                  'W/(m²·K)',   'number', {}, 12,     0,     200,   cool
    'Tair_C',     'T_{air}',            '°C',         'number', {}, 53,     -60,   70,    cool
    'mair_kgs',   'm_{air}',            'kg/s',       'number', {}, 0.7,    0.001, 100,   cool
    'tdwell_s',   't_{dw}',             's',          'number', {}, 5,      0,     600,   tank
    'Vheld_L',    'V_h',                'L',          'number', {}, 2,      0,     200,   tank
    'qcons_Lh',   'q_c',                'L/h',        'number', {}, 0.02,   0,     20,    tank
    'tflight_h',  't_f',                'h',          'number', {}, 10,     0,     100,   tank
    'Vres_L',     'V_{res}',            'L',          'number', {}, 0.8,    0,     200,   tank
    'exp_pct',    's_{exp}',            '%',          'number', {}, 10,     0,     80,    tank
    };
range = texts('lube_src_range');
inputs = cell(1, size(defs, 1));
for k = 1:size(defs, 1)
    [id, symbol, unit, type, choices, default, lo, hi, section] = defs{k, :};
    name = regexprep(id, '^lube_', '');
    label = texts(['lube_in_' name]);
    source = texts(['lube_src_' name]);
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
    [panels.([field '_tr']), panels.([field '_en'])] = numbered(['lube_' name{1} '_']);
end

states = {'supported', 'partial', 'partial', 'partial', 'partial', 'unsupported', 'unsupported', 'unsupported'};
coverage = cell(1, numel(states));
for k = 1:numel(states)
    item = texts(sprintf('lube_cov_%d_item', k));
    reason = {'', ''};
    if ~strcmp(states{k}, 'supported')
        reason = texts(sprintf('lube_cov_%d_reason', k));
    end
    coverage{k} = struct('item_tr', item{1}, 'item_en', item{2}, 'state', states{k}, ...
        'reason_tr', reason{1}, 'reason_en', reason{2});
end
coverage = [coverage{:}];

S = struct('inputs', inputs, 'panels', panels, 'coverage', coverage, ...
    'fromDesign', @(res) gbd.calc.lube.designSets(res, 'all'));
end

function t = columns(names, units, hi, values)
% A table input with the headings lube_col_<name> in both languages and the upper
% limit hi of each column.
t = array2table(values, 'VariableNames', names);
t.Properties.VariableUnits = units;
t = addprop(t, {'label_tr', 'label_en', 'hi'}, {'variable', 'variable', 'variable'});
t.Properties.CustomProperties.hi = hi;
heads = cellfun(@(c) texts(['lube_col_' c]), names, 'UniformOutput', false);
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
