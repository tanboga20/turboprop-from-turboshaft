function S = spec()
%SPEC The page definition of the geometric tolerance calculator.
%   S = gbd.calc.gdt.spec() follows the calculator contract (gbd.calc.validateSpec): the
%   inputs in two sections (the tolerance frame; the measured part), the four panels, the
%   coverage and fromDesign, gbd.calc.gdt.designSets (the frames the drawing rules give the
%   parts of a design). Every text comes
%   from data/strings/gdt.csv: the label of input gdt_<id> is gdt_in_<id>, its source
%   gdt_src_<id> (with the reason of its range); the panels are the numbered rows
%   gdt_howto_k, gdt_sources_k, gdt_formula_k and gdt_scope_k. The use is followed by what
%   each of the fourteen characteristics controls, how it is measured and what it is not
%   (gdt_controls_<name>, gdt_measure_<name>, gdt_isnot_<name>).
%   The defaults are the app's sample: a bolt hole 10.00 to 10.10 mm in a housing flange,
%   position 0.1 mm at maximum material to the datums A and B, measured 10.06 mm and
%   0.03 and 0.04 mm off its place.

R = gbd.calc.gdt.rules();
names = reshape(cellstr(R.characteristic), 1, []);
letters = {'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'J', 'K'};      % no I
frame = texts('gdt_sec_frame');
meas = texts('gdt_sec_measured');

% id, symbol, unit, type, choices, default, lo, hi, section
defs = {
    'gdt_characteristic', '',         '',   'choice', names, 'position', [], [], frame
    'gdt_t_mm',           't',        'mm', 'number', {},    0.1,   0,   10,   frame
    'gdt_zone',           '',         '',   'choice', {'dia', 'width'}, 'dia', [], [], frame
    'gdt_modifier',       '',         '',   'choice', {'none', 'mmc', 'lmc'}, 'mmc', [], [], frame
    'gdt_datum1',         '',         '',   'choice', [{'none'}, letters, {'A_B'}], 'A', [], [], frame
    'gdt_datum2',         '',         '',   'choice', [{'none'}, letters], 'B', [], [], frame
    'gdt_datum3',         '',         '',   'choice', [{'none'}, letters], 'none', [], [], frame
    'gdt_feature',        '',         '',   'choice', {'hole', 'shaft', 'surface'}, 'hole', [], [], meas
    'gdt_dmin_mm',        'd_{min}',  'mm', 'number', {},    10,    0.1, 5000, meas
    'gdt_dmax_mm',        'd_{max}',  'mm', 'number', {},    10.1,  0.1, 5000, meas
    'gdt_d_mm',           'd_m',      'mm', 'number', {},    10.06, 0.1, 5000, meas
    'gdt_dx_mm',          '\Delta x', 'mm', 'number', {},    0.03,  -10, 10,   meas
    'gdt_dy_mm',          '\Delta y', 'mm', 'number', {},    0.04,  -10, 10,   meas
    'gdt_dev_mm',         '\delta',   'mm', 'number', {},    0.05,  0,   10,   meas
    };
inputs = cell(1, size(defs, 1));
for k = 1:size(defs, 1)
    [id, symbol, unit, type, choices, default, lo, hi, section] = defs{k, :};
    label = texts(['gdt_in_' id(5:end)]);
    source = texts(['gdt_src_' id(5:end)]);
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
    [panels.([field '_tr']), panels.([field '_en'])] = numbered(['gdt_' name{1} '_']);
end
for c = names
    item = gbd.calc.shared.say('gdt_howto_item', char(R.symbol(R.characteristic == c{1})), ...
        texts(['choice_gdt_characteristic_' c{1}]), texts(['gdt_controls_' c{1}]), ...
        texts(['gdt_measure_' c{1}]), texts(['gdt_isnot_' c{1}]));
    panels.howto_tr{end + 1} = item{1};
    panels.howto_en{end + 1} = item{2};
end

states = {'supported', 'supported', 'partial', 'unsupported', 'unsupported'};
coverage = cell(1, numel(states));
for k = 1:numel(states)
    item = texts(sprintf('gdt_cov_%d_item', k));
    reason = {'', ''};
    if ~strcmp(states{k}, 'supported')
        reason = texts(sprintf('gdt_cov_%d_reason', k));
    end
    coverage{k} = struct('item_tr', item{1}, 'item_en', item{2}, 'state', states{k}, ...
        'reason_tr', reason{1}, 'reason_en', reason{2});
end
coverage = [coverage{:}];

S = struct('inputs', inputs, 'panels', panels, 'coverage', coverage, ...
    'fromDesign', @gbd.calc.gdt.designSets);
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
