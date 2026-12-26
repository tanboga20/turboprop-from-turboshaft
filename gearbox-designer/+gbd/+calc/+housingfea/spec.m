function S = spec()
%SPEC The page definition of the housing tool (finite elements).
%   S = gbd.calc.housingfea.spec() follows the calculator contract (gbd.calc.validateSpec):
%   the inputs in seven sections (housing; seats and loads; masses; meshes; speeds;
%   material; model), the four panels, the coverage and fromDesign,
%   gbd.calc.housingfea.designSets (the housing of a design). The housing, its seats, the
%   masses its bearings carry and the meshes are tables (gbd.calc.housingfea.readHousing);
%   blank rows are for entries of the user's own. Every text comes from
%   data/strings/housingfea.csv: housingfea_in_<id> the label of an input,
%   housingfea_src_<id> its source, followed for a number by the note on its range
%   (housingfea_src_range), housingfea_col_<name> the columns, housingfea_part_ and
%   housingfea_role_<value> the words of the tables; the panels housingfea_howto_k,
%   housingfea_sources_k, housingfea_formula_k and housingfea_scope_k; the coverage
%   housingfea_cov_k_item and housingfea_cov_k_reason.
%   The defaults are an example, no design: a small coaxial housing with one planetary
%   stage and a thick wall, on which every check passes (assumption of the app).

housing = texts('housingfea_sec_housing');
loads = texts('housingfea_sec_seats');
carried = texts('housingfea_sec_masses');
gears = texts('housingfea_sec_meshes');
joint = texts('housingfea_sec_joint');
planets = texts('housingfea_sec_planets');
speeds = texts('housingfea_sec_speeds');
material = texts('housingfea_sec_material');
model = texts('housingfea_sec_model');

E = example();
% id, symbol, unit, type, choices, default, lo, hi, section
defs = {
    'outline',     'D_{z}',         '',       'table',  {}, E.outline, [], [], housing
    'L_mm',        'L_{g}',         'mm',     'number', {}, E.L,   40,   3000, housing
    'nose_mm',     'L_{n}',         'mm',     'number', {}, [],    5,    3000, housing
    'back_mm',     'L_{r}',         'mm',     'number', {}, [],    5,    3000, housing
    'nose_d_mm',   'D_{n}',         'mm',     'number', {}, [],    20,   3000, housing
    'joint_mm',    'z_{j}',         'mm',     'number', {}, E.joint, 20, 3000, housing
    'plate_mm',    't_{p}',         'mm',     'number', {}, [],    2,    200,  housing
    'wall_mm',     't_{w}',         'mm',     'number', {}, E.wall, 2,   40,   housing
    'wall_rear_mm',  't_{r}',       'mm',     'number', {}, [],    2,    60,   housing
    'wall_front_mm', 't_{f}',       'mm',     'number', {}, [],    2,    60,   housing
    'wall_nose_mm',  't_{n}',       'mm',     'number', {}, [],    2,    60,   housing
    'wall_tip_mm',   't_{b,n}',     'mm',     'number', {}, [],    2,    90,   housing
    'wall_hub_mm',   't_{b}',       'mm',     'number', {}, [],    2,    60,   housing
    'joint_thread', 'M',            '',       'choice', gbd.cad.plan.jointThreads(), 'M6', [], [], housing
    'rib_n',       'n_{r}',         '–',      'number', {}, [],    0,    24,   housing
    'rib_t_mm',    't_{rib}',         'mm',     'number', {}, [],    2,    40,   housing
    'rib_L_mm',    'L_{rib}',       'mm',     'number', {}, [],    5,    3000, housing
    'walls',       'z_{w}',         '',       'table',  {}, E.walls, [], [],   housing
    'seats',       'F',             '',       'table',  {}, E.seats, [], [],   loads
    'masses',      'm',             '',       'table',  {}, E.masses, [], [],  carried
    'meshes',      'c_{\gamma\beta}', '',     'table',  {}, E.meshes, [], [],  gears
    'SH_min',      'S_{H,min}',     '–',      'number', {}, gbd.audit.limit('pitting', 'N'), 1,    3,    gears
    'SF_min',      'S_{F,min}',     '–',      'number', {}, gbd.audit.limit('root_endless', 'N'), 1,    3,    gears
    'KAv',         'K_{A} K_{v}',   '–',      'number', {}, 1.375, 1,    5,    gears
    'crown_um',    'C_{\beta}',    'µm',     'number', {}, [],    0,    200,  gears
    'rest_um',     'f_{c}',         'µm',     'number', {}, 0,     0,    500,  gears
    'cpl_type',    '',              '',       'choice', {'none', 'coupling', 'diaphragm', 'gear'}, 'none', [], [], joint
    'cpl_T_Nm',    'T',             'N·m',    'number', {}, [],    0,    1e7,  joint
    'cpl_n',       'N',             '–',      'number', {}, [],    1,    12,   joint
    'cpl_z1_mm',   'z_{1}',         'mm',     'number', {}, [],    -3000, 4000, joint
    'cpl_z2_mm',   'z_{2}',         'mm',     'number', {}, [],    -3000, 4000, joint
    'cpl_mu',      '\mu',           '–',      'number', {}, 0.25,  0,    0.5,  joint
    'cpl_k',       'k_{d}',         'N·m/rad', 'number', {}, [],   0,    1e9,  joint
    'cpl_angle_mrad', '\vartheta_{max}', 'mrad', 'number', {}, gbd.audit.limit('coupling_tilt', 'N'), 0.05, 90,   joint
    'pl_mount',    '',              '',       'choice', {'rigid', 'straddle', 'spherical', 'flexpin'}, 'rigid', [], [], planets
    'pl_k1',       'k_{p,1}',       'N·m/rad', 'number', {}, [],   0,    1e12, planets
    'pl_k2',       'k_{p,2}',       'N·m/rad', 'number', {}, [],   0,    1e12, planets
    'pl_M_Nm',     'M_{p}',         'N·m',    'number', {}, [],   0,    1e6,  planets
    'nprop_rpm',   'n_{p}',         'rpm',    'number', {}, 2000,  10,   20000, speeds
    'blades',      'n_{B}',         '–',      'number', {}, 4,     2,    12,   speeds
    'nin_rpm',     'n_{1}',         'rpm',    'number', {}, 8000,  10,   200000, speeds
    'nmid_rpm',    'n_{2}',         'rpm',    'number', {}, [],    10,   200000, speeds
    'margin_pct',  'p_{min}',       '%',      'number', {}, 10,    0,    100,  speeds
    'E_MPa',       'E',             'MPa',    'number', {}, 72000, 30000, 250000, material
    'nu',          '\nu',           '–',      'number', {}, 0.33,  0.1,  0.45, material
    'rho_kgm3',    '\rho',          'kg/m³',  'number', {}, 2680,  1500, 9000, material
    'Rp_MPa',      'R_{p0.2}',      'MPa',    'number', {}, 240,   20,   2000, material
    'Rm_MPa',      'R_{m}',         'MPa',    'number', {}, 310,   20,   2500, material
    'Sa_MPa',      '\sigma_{A}',   'MPa',    'number', {}, [],    1,    1000, material
    'Cf',          'C_{f}',         '–',      'number', {}, gbd.audit.limit('casting', 'L'), 1,    3,    material
    'Smin',        'S_{min}',       '–',      'number', {}, gbd.audit.limit('housing_yield', 'L'), 0.5,  10,   material
    'housingfea_support', '',       '',       'choice', {'rim', 'pads'}, 'rim', [], [], model
    'h_mm',        'h',             'mm',     'number', {}, [],    2,    200,  model
    };
range = texts('housingfea_src_range');
inputs = cell(1, size(defs, 1));
for k = 1:size(defs, 1)
    [id, symbol, unit, type, choices, default, lo, hi, section] = defs{k, :};
    label = texts(['housingfea_in_' id]);
    source = texts(['housingfea_src_' id]);
    if strcmp(type, 'number')
        source = strcat(source, {' '}, range);
    end
    inputs{k} = struct('id', id, 'label_tr', label{1}, 'label_en', label{2}, 'symbol', symbol, ...
        'unit', unit, 'type', type, 'choices', {choices}, 'default', {default}, 'lo', lo, 'hi', hi, ...
        'section_tr', section{1}, 'section_en', section{2}, 'source_tr', source{1}, ...
        'source_en', source{2}, 'integer', any(strcmp(id, {'blades', 'rib_n', 'cpl_n'})));
end
inputs = [inputs{:}];

panels = struct();
for name = {'howto', 'sources', 'formula', 'scope'}
    field = name{1};
    if strcmp(field, 'formula')
        field = 'formulas';
    end
    [panels.([field '_tr']), panels.([field '_en'])] = numbered(['housingfea_' name{1} '_']);
end

states = {'supported', 'supported', 'partial', 'partial', 'partial', 'unsupported', 'unsupported', 'unsupported'};
coverage = cell(1, numel(states));
for k = 1:numel(states)
    item = texts(sprintf('housingfea_cov_%d_item', k));
    reason = {'', ''};
    if ~strcmp(states{k}, 'supported')
        reason = texts(sprintf('housingfea_cov_%d_reason', k));
    end
    coverage{k} = struct('item_tr', item{1}, 'item_en', item{2}, 'state', states{k}, ...
        'reason_tr', reason{1}, 'reason_en', reason{2});
end

S = struct('inputs', inputs, 'panels', panels, 'coverage', [coverage{:}], ...
    'fromDesign', @gbd.calc.housingfea.designSets);
end

function E = example()
% The housing of the defaults.
E.L = 240;
E.joint = 130;
E.wall = 10;
E.outline = pageTable('outline', {0, 0, 240}, 4);
E.walls = pageTable('walls', {135}, 4);
E.seats = pageTable('seats', {
    'ring1', 'ring',   0, 0, 200, 40, 40,  0,    0,     0,    -600, 0, 0, 0, 0
    'prop',  'roller', 0, 0, 90,  20, 130, 0,    900,   0,    0,    4, 0, 0, 0
    'prop',  'qj',     0, 0, 90,  22, 198, 0,    0,     1500, 0,    0, 0, 0, 0
    'prop',  'roller', 0, 0, 90,  20, 220, 0,    -1100, 0,    0,    4, 0, 0, 0}, 16);
E.masses = pageTable('masses', {
    'ring1', 3, 60,  0
    'prop',  6, 60,  0
    'prop',  8, 180, 0}, 12);
E.meshes = pageTable('meshes', {'prop', 'ring1', 40, NaN, 100, 15, gbd.audit.limit('load_spread', 'N'), NaN, NaN, 2500, 0, 0, 0}, 6);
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
