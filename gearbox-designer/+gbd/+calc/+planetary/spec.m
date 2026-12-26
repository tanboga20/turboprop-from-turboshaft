function S = spec()
%SPEC The page definition of the planetary stage calculator.
%   S = gbd.calc.planetary.spec() follows the calculator contract (gbd.calc.validateSpec):
%   the inputs of a simple planetary stage (floating sun as input, N planets, fixed
%   ring, carrier as output) in five sections (teeth, load, material and life, planet
%   bearing, criteria), the four panels, the six coverage items and fromDesign,
%   gbd.calc.planetary.designSets (one input set per planetary stage of a design).
%   Every text comes from data/strings/planetary.csv: the label of input <id> is
%   planetary_in_<id>, its source planetary_src_<id> followed, for a number, by the
%   note on its range (planetary_src_range); the panels are the numbered rows
%   planetary_howto_k, planetary_sources_k, planetary_formula_k and planetary_scope_k,
%   the coverage items planetary_cov_k_item and planetary_cov_k_reason.
%   The defaults: a coaxial stage of 24/36/96 teeth with three planets that assembles,
%   module 3 mm, 40 mm wide, 500 N·m at 6000 rpm on the sun (sample values), spur
%   teeth on the basic rack of ISO 53:1998 profile A, and the design's factors, limits,
%   mission, planet bearing model and requirements (rgb_inputs); the load
%   sharing factor, the planet mass and the ring's tip diameter empty (the design's
%   table, the geometry, and a full addendum shortened just clear of the planet's root
%   fillet).

persistent kept                             % the same in the whole session
if isempty(kept)
    kept = contents();
end
S = kept;
end

function S = contents()
teeth = texts('planetary_sec_teeth');
loads = texts('planetary_sec_load');
mat = texts('planetary_sec_material');
brg = texts('planetary_sec_bearing');
crit = texts('planetary_sec_criteria');

% the design's mission (rgb_inputs.mission) in per cent: time and torque shares
mission = table([100 / 30; 2800 / 30; 100 / 30], [100; 50; 30], ...
    'VariableNames', {'share_pct', 'torque_pct'});
mission.Properties.VariableUnits = {'%', '%'};
mission = addprop(mission, {'label_tr', 'label_en'}, {'variable', 'variable'});
cols = {texts('planetary_col_share'), texts('planetary_col_torque')};
mission.Properties.CustomProperties.label_tr = {cols{1}{1}, cols{2}{1}};
mission.Properties.CustomProperties.label_en = {cols{1}{2}, cols{2}{2}};

% id, symbol, unit, type, default, lo, hi, section
defs = {
    'zs',          'z_s',               '–',      'number', 24,      6,     300,   teeth
    'zp',          'z_p',               '–',      'number', 36,      6,     300,   teeth
    'zr',          'z_r',               '–',      'number', 96,      6,     300,   teeth
    'Np',          'N',                 '–',      'number', 3,       2,     12,    teeth
    'm_mm',        'm',                 'mm',     'number', 3,       0.5,   30,    teeth
    'b_mm',        'b',                 'mm',     'number', 40,      1,     500,   teeth
    'alphan_deg',  '\alpha_n',          '°',      'number', 20,      14.5,  30,    teeth
    'dar_mm',      'd_{a,r}',           'mm',     'number', [],      1,     1e4,   teeth
    'Ts_Nm',       'T_s',               'N·m',    'number', 500,     0,     1e7,   loads
    'ns_rpm',      'n_s',               'rpm',    'number', 6000,    0,     1e5,   loads
    'Kgam',        'K_\gamma',          '–',      'number', [],      1,     2,     loads
    'Kst',         'K_{st}',            '–',      'number', 1.375,   1,     5,     loads
    'KA',          'K_A',               '–',      'number', 1.25,    1,     3,     loads
    'Kv',          'K_v',               '–',      'number', 1.1,     1,     3,     loads
    'KHb',         'K_{H\beta}',        '–',      'number', gbd.audit.limit('load_spread', 'N'), 1,     3,     loads
    'KHa',         'K_{H\alpha}',       '–',      'number', 1,       1,     3,     loads
    'mission',     't_{i}, T_{i}',      '%',      'table',  mission, [],    [],    loads
    'ZE',          'Z_E',               '√MPa',   'number', 189.8,   100,   300,   mat
    'sHlim_MPa',   '\sigma_{Hlim}',     'MPa',    'number', 1500,    200,   2000,  mat
    'sFlim_MPa',   '\sigma_{Flim}',     'MPa',    'number', 500,     100,   1000,  mat
    'ringHeat',    '',                  '',       'choice', 'nitride', [],   [],    mat
    'sHlimR_MPa',  '\sigma_{Hlim,r}',   'MPa',    'number', 1250,    200,   2000,  mat
    'sFlimR_MPa',  '\sigma_{Flim,r}',   'MPa',    'number', 420,     100,   1000,  mat
    'ZNT',         'Z_{NT}',            '–',      'number', [],      0.5,   3,     mat
    'YNT',         'Y_{NT}',            '–',      'number', [],      0.5,   3,     mat
    'ZNTst',       'Z_{NT,st}',         '–',      'number', 1.6,     0.5,   3,     mat
    'YNTst',       'Y_{NT,st}',         '–',      'number', 2.5,     0.5,   3,     mat
    'ZNTstR',      'Z_{NT,st,r}',       '–',      'number', 1.3,     0.5,   3,     mat
    'YNTstR',      'Y_{NT,st,r}',       '–',      'number', 1.6,     0.5,   3,     mat
    'YMp',         'Y_{M,p}',           '–',      'number', 0.7,     0.5,   1,     mat
    'ZLvR',        'Z_{LvR}',           '–',      'number', 0.95,    0.5,   1.2,   mat
    'fZCa',        'f_{ZCa}',           '–',      'number', 1,       1,     1.5,   mat
    'brgDw',       'D_w/D_{or}',        '–',      'number', 0.138,   0.05,  0.23,  brg
    'brgPitch',    'p_{w}/D_{w}',       '–',      'number', 1.2,     1,     2,     brg
    'brgLw',       'L_{w}/b',           '–',      'number', 0.8,     0.2,   1,     brg
    'rim',         'h_{rim}/m',         '–',      'number', 3,       1,     6,     brg
    'mplanet_kg',  'm_p',               'kg',     'number', [],      0,     1000,  brg
    'play_um',     'S_0',               'µm',     'number', [],      0,     100,   brg
    'case_tilt_mrad', '\psi_h',         'mrad',   'number', 0.1,     0,     1,     brg
    'Ec_MPa',      'E_c',               'MPa',    'number', 205000,  40000, 4e5,   brg
    'nuc',         '\nu_c',            '–',      'number', 0.29,    0.1,   0.45,  brg
    'T_brg_C',     'T_b',               '°C',     'number', 120,     40,    150,   brg
    'cleanliness', 'e_C',               '',       'choice', 'normal', [],   [],    brg
    'planet_steel', '',                 '',       'choice', 'catalogue', [], [],   brg
    'brg_steel_a', 'a_S',               '–',      'number', 1,       1,     20,    brg
    'SHmin',       'S_{H,min}',         '–',      'number', gbd.audit.limit('pitting', 'N'), 0.5,   5,     crit
    'SFmin',       'S_{F,min}',         '–',      'number', gbd.audit.limit('root_endless', 'N'), 0.5,   5,     crit
    'L10req_h',    'L_{10,req}',        'h',      'number', gbd.audit.limit('bearing_life', 'N'), 1,     1e6,   crit
    's0min',       's_{0,min}',         '–',      'number', gbd.audit.limit('bearing_static', 'L'), 0.5,   10,    crit
    'kos',         'k_{os}',            '–',      'number', 1.1,     1,     2,     crit
    'cmin',        'c_{min}',           '–',      'number', 1,       0,     5,     crit
    'gpostmin_mm', 'g_{post,min}',      'mm',     'number', 15,      0,     100,   crit
    'vmax_ms',     'v_{max}',           'm/s',    'number', gbd.audit.limit('pitch_line_spur', 'N'), 1,     400,   crit
    };
range = texts('planetary_src_range');
inputs = cell(1, size(defs, 1));
for k = 1:size(defs, 1)
    [id, symbol, unit, type, default, lo, hi, section] = defs{k, :};
    label = texts(['planetary_in_' id]);
    source = texts(['planetary_src_' id]);
    if strcmp(type, 'number')
        source = strcat(source, {' '}, range);
    end
    choices = {};
    if strcmp(id, 'cleanliness')            % the classes of the bearing page
        B = gbd.calc.bearing.spec();
        choices = B.inputs(strcmp({B.inputs.id}, id)).choices;
    elseif strcmp(id, 'planet_steel')
        choices = gbd.calc.bearing.steel();
    end
    if strcmp(id, 'ringHeat')
        choices = {'nitride', 'carburize'};
    end
    inputs{k} = struct('id', id, 'label_tr', label{1}, 'label_en', label{2}, 'symbol', symbol, ...
        'unit', unit, 'type', type, 'choices', {choices}, 'default', {default}, 'lo', lo, 'hi', hi, ...
        'section_tr', section{1}, 'section_en', section{2}, 'source_tr', source{1}, ...
        'source_en', source{2});
end
inputs = [inputs{:}];
% whole numbers (the tooth and planet counts): gbd.calc.shared.checkInputs rejects a fraction
[inputs.integer] = deal(false);
[inputs(ismember({inputs.id}, {'zs', 'zp', 'zr', 'Np'})).integer] = deal(true);

panels = struct();
for name = {'howto', 'sources', 'formula', 'scope'}
    field = name{1};
    if strcmp(field, 'formula')
        field = 'formulas';
    end
    [panels.([field '_tr']), panels.([field '_en'])] = numbered(['planetary_' name{1} '_']);
end

states = {'supported', 'partial', 'partial', 'supported', 'unsupported', 'unsupported'};
coverage = cell(1, numel(states));
for k = 1:numel(states)
    item = texts(sprintf('planetary_cov_%d_item', k));
    reason = {'', ''};
    if ~strcmp(states{k}, 'supported')
        reason = texts(sprintf('planetary_cov_%d_reason', k));
    end
    coverage{k} = struct('item_tr', item{1}, 'item_en', item{2}, 'state', states{k}, ...
        'reason_tr', reason{1}, 'reason_en', reason{2});
end
coverage = [coverage{:}];

S = struct('inputs', inputs, 'panels', panels, 'coverage', coverage, ...
    'fromDesign', @gbd.calc.planetary.designSets);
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
