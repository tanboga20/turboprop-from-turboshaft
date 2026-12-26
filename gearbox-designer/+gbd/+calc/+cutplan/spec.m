function S = spec()
%SPEC The page definition of the bar cutting plan.
%   S = gbd.calc.cutplan.spec() follows the calculator contract (gbd.calc.validateSpec): the
%   bar and the saw (length, end trim, kerf), the table of the blanks, the four panels and
%   the coverage items. The table has fifteen rows; a blank row is not used. fromDesign
%   gives the blanks of the design that are cut from bar (gbd.calc.cutplan.designSets).
%   Every text comes from data/strings/cutplan.csv: cutplan_in_<id> the label of an input,
%   cutplan_src_<id> its source, followed for a number by the note on its range
%   (cutplan_src_range), cutplan_col_<name> the columns of the table; the panels
%   cutplan_howto_k, cutplan_sources_k, cutplan_formula_k, cutplan_scope_k; the coverage
%   items cutplan_cov_k_item, cutplan_cov_k_reason.
%   The defaults: the usual length of a rolled round bar (6000 mm, WS Stahl), the end a band
%   saw cannot cut in automatic operation (75 mm, Clausing KC18AX), a kerf of 3 mm and
%   sample blanks (assumptions of the app).

bar = texts('cutplan_sec_bar');
list = texts('cutplan_sec_blanks');

cols = {'D_mm', 'L_mm', 'qty'};
rows = NaN(15, numel(cols));
rows(1:5, :) = [60 610 8; 60 420 12; 60 365 16; 90 1240 3; 90 980 4];
blanks = array2table(rows, 'VariableNames', cols);
blanks.Properties.VariableUnits = {'mm', 'mm', '–'};
blanks = addprop(blanks, {'label_tr', 'label_en'}, {'variable', 'variable'});
names = cellfun(@(c) texts(['cutplan_col_' c]), cols, 'UniformOutput', false);
blanks.Properties.CustomProperties.label_tr = cellfun(@(t) t{1}, names, 'UniformOutput', false);
blanks.Properties.CustomProperties.label_en = cellfun(@(t) t{2}, names, 'UniformOutput', false);

% id, symbol, unit, type, default, lo, hi, section
defs = {
    'Lbar_mm', 'L',     'mm', 'number', 6000,   100, 20000, bar
    'trim_mm', 'u',     'mm', 'number', 75,     0,   1000,  bar
    'kerf_mm', 'k',     'mm', 'number', 3,      0,   20,    bar
    'blanks',  'l_{i}', 'mm', 'table',  blanks, [],  [],    list
    };
range = texts('cutplan_src_range');
inputs = cell(1, size(defs, 1));
for k = 1:size(defs, 1)
    [id, symbol, unit, type, default, lo, hi, section] = defs{k, :};
    label = texts(['cutplan_in_' id]);
    source = texts(['cutplan_src_' id]);
    if strcmp(type, 'number')
        source = strcat(source, {' '}, range);
    end
    inputs{k} = struct('id', id, 'label_tr', label{1}, 'label_en', label{2}, 'symbol', symbol, ...
        'unit', unit, 'type', type, 'choices', {{}}, 'default', {default}, 'lo', lo, 'hi', hi, ...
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
    [panels.([field '_tr']), panels.([field '_en'])] = numbered(['cutplan_' name{1} '_']);
end

states = {'supported', 'supported', 'partial', 'unsupported', 'unsupported'};
coverage = cell(1, numel(states));
for k = 1:numel(states)
    item = texts(sprintf('cutplan_cov_%d_item', k));
    reason = {'', ''};
    if ~strcmp(states{k}, 'supported')
        reason = texts(sprintf('cutplan_cov_%d_reason', k));
    end
    coverage{k} = struct('item_tr', item{1}, 'item_en', item{2}, 'state', states{k}, ...
        'reason_tr', reason{1}, 'reason_en', reason{2});
end
coverage = [coverage{:}];

S = struct('inputs', inputs, 'panels', panels, 'coverage', coverage, 'fromDesign', @gbd.calc.cutplan.designSets);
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
