function S = spec()
%SPEC The page definition of the tooth root calculator.
%   S = gbd.calc.toothfea.spec() follows the calculator contract (gbd.calc.validateSpec): the
%   inputs of an external cylindrical gear pair and the gear examined in two sections
%   (geometry; gear and load), the four panels, the coverage items and fromDesign,
%   gbd.calc.toothfea.designSets (both gears of every external mesh of a design). Every
%   text comes from data/strings/toothfea.csv: the label of input <id> is toothfea_in_<id>,
%   its source toothfea_src_<id> followed, for a number, by the note on its range
%   (toothfea_src_range); the panels are the numbered rows toothfea_howto_k,
%   toothfea_sources_k, toothfea_formula_k and toothfea_scope_k, the coverage items
%   toothfea_cov_k_item and toothfea_cov_k_reason.
%   The defaults are those of the gear pair page (25/80 teeth, module 3 mm, 15 deg, 60 mm
%   wide, unshifted, the standard basic rack of ISO 53:1998, Table 2, 400 N·m), gear 1, a
%   solid gear (s_R empty).

geo = texts('toothfea_sec_geometry');
loads = texts('toothfea_sec_load');

% id, symbol, unit, type, choices, default, lo, hi, section
defs = {
    'gear',       '',            '',    'choice', {'1', '2'}, '1', [], [], loads
    'T1_Nm',      'T_1',         'N·m', 'number', {}, 400,  0.01, 1e7,  loads
    'sR_mm',      's_R',         'mm',  'number', {}, [],   0.1,  1e5,  loads
    'z1',         'z_1',         '–',   'number', {}, 25,   6,    300,  geo
    'z2',         'z_2',         '–',   'number', {}, 80,   6,    1000, geo
    'mn_mm',      'm_n',         'mm',  'number', {}, 3,    0.5,  50,   geo
    'alphan_deg', '\alpha_n',    '°',   'number', {}, 20,   14.5, 30,   geo
    'beta_deg',   '\beta',       '°',   'number', {}, 15,   0,    45,   geo
    'b_mm',       'b',           'mm',  'number', {}, 60,   1,    1000, geo
    'x1',         'x_1',         '–',   'number', {}, 0,    -1,   2,    geo
    'x2',         'x_2',         '–',   'number', {}, 0,    -1,   2,    geo
    'aw_mm',      'a_w',         'mm',  'number', {}, [],   1,    1e5,  geo
    'da1_mm',     'd_{a1}',      'mm',  'number', {}, [],   1,    1e5,  geo
    'da2_mm',     'd_{a2}',      'mm',  'number', {}, [],   1,    1e5,  geo
    'haP',        'h_{aP}^*',    '–',   'number', {}, 1,    0.5,  1.5,  geo
    'hfP',        'h_{fP}^*',    '–',   'number', {}, 1.25, 0.8,  1.6,  geo
    'rhofP',      '\rho_{fP}^*', '–',   'number', {}, 0.38, 0.1,  0.5,  geo
    };
range = texts('toothfea_src_range');
inputs = cell(1, size(defs, 1));
for k = 1:size(defs, 1)
    [id, symbol, unit, type, choices, default, lo, hi, section] = defs{k, :};
    label = texts(['toothfea_in_' id]);
    source = texts(['toothfea_src_' id]);
    if strcmp(type, 'number')
        source = strcat(source, {' '}, range);
    end
    inputs{k} = struct('id', id, 'label_tr', label{1}, 'label_en', label{2}, 'symbol', symbol, ...
        'unit', unit, 'type', type, 'choices', {choices}, 'default', {default}, 'lo', lo, 'hi', hi, ...
        'section_tr', section{1}, 'section_en', section{2}, 'source_tr', source{1}, ...
        'source_en', source{2}, 'integer', any(strcmp(id, {'z1', 'z2'})));
end

panels = struct();
for name = {'howto', 'sources', 'formula', 'scope'}
    field = name{1};
    if strcmp(field, 'formula')
        field = 'formulas';
    end
    [panels.([field '_tr']), panels.([field '_en'])] = numbered(['toothfea_' name{1} '_']);
end

states = {'supported', 'partial', 'partial', 'unsupported', 'unsupported', 'unsupported'};
coverage = cell(1, numel(states));
for k = 1:numel(states)
    item = texts(sprintf('toothfea_cov_%d_item', k));
    reason = {'', ''};
    if ~strcmp(states{k}, 'supported')
        reason = texts(sprintf('toothfea_cov_%d_reason', k));
    end
    coverage{k} = struct('item_tr', item{1}, 'item_en', item{2}, 'state', states{k}, ...
        'reason_tr', reason{1}, 'reason_en', reason{2});
end

S = struct('inputs', [inputs{:}], 'panels', panels, 'coverage', [coverage{:}], ...
    'fromDesign', @(res) gbd.calc.toothfea.designSets(res, 'all'));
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
