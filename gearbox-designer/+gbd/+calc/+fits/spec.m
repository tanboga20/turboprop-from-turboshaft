function S = spec()
%SPEC The page definition of the ISO fits calculator.
%   S = gbd.calc.fits.spec() follows the calculator contract (gbd.calc.validateSpec): the
%   joint (two ISO 286 classes, a bearing's inner ring on a shaft, or its outer ring in a
%   housing) with its diameter and classes, the bearing and its load, the temperatures and
%   the materials; the four panels, the coverage items and fromDesign,
%   gbd.calc.fits.designSets. Every text comes from data/strings/fits.csv: the label of
%   input <id> is fits_in_<id>, its source fits_src_<id>; the panels the numbered rows
%   fits_howto_k, fits_sources_k, fits_formula_k and fits_scope_k; the coverage items
%   fits_cov_k_item and fits_cov_k_reason.
%   The defaults: Ø50 H7/g6, a clearance fit, both parts of steel at 20 °C (12.5e-6 1/K,
%   the bearing steel of NSK, CAT. No. E9010c).

joint = texts('fits_sec_joint');
brg = texts('fits_sec_bearing');
temp = texts('fits_sec_temperature');

holes = {'F7', 'G6', 'G7', 'H6', 'H7', 'H8', 'J6', 'J7', 'JS6', 'JS7', 'K6', 'K7', 'M6', 'M7', ...
    'N6', 'N7', 'P6', 'P7'};
shafts = {'f7', 'g5', 'g6', 'h5', 'h6', 'j5', 'js5', 'js6', 'k5', 'k6', 'm5', 'm6', 'n5', 'n6', ...
    'p5', 'p6', 'r5', 'r6', 's6', 't6', 'u6'};
kinds = {'clearance', 'transition', 'interference'};

% id, symbol, unit, type, choices, default, lo, hi, section
defs = {
    'fits_mode',   '',          '',    'choice', {'iso', 'inner', 'outer'}, 'iso', [], [], joint
    'D_mm',        'D',         'mm',  'number', {},     50,      1,    500,  joint
    'hole_class',  '',          '',    'choice', holes,  'H7',    [],   [],   joint
    'shaft_class', '',          '',    'choice', shafts, 'g6',    [],   [],   joint
    'fit_wanted',  '',          '',    'choice', kinds,  'clearance', [], [], joint
    'ring_class',  '',          '',    'choice', {'Normal', 'P6', 'P5'}, 'P5', [], [], brg
    'ring_load',   '',          '',    'choice', {'rotating', 'stationary'}, 'rotating', [], [], brg
    'brg_kind',    '',          '',    'choice', {'ball', 'roller'}, 'ball', [], [], brg
    'PC',          'P/C',       '–',   'number', {},     [],      0,    1,    brg
    'T_hole_C',    'T_h',       '°C',  'number', {},     20,      -60,  300,  temp
    'T_shaft_C',   'T_s',       '°C',  'number', {},     20,      -60,  300,  temp
    'alpha_hole',  '\alpha_h',  '1/K', 'number', {},     12.5e-6, 1e-6, 3e-5, temp
    'alpha_shaft', '\alpha_s',  '1/K', 'number', {},     12.5e-6, 1e-6, 3e-5, temp
    };
inputs = cell(1, size(defs, 1));
for k = 1:size(defs, 1)
    [id, symbol, unit, type, choices, default, lo, hi, section] = defs{k, :};
    label = texts(['fits_in_' id]);
    source = texts(['fits_src_' id]);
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
    [panels.([field '_tr']), panels.([field '_en'])] = numbered(['fits_' name{1} '_']);
end

states = {'supported', 'supported', 'partial', 'partial', 'unsupported', 'unsupported'};
coverage = cell(1, numel(states));
for k = 1:numel(states)
    item = texts(sprintf('fits_cov_%d_item', k));
    reason = {'', ''};
    if ~strcmp(states{k}, 'supported')
        reason = texts(sprintf('fits_cov_%d_reason', k));
    end
    coverage{k} = struct('item_tr', item{1}, 'item_en', item{2}, 'state', states{k}, ...
        'reason_tr', reason{1}, 'reason_en', reason{2});
end
coverage = [coverage{:}];

S = struct('inputs', inputs, 'panels', panels, 'coverage', coverage, ...
    'fromDesign', @(res) gbd.calc.fits.designSets(res, 'all'));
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
