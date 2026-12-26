function sets = designSets(res)
%DESIGNSETS The input set of the torsional dynamics page from a design.
%   sets = gbd.calc.torsion.designSets(res) is one set, the whole drive train of the design
%   res, with the fields
%     label_tr, label_en   its label with the architecture
%     values               the inputs of gbd.calc.torsion.spec the design gives: speed and
%                          design torque of the engine, blades and shaft of the propeller,
%                          the transient torque factor (also the height of the torque
%                          step) and the two tables of gbd.calc.torsion.designChain. The
%                          turbine, its coupling and the line to the gearbox are the
%                          T700's for the library's T700 at its own speed (within 5 %).
%                          Any other engine has those of its own rows
%                          (gbd.lib.engineData) or blank cells, which the page asks for.
%                          The speed range and the time of a sudden stop are the engine's
%                          own rows and its input n_cont_pct, or blank
%     entry                the trace entry of each value, by input id
%   A propeller inertia or blade count the project does not have stays empty, and the page
%   asks for it. An empty result or a run without a design gives a 0x0 array with these
%   fields.

ROWS = 12;                      % rows of each table, some blank for rotors of the user's own
                                % (more where the accessory gearbox adds its own)
sets = struct('label_tr', {}, 'label_en', {}, 'values', {}, 'entry', {});
P = gbd.arch.parts(res);
if isempty(P.arch)
    return
end
in = res.R.in;
prop = P.shafts(end);
engine = 'own';
study = gbd.lib.studyCase();
if isfield(res.params, 'engine_id') && strcmp(res.params.engine_id, study.engine_id) ...
        && abs(in.n_PT / study.n_out_rpm - 1) <= 0.05
    engine = 't700';
    D = gbd.lib.engineData(study.engine_id);
    c = gbd.calc.torsion.designChain(res);
else
    D = gbd.lib.engineData('');
    if isfield(res.params, 'engine_id') && ~strcmp(res.params.engine_id, study.engine_id)
        D = gbd.lib.engineData(res.params.engine_id);
    end
    c = gbd.calc.torsion.designChain(res, struct('J_PT_kgm2', known(D, 'J_PT_kgm2', NaN), ...
        'J_hub_kgm2', known(D, 'J_hub_kgm2', NaN), 'k_input_Nmrad', known(D, 'k_input_Nmrad', NaN)));
end
blades = [];
if isfield(res.params, 'prop_blades') && isscalar(res.params.prop_blades) && isfinite(res.params.prop_blades)
    blades = res.params.prop_blades;
end
list = {
    'n1_rpm',         in.n_PT,          'layout.critical'
    'T1_Nm',          in.T_PT,          'derived.torque'
    'blades',         blades,           'derived.torque'
    'dop_mm',         prop.d_o,         'layout.shafts'
    'dip_mm',         prop.d_i,         'layout.shafts'
    'Rey_MPa',        in.shaft_sy,      'layout.shafts'
    'kstep',          in.K_over,        'derived.torque'
    'Kover',          in.K_over,        'derived.torque'
    'torsion_engine', engine,           'derived.torque'
    'rotors',         chainTable('rotors', table2cell(c.rotors), max(ROWS, height(c.rotors))), 'mass'
    'links',          chainTable('links', table2cell(c.links), max(ROWS, height(c.links))),   'layout.shafts'};
label = gbd.calc.shared.say('torsion_set_label', P.arch);
values = cell2struct(list(:, 2), list(:, 1), 1);
top = [];                                   % what a design cannot give, without a trace entry
if isfield(res.params, 'n_cont_pct') && isfinite(res.params.n_cont_pct)
    top = res.params.n_cont_pct;
end
values.nlo_pct = known(D, 'nlo_pct', []);
values.nhi_pct = top;
values.tstop_s = known(D, 'tstop_s', []);
sets(1) = struct('label_tr', label{1}, 'label_en', label{2}, ...
    'values', values, 'entry', cell2struct(list(:, 3), list(:, 1), 1));
end

function x = known(D, quantity, x)
% The value of the engine's own row of quantity in D; x when it has none.
k = find(strcmp({D.quantity}, quantity), 1);
if ~isempty(k)
    x = D(k).value;
end
end
