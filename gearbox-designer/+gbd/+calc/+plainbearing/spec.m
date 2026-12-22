function S = spec()
%SPEC The page definition of the plain journal bearing calculator.
%   S = gbd.calc.plainbearing.spec() follows the calculator contract
%   (gbd.calc.validateSpec): the inputs in four sections (geometry; load and speed; oil
%   and feed; limits), the four panels, the five coverage items and fromDesign,
%   gbd.calc.plainbearing.designSets (the planet bearing of each planetary stage of a
%   design, a roller bearing tried as a plain one). Every text comes from data/strings/plainbearing.csv:
%   the label of input <id> is plainbearing_in_<id>, its source plainbearing_src_<id>
%   followed, for a number with a range, by the note on its range
%   (plainbearing_src_range); the columns of the viscosity table plainbearing_col_<name>;
%   the panels the numbered rows plainbearing_howto_k, plainbearing_sources_k,
%   plainbearing_formula_k and plainbearing_scope_k; the coverage items
%   plainbearing_cov_k_item and plainbearing_cov_k_reason.
%   The defaults: a 60 x 40 mm bearing of relative clearance 1.2 per mille, a tin bronze
%   bush on a steel shaft, 8 kN at 6000 rpm, force fed at 70 °C and 0.2 MPa through a
%   4 mm hole; Eastman Turbo Oil 2380 (its viscosity at 40, 60, 80, 100 and 120 °C:
%   rho nu, nu by the Walther relation through the data sheet's nu40 and nu100,
%   gbd.calc.shared.walther, and rho its density at 15 °C); a Cu-Pb lining; p_lim,
%   T_lim and h_lim empty (ISO 7902-3:2026, Tables 3 and 4; 1998, Table 1).

geo = texts('plainbearing_sec_geometry');
loads = texts('plainbearing_sec_load');
oil = texts('plainbearing_sec_oil');
lim = texts('plainbearing_sec_limits');

% the default oil: Eastman Turbo Oil 2380, technical data sheet
% (https://productcatalog.eastman.com/tds/ProdDatasheet.aspx?product=71097793&pn=turbo-oil-2380,
% read 2026-11-28): kinematic viscosity 24.2 mm²/s at 40 °C and 4.97 mm²/s at 100 °C
% (ASTM D445), density 0.9749 kg/L at 15 °C (ASTM D1298), its change with temperature
% neglected (the app's assumption)
NU40 = 24.2;
NU100 = 4.97;
RHO15 = 974.9;
T = [40; 60; 80; 100; 120];
cols = {'T_C', 'eta_Pas'};
eta = table(T, RHO15 * gbd.calc.shared.walther(NU40, NU100, T) * 1e-6, 'VariableNames', cols);
eta.Properties.VariableUnits = {'°C', 'Pa·s'};
eta = addprop(eta, {'label_tr', 'label_en'}, {'variable', 'variable'});
names = cellfun(@(c) texts(['plainbearing_col_' c]), cols, 'UniformOutput', false);
eta.Properties.CustomProperties.label_tr = cellfun(@(t) t{1}, names, 'UniformOutput', false);
eta.Properties.CustomProperties.label_en = cellfun(@(t) t{2}, names, 'UniformOutput', false);

materials = {'cu_pb', 'cu_sn', 'al_sn', 'al_zn', 'sn_alloy'};

Ten = gbd.calc.plainbearing.limits().T_en_C;

% id, symbol, unit, type, choices, default, lo, hi, section
defs = {
    'D_mm',        'D',             'mm',        'number', {}, 60,     5,     2000, geo
    'B_mm',        'B',             'mm',        'number', {}, 40,     5,     2000, geo
    'psi_pm',      '\psi',          '‰',         'number', {}, 1.2,    0.3,   5,    geo
    'alphaB',      '\alpha_B',      '1/K',       'number', {}, 1.8e-5, 0,     5e-5, geo
    'alphaJ',      '\alpha_J',      '1/K',       'number', {}, 1.1e-5, 0,     5e-5, geo
    'F_N',         'F',             'N',         'number', {}, 8000,   1,     1e7,  loads
    'nJ_rpm',      'n_J',           'rpm',       'number', {}, 6000,   0,     1e5,  loads
    'nB_rpm',      'n_B',           'rpm',       'number', {}, 0,      0,     1e5,  loads
    'nF_rpm',      'n_F',           'rpm',       'number', {}, 0,      0,     1e5,  loads
    'pb_feed',     'P_{th}',        '',          'choice', {'force_feed', 'convection'}, 'force_feed', [], [], oil
    'eta_table',   '\eta(T)',       '°C, Pa·s',  'table',  {}, eta,    [],    [],   oil
    'rhoc',        '\rho c_p',      'J/(m³·K)',  'number', {}, 1.8e6,  1e6,   3e6,  oil
    'Ten_C',       'T_{en}',        '°C',        'number', {}, Ten,    0,     150,  oil
    'pen_MPa',     'p_{en}',        'MPa',       'number', {}, 0.2,    0,     5,    oil
    'dL_mm',       'd_L',           'mm',        'number', {}, 4,      0.5,   500,  oil
    'A_m2',        'A',             'm²',        'number', {}, [],     1e-3,  100,  oil
    'kA',          'k_A',           'W/(m²·K)',  'number', {}, [],     1,     1000, oil
    'Tamb_C',      'T_{amb}',       '°C',        'number', {}, [],     -60,   100,  oil
    'pb_material', '',              '',          'choice', materials, 'cu_pb', [], [], lim
    'plim_MPa',    'p_{lim}',       'MPa',       'number', {}, [],     0.5,   50,   lim
    'Tlim_C',      'T_{lim}',       '°C',        'number', {}, [],     20,    200,  lim
    'hlim_um',     'h_{lim}',       'µm',        'number', {}, [],     1,     100,  lim
    };
range = texts('plainbearing_src_range');
inputs = cell(1, size(defs, 1));
for k = 1:size(defs, 1)
    [id, symbol, unit, type, choices, default, lo, hi, section] = defs{k, :};
    label = texts(['plainbearing_in_' id]);
    source = texts(['plainbearing_src_' id]);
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
    [panels.([field '_tr']), panels.([field '_en'])] = numbered(['plainbearing_' name{1} '_']);
end

states = {'supported', 'supported', 'partial', 'unsupported', 'unsupported'};
coverage = cell(1, numel(states));
for k = 1:numel(states)
    item = texts(sprintf('plainbearing_cov_%d_item', k));
    reason = {'', ''};
    if ~strcmp(states{k}, 'supported')
        reason = texts(sprintf('plainbearing_cov_%d_reason', k));
    end
    coverage{k} = struct('item_tr', item{1}, 'item_en', item{2}, 'state', states{k}, ...
        'reason_tr', reason{1}, 'reason_en', reason{2});
end
coverage = [coverage{:}];

S = struct('inputs', inputs, 'panels', panels, 'coverage', coverage, ...
    'fromDesign', @gbd.calc.plainbearing.designSets);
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
