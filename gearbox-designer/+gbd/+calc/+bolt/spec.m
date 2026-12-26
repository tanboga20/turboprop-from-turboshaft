function S = spec()
%SPEC The page definition of the bolted joint and tightening torque calculator.
%   S = gbd.calc.bolt.spec() follows the calculator contract (gbd.calc.validateSpec):
%   the inputs in three sections (bolt; friction and tightening; load), the four panels,
%   the four coverage items and fromDesign, gbd.calc.bolt.designSets (the joint of the
%   housing and the flange of the propeller). Every text
%   comes from data/strings/bolt.csv: the label of input <id> is bolt_in_<id>, its source
%   bolt_src_<id> (with the reason of its range); the panels the numbered rows
%   bolt_howto_k, bolt_sources_k, bolt_formula_k and bolt_scope_k; the coverage items
%   bolt_cov_k_item and bolt_cov_k_reason.
%   The defaults: an M12 8.8 bolt tightened to 90 % of its yield point (the rule of VDI
%   2230-1, the textbook's (15.57)), friction class C, tightening factor 1.6 (within the
%   textbook's torque wrench range, its Table 15.19), load factor 0.2 (the app's
%   assumption) and 10 kN per bolt; the flange mode takes the example's transient torque
%   (1.375 times the propeller torque, K_over of the T700 example) over
%   12 bolts on a 160 mm circle with a dry steel interface at the lower end of the
%   textbook's range, 0.1 (p. 527), and the adhesion safety 1.5 for a fluctuating load
%   (its (15.20), p. 528; 1.3 for static load).

persistent page                             % its texts and numbers stay the same
if isempty(page)
    page = described();
end
S = page;
end

function S = described()
bolt = texts('bolt_sec_bolt');
fric = texts('bolt_sec_friction');
load = texts('bolt_sec_load');

threads = {'M5', 'M6', 'M8', 'M10', 'M12', 'M14', 'M16', 'M20', 'M24'};
classes = {'c8_8', 'c10_9', 'c12_9'};
frictions = {'A', 'B', 'C', 'D', 'E', 'custom'};

% id, symbol, unit, type, choices, default, lo, hi, section
defs = {
    'thread',         'M',             '',    'choice', threads,   'M12',  [],   [],   bolt
    'strength_class', 'R_{p0.2}',      '',    'choice', classes,   'c8_8', [],   [],   bolt
    'nu',             '\nu',           '–',   'number', {},        0.9,    0.1,  1,    bolt
    'friction_class', '\mu_G = \mu_K', '',    'choice', frictions, 'C',    [],   [],   fric
    'muG',            '\mu_G',         '–',   'number', {},        0.14,   0.02, 0.5,  fric
    'muK',            '\mu_K',         '–',   'number', {},        0.14,   0.02, 0.5,  fric
    'DKm_mm',         'D_{Km}',        'mm',  'number', {},        [],     1,    200,  fric
    'alphaA',         '\alpha_A',      '–',   'number', {},        1.6,    1,    4,    fric
    'Phi',            '\Phi',          '–',   'number', {},        0.2,    0.01, 1,    load
    'bolt_mode',      'F_{A} / T',     '',    'choice', {'axial', 'flange'}, 'axial', [], [], load
    'FA_N',           'F_A',           'N',   'number', {},        10000,  0,    1e7,  load
    'Tf_Nm',          'T',             'N·m', 'number', {},        1.375 * 5027.42379061, 0, 1e7, load
    'nb',             'n',             '–',   'number', {},        12,     1,    400,  load
    'Dt_mm',          'D_t',           'mm',  'number', {},        160,    1,    5000, load
    'muT',            '\mu_T',         '–',   'number', {},        0.1,    0.02, 1,    load
    'SH',             'S_H',           '–',   'number', {},        gbd.audit.limit('joint_slip', 'L'), 1,    3,    load
    };
% the range of a number is the app's own, said after its source; not where the source gives it
range = texts('bolt_src_range');
sourced = {'nu', 'muG', 'muK', 'alphaA', 'Phi'};
inputs = cell(1, size(defs, 1));
for k = 1:size(defs, 1)
    [id, symbol, unit, type, choices, default, lo, hi, section] = defs{k, :};
    label = texts(['bolt_in_' id]);
    source = texts(['bolt_src_' id]);
    if strcmp(type, 'number') && ~any(strcmp(id, sourced))
        source = strcat(source, {' '}, range);
    end
    inputs{k} = struct('id', id, 'label_tr', label{1}, 'label_en', label{2}, 'symbol', symbol, ...
        'unit', unit, 'type', type, 'choices', {choices}, 'default', {default}, 'lo', lo, 'hi', hi, ...
        'section_tr', section{1}, 'section_en', section{2}, 'source_tr', source{1}, ...
        'source_en', source{2});
end
inputs = [inputs{:}];
% whole numbers (the number of bolts): gbd.calc.shared.checkInputs rejects a fraction
[inputs.integer] = deal(false);
[inputs(ismember({inputs.id}, {'nb'})).integer] = deal(true);

panels = struct();
for name = {'howto', 'sources', 'formula', 'scope'}
    field = name{1};
    if strcmp(field, 'formula')
        field = 'formulas';
    end
    [panels.([field '_tr']), panels.([field '_en'])] = numbered(['bolt_' name{1} '_']);
end

states = {'supported', 'supported', 'partial', 'unsupported'};
coverage = cell(1, numel(states));
for k = 1:numel(states)
    item = texts(sprintf('bolt_cov_%d_item', k));
    reason = {'', ''};
    if ~strcmp(states{k}, 'supported')
        reason = texts(sprintf('bolt_cov_%d_reason', k));
    end
    coverage{k} = struct('item_tr', item{1}, 'item_en', item{2}, 'state', states{k}, ...
        'reason_tr', reason{1}, 'reason_en', reason{2});
end
coverage = [coverage{:}];

S = struct('inputs', inputs, 'panels', panels, 'coverage', coverage, ...
    'fromDesign', @(res) gbd.calc.bolt.designSets(res, 'all'));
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
