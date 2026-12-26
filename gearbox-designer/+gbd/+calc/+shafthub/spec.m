function S = spec()
%SPEC The page definition of the shaft-hub connections calculator.
%   S = gbd.calc.shafthub.spec() follows the calculator contract (gbd.calc.validateSpec):
%   the joint type (an involute spline, a parallel key or a press fit) and the torque,
%   then the inputs of each joint in its own section and the materials and criteria;
%   compute checks only the inputs of the chosen joint. The four panels, the eight
%   coverage items, and fromDesign, gbd.calc.shafthub.designSets (the places where the
%   shafts of a design pass their torque on).
%   Every text comes from data/strings/shafthub.csv: the label of input <id> is
%   shafthub_in_<id>, its source with the reason of its range shafthub_src_<id>; the
%   panels the numbered rows shafthub_howto_k, shafthub_sources_k, shafthub_formula_k and
%   shafthub_scope_k; the coverage items shafthub_cov_k_item and shafthub_cov_k_reason.
%   The defaults: 500 N·m on an m 2 x 20 spline 30 mm long; a key on a 40 mm shaft,
%   50 mm long, of a key steel of R_m 500 MPa (the ITU course note Mil-Gobek, p. 100);
%   a Ø50 H7/s6 press fit in a Ø100 hub, 40 mm long; steel of R_e 1080 MPa (the design's
%   shaft steel, AISI 4340); the allowed surface pressure of keys and splines 120 MPa
%   (Springer Handbook of Mechanical Engineering, 2nd ed. 2021, Table 15.35: steel hub,
%   one-way torque, light shocks). The coefficients K_phi 0.75, the smoothing
%   factor 0.4, the joining clearance 0.001 D_F and alpha_A 11e-6 1/K are those of
%   Springer Handbook of Mechanical Engineering, 2nd ed. (2021), 15.4; mu 0.14 is its
%   Table 15.39 (shrink fit, steel on steel).

persistent kept                             % the same in the whole session
if isempty(kept)
    kept = contents();
end
S = kept;
end

function S = contents()
joint = texts('shafthub_sec_joint');
spl = texts('shafthub_sec_spline');
key = texts('shafthub_sec_key');
press = texts('shafthub_sec_press');
mat = texts('shafthub_sec_material');

% id, symbol, unit, type, choices, default, lo, hi, section
defs = {
    'joint',       '',              '',      'choice', {'spline', 'key', 'press'}, 'spline', [], [], joint
    'T_Nm',        'T',             'N·m',   'number', {}, 500,     0,      1e7,   joint
    'm_mm',        'm',             'mm',    'number', {}, 2,       0.25,   10,    spl
    'z',           'z_s',           '–',     'number', {}, 20,      6,      100,   spl
    'Ls_mm',       'L',             'mm',    'number', {}, 30,      1,      1000,  spl
    'spline_root', '',              '',      'choice', {'flat', 'fillet'}, 'flat', [], [], spl
    'esv_mm',      'es_v',          'mm',    'number', {}, 0,       -0.5,   0.5,   spl
    'Kphi',        'K_{\phi}',      '–',     'number', {}, 0.75,    0.1,    1,     spl
    'dis_mm',      'd_i',           'mm',    'number', {}, 0,       0,      999,   spl
    'Dh_mm',       'D_{hub}',       'mm',    'number', {}, 0,       0,      2000,  spl
    'dk_mm',       'd',             'mm',    'number', {}, 40,      1,      1000,  key
    'lk_mm',       'l',             'mm',    'number', {}, 50,      1,      1000,  key
    'key_form',    '',              '',      'choice', {'A', 'B'}, 'A', [], [], key
    'Rmk_MPa',     'R_{m,k}',       'MPa',   'number', {}, 500,     100,    2000,  key
    'DF_mm',       'D_F',           'mm',    'number', {}, 50,      1,      1000,  press
    'DAa_mm',      'D_{Aa}',        'mm',    'number', {}, 100,     1,      2000,  press
    'DIi_mm',      'D_{Ii}',        'mm',    'number', {}, 0,       0,      999,   press
    'LF_mm',       'L_F',           'mm',    'number', {}, 40,      1,      1000,  press
    'fit_hole',    '',                '',      'choice', {'H6', 'H7', 'H8'}, 'H7', [], [], press
    'fit_shaft',   '',                '',      'choice', {'p6', 'r6', 's6', 't6', 'u6', 'x6'}, 's6', [], [], press
    'ES_um',       'ES',            'µm',    'number', {}, [],      -3000,  3000,  press
    'EI_um',       'EI',            'µm',    'number', {}, [],      -3000,  3000,  press
    'es_um',       'es',            'µm',    'number', {}, [],      -3000,  3000,  press
    'ei_um',       'ei',            'µm',    'number', {}, [],      -3000,  3000,  press
    'RzA_um',      'Rz_A',          'µm',    'number', {}, 4,       0,      100,   press
    'RzI_um',      'Rz_I',          'µm',    'number', {}, 4,       0,      100,   press
    'smooth',      's_{sm}',        '–',     'number', {}, 0.4,     0,      1,     press
    'clear_rel',   's_{clr}/D_F',   '–',     'number', {}, 0.001,   0,      0.01,  press
    'EA_MPa',      'E_A',           'MPa',   'number', {}, 205000,  1e4,    5e5,   mat
    'EI_MPa',      'E_I',           'MPa',   'number', {}, 205000,  1e4,    5e5,   mat
    'nuA',         '\nu_A',         '–',     'number', {}, 0.3,     0,      0.5,   mat
    'nuI',         '\nu_I',         '–',     'number', {}, 0.3,     0,      0.5,   mat
    'mu',          '\mu',           '–',     'number', {}, 0.14,    0.02,   1,     mat
    'alphaA',      '\alpha_A',      '1/K',   'number', {}, 11e-6,   1e-6,   3e-5,  mat
    'Re_MPa',      'R_e',           'MPa',   'number', {}, 1080,    100,    2000,  mat
    'Smin',        'S_{min}',       '–',     'number', {}, gbd.audit.limit('joint_yield', 'L'), 1,      5,     mat
    'pall_MPa',    'p_{all}',       'MPa',   'number', {}, 120,     1,      2000,  mat
    'sigt_MPa',    '\sigma_{t,all}', 'MPa', 'number', {}, 310,     1,      2000,  mat
    'Sslip',       'S_{slip}',      '–',     'number', {}, gbd.audit.limit('joint_slip', 'L'), 1,      5,     mat
    };
% the range of a number is the app's own, said after its source; not that of the module (the
% series of its standard) and of Poisson's ratio (what a material can have)
range = texts('shafthub_src_range');
sourced = {'m_mm', 'nuA', 'nuI'};
inputs = cell(1, size(defs, 1));
for k = 1:size(defs, 1)
    [id, symbol, unit, type, choices, default, lo, hi, section] = defs{k, :};
    label = texts(['shafthub_in_' id]);
    source = texts(['shafthub_src_' id]);
    if strcmp(type, 'number') && ~any(strcmp(id, sourced))
        source = strcat(source, {' '}, range);
    end
    inputs{k} = struct('id', id, 'label_tr', label{1}, 'label_en', label{2}, 'symbol', symbol, ...
        'unit', unit, 'type', type, 'choices', {choices}, 'default', {default}, 'lo', lo, 'hi', hi, ...
        'section_tr', section{1}, 'section_en', section{2}, 'source_tr', source{1}, ...
        'source_en', source{2});
end
inputs = [inputs{:}];
% whole numbers (the spline's tooth count): gbd.calc.shared.checkInputs rejects a fraction
[inputs.integer] = deal(false);
[inputs(ismember({inputs.id}, {'z'})).integer] = deal(true);

panels = struct();
for name = {'howto', 'sources', 'formula', 'scope'}
    field = name{1};
    if strcmp(field, 'formula')
        field = 'formulas';
    end
    [panels.([field '_tr']), panels.([field '_en'])] = numbered(['shafthub_' name{1} '_']);
end

states = {'supported', 'partial', 'partial', 'supported', 'unsupported', 'supported', ...
    'unsupported', 'supported'};
coverage = cell(1, numel(states));
for k = 1:numel(states)
    item = texts(sprintf('shafthub_cov_%d_item', k));
    reason = {'', ''};
    if ~strcmp(states{k}, 'supported')
        reason = texts(sprintf('shafthub_cov_%d_reason', k));
    end
    coverage{k} = struct('item_tr', item{1}, 'item_en', item{2}, 'state', states{k}, ...
        'reason_tr', reason{1}, 'reason_en', reason{2});
end
coverage = [coverage{:}];

S = struct('inputs', inputs, 'panels', panels, 'coverage', coverage, ...
    'fromDesign', @(res) gbd.calc.shafthub.designSets(res, 'all'));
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
