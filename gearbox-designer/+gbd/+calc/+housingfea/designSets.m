function sets = designSets(res)
%DESIGNSETS The input sets of the housing tool from a design.
%   sets = gbd.calc.housingfea.designSets(res) is four sets for the housing of the design res,
%   at 100 % torque and at the limit load, then both with the moment of the propeller turned
%   round (gbd.calc.housingfea.designHousing), with the fields
%     label_tr, label_en   the architecture and the load
%     values               the inputs of gbd.calc.housingfea.spec the design gives: the
%                          housing, its seats with their loads, the masses, the meshes, the
%                          speeds and blades; the material, the support and the element size
%                          keep the values of the page
%     entry                the trace entry of each value that the trace holds, by input id
%   A blade count the project does not have stays empty, and the page asks for it. An empty
%   result or a run without a design gives a 0x0 array with these fields.

sets = struct('label_tr', {}, 'label_en', {}, 'values', {}, 'entry', {});
P = gbd.arch.parts(res);
if isempty(P.arch)
    return
end
in = res.R.in;
Q = gbd.calc.shared.designPlan(res);
orEmpty = @(x) x(x > 0);                     % a measure the housing does not have stays empty
finite = @(x) x(isfinite(x));
mid = P.shafts(ismember({P.shafts.key}, {'mid', 'idler', 'inter'}));
n_mid = [];
if ~isempty(mid)
    n_mid = mid(1).n;
end
label = {'housingfea_set_rated', 'housingfea_set_limit', 'housingfea_set_rated_reversed', 'housingfea_set_limit_reversed'};
for k = 1:4
    H = gbd.calc.housingfea.designHousing(res, mod(k, 2) == 0, k > 2, Q);
    s = H.seats;
    F = vertcat(s.F);
    seats = [{s.part}; {s.role}; num2cell([[s.x]; [s.y]; [s.D]; [s.B]; [s.z0]; F.'])].';
    masses = [{H.masses.part}; num2cell([[H.masses.m]; [H.masses.z]; [H.masses.Id]])].';
    e = H.meshes;
    meshes = [{e.a}; {e.b}; num2cell([[e.width]; [e.dir]; [e.w]; [e.c]; [e.KHb]; [e.SH]; [e.SF]; [e.f]])].';
    list = {
        'outline',   pageTable('outline', num2cell(H.outline), 4),              'mass'
        'L_mm',      H.L,                                                       ''
        'nose_mm',   orEmpty(H.nose),                                           ''
        'back_mm',   orEmpty(H.back),                                           ''
        'nose_d_mm', orEmpty(H.nose_d),                                         ''
        'joint_mm',  H.joint,                                                   ''
        'plate_mm',  orEmpty(H.plate),                                          ''
        'joint_thread', gbd.cad.plan.jointSize(H.bolt).thread,                  ''
        'rib_n',     orEmpty(ribOf(H, 'n')),                                    ''
        'rib_t_mm',  orEmpty(ribOf(H, 't')),                                    ''
        'rib_L_mm',  orEmpty(ribOf(H, 'L')),                                    ''
        'wall_mm',   H.wall,                                                    'mass'
        'walls',     pageTable('walls', num2cell(reshape(H.walls, [], 1)), 4),  ''
        'seats',     pageTable('seats', seats, size(seats, 1) + 2),             'layout.bearings'
        'masses',    pageTable('masses', masses, size(masses, 1) + 2),          'mass'
        'meshes',    pageTable('meshes', meshes, size(meshes, 1) + 2),          ''
        'SH_min',    in.SH_min,                                                 ''
        'SF_min',    in.SF_min,                                                 ''
        'cpl_type',  H.drive.type,                                              ''
        'cpl_T_Nm',  H.drive.T,                                                 ''
        'cpl_n',     H.drive.n,                                                 ''
        'cpl_z1_mm', finite(H.drive.z1),                                        ''
        'cpl_z2_mm', finite(H.drive.z2),                                        ''
        'nprop_rpm', in.n_prop,                                                 'layout.critical'
        'blades',    H.blades,                                                  'derived.torque'
        'nin_rpm',   in.n_PT,                                                   'layout.critical'
        'nmid_rpm',  n_mid,                                                     'layout.critical'};
    t = gbd.calc.shared.say(label{k}, P.arch);
    traced = ~cellfun(@isempty, list(:, 3));
    sets(k) = struct('label_tr', t{1}, 'label_en', t{2}, 'values', cell2struct(list(:, 2), list(:, 1), 1), ...
        'entry', cell2struct(list(traced, 3), list(traced, 1), 1));
end
end

function x = ribOf(H, name)
% A size of the gussets of the housing, 0 without gussets.
x = 0;
if ~isempty(H.ribs)
    x = H.ribs.(name);
end
end
