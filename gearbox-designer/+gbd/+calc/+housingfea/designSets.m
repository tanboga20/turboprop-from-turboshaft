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
if isfield(res, 'detail') && isstruct(res.detail)    % a thicker housing pulls its liners along: 1 to 4 s
    res = gbd.size.withRunning(res);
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
cast = gbd.mat.physics(in, 'housing');
hot = gbd.calc.housingfea.strengthAt(gbd.calc.housingfea.hotWall(res), gbd.calc.housingfea.alloyOf(res));
label = {'housingfea_set_rated', 'housingfea_set_limit', 'housingfea_set_rated_reversed', 'housingfea_set_limit_reversed'};
for k = 1:4
    H = gbd.calc.housingfea.designHousing(res, mod(k, 2) == 0, k > 2, Q);
    s = H.seats;
    F = vertcat(s.F);
    seats = [{s.part}; {s.role}; num2cell([[s.x]; [s.y]; [s.D]; [s.B]; [s.z0]; F.'; vertcat(s.steel).'; [s.play]; [s.spread]])].';
    masses = [{H.masses.part}; num2cell([[H.masses.m]; [H.masses.z]; [H.masses.Id]])].';
    e = H.meshes;
    meshes = [{e.a}; {e.b}; num2cell([[e.width]; [e.dir]; [e.w]; [e.c]; [e.KHb]; [e.SH]; [e.SF]; [e.f]; [e.helix]; [e.crown]; [e.KHb_made]])].';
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
        'wall_rear_mm',  own(H, 'rear', 'shell'),                               ''
        'wall_front_mm', own(H, 'front', 'shell'),                              ''
        'wall_nose_mm',  own(H, 'nose', 'shell'),                               ''
        'wall_tip_mm',   own(H, 'tip', 'nose'),                                 ''
        'wall_hub_mm',   own(H, 'hub', 'shell'),                                ''
        'walls',     pageTable('walls', num2cell(reshape(H.walls, [], 1)), 4),  ''
        'seats',     pageTable('seats', seats, size(seats, 1) + 2),             'layout.bearings'
        'masses',    pageTable('masses', masses, size(masses, 1) + 2),          'mass'
        'meshes',    pageTable('meshes', meshes, size(meshes, 1) + 2),          ''
        'SH_min',    in.SH_min,                                                 ''
        'SF_min',    in.SF_min,                                                 ''
        'KAv',       H.KAv,                                                     ''
        'crown_um',  crownOf(res),                                              ''
        'rest_um',   restOf(res) / H.KAv,                                       ''
        'cpl_type',  H.drive.type,                                              ''
        'cpl_T_Nm',  H.drive.T,                                                 ''
        'cpl_n',     H.drive.n,                                                 ''
        'cpl_z1_mm', finite(H.drive.z1),                                        ''
        'cpl_z2_mm', finite(H.drive.z2),                                        ''
        'E_MPa',     cast.E,                                                    ''
        'nu',        cast.nu,                                                   ''
        'rho_kgm3',  cast.rho,                                                  'mass'
        'cpl_k',     finite(H.drive.k),                                         ''
        'cpl_angle_mrad', angleOf(H.drive),                                     ''
        'pl_mount',  mountOf(H.drive, 'kind'),                                  ''
        'pl_k1',     mountOf(H.drive, 'k1'),                                    ''
        'pl_k2',     mountOf(H.drive, 'k2'),                                    ''
        'pl_M_Nm',   mountOf(H.drive, 'M'),                                     ''
        'nprop_rpm', in.n_prop,                                                 'layout.critical'
        'blades',    H.blades,                                                  'derived.torque'
        'nin_rpm',   in.n_PT,                                                   'layout.critical'
        'nmid_rpm',  n_mid,                                                     'layout.critical'
        'Rp_MPa',    floor(hot.Rp_MPa),                                         ''
        'Rm_MPa',    floor(hot.Rm_MPa),                                         ''
        'Sa_MPa',    lifeOf(k, hot),                                            ''};
    t = gbd.calc.shared.say(label{k}, P.arch);
    traced = ~cellfun(@isempty, list(:, 3));
    sets(k) = struct('label_tr', t{1}, 'label_en', t{2}, 'values', cell2struct(list(:, 2), list(:, 1), 1), ...
        'entry', cell2struct(list(traced, 3), list(traced, 1), 1));
end
end

function x = lifeOf(k, hot)
% The amplitude the casting bears over the life [MPa]; the limit load comes too seldom for it.
x = [];
if mod(k, 2) == 1
    x = hot.amplitude;
end
end

function x = own(H, zone, follows)
% The thickness of a zone [mm], [] where it is the one it follows (gbd.cad.plan.thickness).
x = H.thick.(zone);
if x == H.thick.(follows)
    x = [];
end
end

function x = ribOf(H, name)
% A size of the gussets of the housing, 0 without gussets.
x = 0;
if ~isempty(H.ribs)
    x = H.ribs.(name);
end
end

function x = angleOf(drive)
% The tilt a joint of the coupling may take [mrad]: 1 for crowned splines (the default of the page).
x = drive.angle;
if isnan(x)
    x = 1;
end
end

function x = mountOf(drive, name)
% What the page takes of the mount of the planets; planets that stand rigidly have no numbers.
m = drive.mount;
rigid = isempty(m) || ~all(isfinite(m.k));
switch name
    case 'kind'
        x = 'rigid';
        if ~rigid
            x = m.kind;
        end
    case 'M'
        x = [];
        if ~rigid
            x = m.M * drive.T / m.T;                 % the friction grows with the load
        end
    otherwise
        x = [];
        if ~rigid
            x = m.k(str2double(name(2)));
        end
end
end

function um = restOf(res)
% The tilt that the carrier of the propeller shaft leaves its planets at the load of their rating, after the helix
% correction [µm], 0 while it has not been found (gbd.calc.carrierfea.sizeCarriers).
um = 0;
if isfield(res, 'detail') && isstruct(res.detail) && isfield(res.detail, 'carriers') && ~isempty(res.detail.carriers)
    um = abs(res.detail.carriers(end).rest_um);
end
end

function um = crownOf(res)
% The crown the planets of the design are made with [µm], [] while it has none.
um = [];
if isfield(res, 'detail') && isstruct(res.detail) && isfield(res.detail, 'crown_um')
    um = res.detail.crown_um;
end
end
