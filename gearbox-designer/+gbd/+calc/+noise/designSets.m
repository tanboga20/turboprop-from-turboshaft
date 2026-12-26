function sets = designSets(res)
%DESIGNSETS The input set of the noise calculator from a design.
%   sets = gbd.calc.noise.designSets(res) is one set, the whole design of a gbd.run result, with
%   the fields
%     label_tr, label_en   its label with the arrangement
%     values               the inputs of gbd.calc.noise.spec the design gives: its maximum
%                          continuous power, the speed of its propeller, the torque of the
%                          cruise as a share of the maximum continuous one
%                          (gbd.calc.noise.point) and its meshes (gbd.calc.noise.meshes)
%     entry                the trace entry of each value, by input id
%   An empty result or a run without a design gives a 0x0 array with these fields.

sets = struct('label_tr', {}, 'label_en', {}, 'values', {}, 'entry', {});
if isempty(res) || ~isstruct(res) || ~isfield(res, 'ok') || ~isequal(res.ok, true) || ~isfield(res, 'R') ...
        || ~isstruct(res.R) || ~all(isfield(res.R, {'best', 'in'})) || isempty(res.R.best) ...
        || ~all(isfield(res.R.in, {'P', 'n_prop', 'mission'}))
    return
end
in = res.R.in;
P = in.P;
if isfield(res, 'params') && isfield(res.params, 'P_MC_kW') && isfinite(res.params.P_MC_kW)
    P = 1000 * res.params.P_MC_kW;
end
op = gbd.calc.noise.point(in, P);
M = gbd.calc.noise.meshes(res.arch, res.R.best, op.mc);
if isempty(M)
    return
end
g = [M.g];
S = gbd.calc.noise.spec();
t = S.inputs(strcmp({S.inputs.id}, 'nz_mesh')).default;
t = t(ones(numel(M), 1), :);
t{:, :} = [g.z1; g.z2; g.mn; rad2deg([g.beta]); g.b; double([g.internal]); M.T1; M.n1; M.count; M.z_c]';
label = gbd.calc.shared.say('noise_set_label', res.arch);
sets(1) = struct('label_tr', label{1}, 'label_en', label{2}, ...
    'values', struct('nz_P_kW', P / 1000, 'nz_n_rpm', in.n_prop, 'nz_share', 100 * op.cruise / op.mc, 'nz_mesh', t), ...
    'entry', struct('nz_P_kW', 'derived.torque', 'nz_n_rpm', 'derived.torque', 'nz_share', 'layout.bearings', ...
    'nz_mesh', 'stage1'));
end
