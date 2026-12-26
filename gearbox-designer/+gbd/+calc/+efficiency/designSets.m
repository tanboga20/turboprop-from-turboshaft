function sets = designSets(res)
%DESIGNSETS The input set of the efficiency calculator from a design.
%   sets = gbd.calc.efficiency.designSets(res) is one set, the whole design at its maximum
%   continuous power, with the fields
%     label_tr, label_en   its label with the architecture
%     values               the inputs of gbd.calc.efficiency.spec the design gives: the
%                          power P_kW, the share fT_pct (100) and the tables of its meshes,
%                          bearings and turning gears, one row per item of
%                          gbd.calc.efficiency.designLosses and in its order; the plain
%                          planet bearings of a design are no rows of the bearing table
%                          (Palmgren's relation is for rolling bearings): the loss of
%                          their films at the full load is the extra power Pextra_W, and
%                          the label says so, and Toil_C is the mean oil temperature that
%                          belongs to their inlet temperature (private/designData)
%     entry                the trace entry of each value, by input id
%   An empty result or a run without a design gives a 0x0 array with these fields.

sets = struct('label_tr', {}, 'label_en', {}, 'values', {}, 'entry', {});
[f0, f1] = gbd.calc.efficiency.bearingFactors();
X = designData(res, f0, f1);
if isempty(X.mesh)
    return
end
S = gbd.calc.efficiency.spec();
g = [X.mesh.g];
film = ~cellfun(@isempty, {X.bearing.film});
X.bearing = X.bearing(~film);
v = struct('P_kW', X.P / 1000, 'fT_pct', 100, ...
    'eff_mesh', like(S, 'eff_mesh', [g.z1; g.z2; g.mn; rad2deg([g.beta]); g.b; double([g.internal]); ...
        X.mesh.T1; X.mesh.n1; X.mesh.count]'), ...
    'eff_brg', like(S, 'eff_brg', [X.bearing.d_m; X.bearing.n; X.bearing.F_t; X.bearing.F_0; ...
        X.bearing.f0; X.bearing.f1; X.bearing.count]'), ...
    'eff_disc', like(S, 'eff_disc', [X.disc.d; X.disc.b; X.disc.n; X.disc.count]'));
entry = struct('P_kW', 'derived.torque', 'fT_pct', 'derived.torque', 'eff_mesh', 'stage1', ...
    'eff_brg', 'layout.bearings', 'eff_disc', 'stage1');
label = gbd.calc.shared.say('efficiency_set_label', res.arch);
if any(film)
    D = gbd.calc.efficiency.designLosses(res);
    own = D.items(strcmp({D.items.kind}, 'bearing'));
    v.Pextra_W = sum([own(film).P]);
    entry.Pextra_W = 'layout.bearings';
    v.Toil_C = X.T_oil;
    entry.Toil_C = 'layout.bearings';
    label = gbd.calc.shared.say('efficiency_set_label_plain', res.arch);
end
sets(1) = struct('label_tr', label{1}, 'label_en', label{2}, 'values', v, 'entry', entry);
end

function t = like(S, id, values)
% The values as a table with the columns, units and headings of table input id.
t = S.inputs(strcmp({S.inputs.id}, id)).default;
t = t(ones(size(values, 1), 1), :);
t{:, :} = values;
end
