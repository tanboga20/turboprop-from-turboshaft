function S = spec()
%SPEC The page definition of the thermal deformation of the housing (finite elements).
%   S = gbd.calc.housingtherm.spec() follows the calculator contract (gbd.calc.validateSpec):
%   the inputs in five sections (housing; seats and their heat; oil and air; material; gear
%   meshes and model), the four panels, the coverage and fromDesign,
%   gbd.calc.housingtherm.designSets. The housing and the meshes are the tables of
%   gbd.calc.housingfea.spec, the seats carry a heat in place of loads. Every text comes from
%   data/strings/housingtherm.csv: housingtherm_in_<id> the label of an input,
%   housingtherm_help_<id> what it is, housingtherm_src_<id> its source, followed for a number by
%   the note on its range (housingtherm_src_range); the panels housingtherm_howto_k,
%   housingtherm_sources_k, housingtherm_formula_k and housingtherm_scope_k; the coverage
%   housingtherm_cov_k_item and housingtherm_cov_k_reason.
%   The defaults are an example, no design: a housing for one offset stage whose input bearings
%   are warmer than the others (assumption of the app).

housing = say('housingtherm_sec_housing');
seat = say('housingtherm_sec_seats');
around = say('housingtherm_sec_around');
material = say('housingtherm_sec_material');
model = say('housingtherm_sec_model');
E = example();
alloy = gbd.therm.material('a357');
stiff = gbd.therm.elastic('a357');
h = @(id) gbd.therm.coef(id).mid;

% id, symbol, unit, type, choices, default, lo, hi, section
defs = {
    'outline',   'D_{z}',         '',          'table',  {}, E.outline, [], [], housing
    'L_mm',      'L_{g}',         'mm',        'number', {}, E.L,   40,   3000, housing
    'nose_mm',   'L_{n}',         'mm',        'number', {}, [],    5,    3000, housing
    'back_mm',   'L_{r}',         'mm',        'number', {}, [],    5,    3000, housing
    'nose_d_mm', 'D_{n}',         'mm',        'number', {}, [],    20,   3000, housing
    'joint_mm',  'z_{j}',         'mm',        'number', {}, E.joint, 20, 3000, housing
    'plate_mm',  't_{p}',         'mm',        'number', {}, [],    2,    200,  housing
    'wall_mm',   't_{w}',         'mm',        'number', {}, E.wall, 2,   40,   housing
    'wall_rear_mm',  't_{r}',     'mm',        'number', {}, [],    2,    60,   housing
    'wall_front_mm', 't_{f}',     'mm',        'number', {}, [],    2,    60,   housing
    'wall_nose_mm',  't_{n}',     'mm',        'number', {}, [],    2,    60,   housing
    'wall_tip_mm',   't_{b,n}',   'mm',        'number', {}, [],    2,    90,   housing
    'wall_hub_mm',   't_{b}',     'mm',        'number', {}, [],    2,    60,   housing
    'joint_thread', 'M',          '',          'choice', gbd.cad.plan.jointThreads(), 'M6', [], [], housing
    'rib_n',     'n_{r}',         '–',         'number', {}, [],    0,    24,   housing
    'rib_t_mm',  't_{rib}',       'mm',        'number', {}, [],    2,    40,   housing
    'rib_L_mm',  'L_{rib}',       'mm',        'number', {}, [],    5,    3000, housing
    'walls',     'z_{w}',         '',          'table',  {}, E.walls, [], [],   housing
    'seats',     'Q',             '',          'table',  {}, E.seats, [], [],   seat
    'Tin_C',     'T_{oil}',       '°C',        'number', {}, 120,   -60,  250,  around
    'hin',       'h_{oil}',       'W/(m²·K)',  'number', {}, h('thrown_oil'), 1, 5000, around
    'Tair_C',    'T_{air}',       '°C',        'number', {}, 50,    -60,  250,  around
    'hout',      'h_{air}',       'W/(m²·K)',  'number', {}, h('case_air'), 1, 500, around
    'k_WmK',     'k',             'W/(m·K)',   'number', {}, alloy.k, 1,  450,  material
    'alpha_1K',  '\alpha',        '1/K',       'number', {}, alloy.alpha, 1e-6, 4e-5, material
    'E_MPa',     'E',             'MPa',       'number', {}, stiff.E, 30000, 250000, material
    'nu',        '\nu',           '–',         'number', {}, stiff.nu, 0.1, 0.45, material
    'sigma_MPa', '\sigma_{lim}',  'MPa',       'number', {}, stiff.limit, 10, 2000, material
    'T0_C',      'T_{0}',         '°C',        'number', {}, 20,    -20,  60,   material
    'meshes',    'K_{H\beta}',    '',          'table',  {}, E.meshes, [], [],  model
    'h_mm',      'h',             'mm',        'number', {}, [],    2,    200,  model
    'housingtherm_second', '',    '',          'choice', {'none', 'pde'}, 'none', [], [], model
    };
range = say('housingtherm_src_range');
inputs = cell(1, size(defs, 1));
for k = 1:size(defs, 1)
    [id, symbol, unit, type, choices, default, lo, hi, section] = defs{k, :};
    label = say(['housingtherm_in_' id]);
    source = say(['housingtherm_src_' id]);
    if strcmp(type, 'number')
        source = strcat(source, {' '}, range);
    end
    inputs{k} = struct('id', id, 'label_tr', label{1}, 'label_en', label{2}, 'symbol', symbol, ...
        'unit', unit, 'type', type, 'choices', {choices}, 'default', {default}, 'lo', lo, 'hi', hi, ...
        'section_tr', section{1}, 'section_en', section{2}, 'source_tr', source{1}, 'source_en', source{2}, 'integer', strcmp(id, 'rib_n'));
end
inputs = [inputs{:}];

panels = struct();
for name = {'howto', 'sources', 'formula', 'scope'}
    field = name{1};
    if strcmp(field, 'formula')
        field = 'formulas';
    end
    [panels.([field '_tr']), panels.([field '_en'])] = numbered(['housingtherm_' name{1} '_']);
end

states = {'supported', 'supported', 'supported', 'partial', 'partial', 'unsupported', 'unsupported'};
coverage = cell(1, numel(states));
for k = 1:numel(states)
    item = say(sprintf('housingtherm_cov_%d_item', k));
    reason = {'', ''};
    if ~strcmp(states{k}, 'supported')
        reason = say(sprintf('housingtherm_cov_%d_reason', k));
    end
    coverage{k} = struct('item_tr', item{1}, 'item_en', item{2}, 'state', states{k}, 'reason_tr', reason{1}, ...
        'reason_en', reason{2});
end
S = struct('inputs', inputs, 'panels', panels, 'coverage', [coverage{:}], 'fromDesign', @gbd.calc.housingtherm.designSets);
end

function E = example()
% The housing of the defaults. The tables of the housing and the meshes are those of the
% page on the stiffness of the housing with other rows.
S = gbd.calc.housingfea.spec();
E = struct('L', 160, 'joint', 60, 'wall', 8);
E.outline = filled(S, 'outline', {'x_mm', 'y_mm', 'D_mm'}, {0, 0, 240; 0, 110, 170});
E.walls = filled(S, 'walls', {'z_mm'}, {110});
E.meshes = filled(S, 'meshes', {'a', 'b', 'b_mm', 'dir_deg', 'w_Nmm', 'c_gb', 'KHb', 'fm_Hz'}, ...
    {'input', 'prop', 40, 20, 250, 18, 1.3, 2500});
E.seats = seatTable({
    'input', 'roller', 0, 110, 70,  20, 0,   60
    'input', 'roller', 0, 110, 70,  20, 100, 60
    'prop',  'roller', 0, 0,   110, 24, 0,   30
    'prop',  'roller', 0, 0,   110, 24, 136, 30}, 16);
end

function t = filled(S, id, names, rows)
% The default table id of a page definition with other rows in the columns names; every other
% cell of it is blank.
t = S.inputs(strcmp({S.inputs.id}, id)).default;
[~, at] = ismember(t.Properties.VariableNames, names);
assert(nnz(at) == numel(names), 'gbd:calc:housingtherm', 'The table %s has other columns.', id);
for j = 1:width(t)
    for r = 1:height(t)
        x = NaN;
        if iscell(t.(j))
            x = {''};
        end
        if at(j) > 0 && r <= size(rows, 1)
            x = rows{r, at(j)};
            if ischar(x)
                x = {x};
            end
        end
        t.(j)(r) = x;
    end
end
end

function t = say(key)
% The dictionary text key in both languages, {tr, en}.
t = {gbd.ui.str(key, 'tr'), gbd.ui.str(key, 'en')};
end

function [tr, en] = numbered(prefix)
% The rows prefix1, prefix2, ... of the dictionary, in both languages.
T = gbd.ui.str('tr');
[tr, en] = deal({});
k = 1;
while isfield(T, sprintf('%s%d', prefix, k))
    t = say(sprintf('%s%d', prefix, k));
    tr{end + 1} = t{1}; %#ok<AGROW>
    en{end + 1} = t{2}; %#ok<AGROW>
    k = k + 1;
end
end
