function sets = designSets(res)
%DESIGNSETS The input set of the torsional dynamics page from a design.
%   sets = gbd.calc.torsion.designSets(res) is one set, the whole drive train of the design
%   res, with the fields
%     label_tr, label_en   its label with the architecture
%     values               the inputs of gbd.calc.torsion.spec the design gives: speed and
%                          design torque of the engine, blades and shaft of the propeller,
%                          the transient torque factor (also the height of the torque
%                          step), the two tables of gbd.calc.torsion.designChain, and whose
%                          turbine it has: the T700's for the library's T700 at its own
%                          speed (within 5 %), otherwise the T700's values on another
%                          engine, which the page warns about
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
c = gbd.calc.torsion.designChain(res);
engine = 'borrowed';
study = gbd.lib.studyCase();
if isfield(res.params, 'engine_id') && strcmp(res.params.engine_id, study.engine_id) ...
        && abs(in.n_PT / study.n_out_rpm - 1) <= 0.05
    engine = 't700';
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
sets(1) = struct('label_tr', label{1}, 'label_en', label{2}, ...
    'values', cell2struct(list(:, 2), list(:, 1), 1), 'entry', cell2struct(list(:, 3), list(:, 1), 1));
end
