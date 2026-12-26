function S = spec()
%SPEC The page definition of the planet carrier tool (beams and finite elements).
%   S = gbd.calc.carrierfea.spec() follows the calculator contract (gbd.calc.validateSpec):
%   the inputs in five sections (stage; carrier; posts; load; mesh), the four panels, the
%   coverage items and fromDesign, gbd.calc.carrierfea.designSets (the carrier of each
%   planetary stage of a design). Every text comes from data/strings/carrierfea.csv: the
%   label of input <id> is carrierfea_in_<id>, its source carrierfea_src_<id> followed, for
%   an input with a range, by the note on its range (carrierfea_src_range); the panels the
%   numbered rows carrierfea_howto_k, carrierfea_sources_k, carrierfea_formula_k and
%   carrierfea_scope_k; the coverage items carrierfea_cov_k_item and carrierfea_cov_k_reason.
%   The defaults: the carrier of a gearbox of 895 kW at its rated torque, but with teeth 55 mm wide instead of 70, whose pin tilt a helix correction can cancel at every
%   load; the correction is that one. An empty post
%   size takes the room between the planets, an empty largest element the tool's own. The boss is empty for pins held
%   in both plates.

stage = texts('carrierfea_sec_stage');
carrier = texts('carrierfea_sec_carrier');
posts = texts('carrierfea_sec_posts');
flex = texts('carrierfea_sec_flex');
loads = texts('carrierfea_sec_load');
mesh = texts('carrierfea_sec_mesh');

% id, symbol, unit, default, lo, hi, section, whole number
defs = {
    'zs',         'z_{s}',          '–',   45,     6,     500,  stage,   true
    'zp',         'z_{p}',          '–',   37,     6,     500,  stage,   true
    'Np',         'N',              '–',   4,      3,     12,   stage,   true
    'm_mm',       'm',              'mm',  2,      0.3,   50,   stage,   false
    'alphan_deg', '\alpha_{n}',     '°',   20,     10,    35,   stage,   false
    'b_mm',       'b',              'mm',  55,     2,     1000, stage,   false
    'dpin_mm',    'd_{pin}',        'mm',  38,     2,     1000, carrier, false
    'dbore_mm',   'd_{i}',          'mm',  20,     1,     1000, carrier, false
    'tA_mm',      't_{A}',          'mm',  10,     1,     500,  carrier, false
    'tB_mm',      't_{B}',          'mm',  10,     1,     500,  carrier, false
    'gap_mm',     's',              'mm',  6,      0,     200,  carrier, false
    'Dc_mm',      'D_{c}',          'mm',  238,    5,     5000, carrier, false
    'dA_mm',      'd_{A}',          'mm',  100,    1,     4000, carrier, false
    'dB_mm',      'd_{B}',          'mm',  120,    1,     4000, carrier, false
    'post_w_mm',  'w_{p}',          'mm',  [],     0,     2000, posts,   false
    'post_t_mm',  't_{p}',          'mm',  [],     0,     2000, posts,   false
    'clear_mm',   'c',              'mm',  2,      0,     100,  posts,   false
    'dboss_mm',   'd_{boss}',       'mm',  [],     0,     1000, flex,    false
    'seat_mm',    'l_{seat}',       'mm',  [],     1,     1000, flex,    false
    'back_mrad',  '\theta_{p}',     'mrad', 0,     0,     100,  flex,    false
    'dHi_mm',     'd_{h1}',         'mm',  [],     1,     4000, flex,    false
    'dHo_mm',     'd_{h2}',         'mm',  [],     1,     4000, flex,    false
    'T_Nm',       'T',              'N·m', 5027,   0.1,   1e7,  loads,   false
    'Kgam',       'K_{\gamma}',     '–',   1.15,   1,     3,    loads,   false
    'KA',         'K_{A}',          '–',   1.25,   1,     5,    loads,   false
    'Kv',         'K_{v}',          '–',   1.1,    1,     5,    loads,   false
    'KHb',        'K_{H\beta}',     '–',   gbd.audit.limit('load_spread', 'N'), 1.01,  5,    loads,   false
    'corr_um',    'C_{H\beta}',     'µm',  21,     0,     2000, loads,   false
    'E_MPa',      'E',              'MPa', 205000, 40000, 4e5,  mesh,    false
    'nu',         '\nu',            '–',   0.29,   0.1,   0.45, mesh,    false
    'Hmax_mm',    'h_{max}',        'mm',  [],     0.5,   500,  mesh,    false
    };
range = texts('carrierfea_src_range');
inputs = cell(1, size(defs, 1));
for k = 1:size(defs, 1)
    [id, symbol, unit, default, lo, hi, section, whole] = defs{k, :};
    label = texts(['carrierfea_in_' id]);
    source = strcat(texts(['carrierfea_src_' id]), {' '}, range);
    inputs{k} = struct('id', id, 'label_tr', label{1}, 'label_en', label{2}, 'symbol', symbol, ...
        'unit', unit, 'type', 'number', 'choices', {{}}, 'default', default, 'lo', lo, 'hi', hi, ...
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
    [panels.([field '_tr']), panels.([field '_en'])] = numbered(['carrierfea_' name{1} '_']);
end

states = {'supported', 'supported', 'partial', 'partial', 'unsupported', 'unsupported'};
coverage = cell(1, numel(states));
for k = 1:numel(states)
    item = texts(sprintf('carrierfea_cov_%d_item', k));
    reason = {'', ''};
    if ~strcmp(states{k}, 'supported')
        reason = texts(sprintf('carrierfea_cov_%d_reason', k));
    end
    coverage{k} = struct('item_tr', item{1}, 'item_en', item{2}, 'state', states{k}, ...
        'reason_tr', reason{1}, 'reason_en', reason{2});
end

S = struct('inputs', inputs, 'panels', panels, 'coverage', [coverage{:}], ...
    'fromDesign', @gbd.calc.carrierfea.designSets);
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
