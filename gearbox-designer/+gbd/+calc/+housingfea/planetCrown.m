function c = planetCrown(res, in)
%PLANETCROWN The crown the planets of the last stage of a design are made with.
%   c = gbd.calc.housingfea.planetCrown(res): res a gbd.run result with a design. The housing
%   of its CAD plan is computed at the rated load with the moment of the propeller in both
%   senses (gbd.calc.housingfea.designSets, the first and the third), which takes one to two
%   minutes; the last housing is kept, so that a second call is quick.
%   c = gbd.calc.housingfea.planetCrown(res, in): in the inputs of the page of the housing
%   tool. Its assumptions on material, support, mesh and friction count. c is [] when its
%   housing is not that of the design.
%
%   c is [] without planets that drive the propeller (M0, M3) and where the housing cannot be
%   computed. Fields of c:
%     um      the crown at both ends of the teeth [µm], rounded up to whole µm: the one that
%             leaves the teeth most of their safety over both senses, with the sun where its
%             shaft has bearings and with the ring
%     mesh    per mesh and sense the mating part ('mid' or 'ring1'), f [µm], K_g without and
%             K_c with the crown, SH and SF, the safety factors that are left with it
%     SH_min, SF_min   the ones asked for
%     ok      whether all of them are kept
%     width, tilt      what else would have to change (gbd.calc.housingfea.correction)
%     part    the id of the planet in the part plan

c = [];
Q = gbd.cad.partPlan(res);
if strcmp(Q.layout.crown.state, 'none')
    return
end
S = gbd.calc.housingfea.spec();
sets = gbd.calc.housingfea.designSets(res);
if nargin < 2
    in = gbd.calc.defaults(S);
    for f = reshape(fieldnames(sets(1).values), 1, [])
        in.(f{1}) = sets(1).values.(f{1});
    end
elseif ~ofDesign(in, sets(1).values)
    return
end
M = struct('f', {}, 'w', {}, 'c', {}, 'KHb', {}, 'SH', {}, 'SF', {});
mesh = struct('mate', {}, 'f', {}, 'K_g', {}, 'K_c', {}, 'SH', {}, 'SF', {});
for k = [1 3]
    for f = {'seats', 'meshes', 'cpl_T_Nm'}
        in.(f{1}) = sets(k).values.(f{1});
    end
    out = gbd.calc.housingfea.compute(in);
    e = in.meshes(strcmp(in.meshes.a, 'prop') & ~isfinite(in.meshes.dir_deg), :);
    rows = find(strcmp(in.meshes.a, 'prop') & ~isfinite(in.meshes.dir_deg));
    for j = 1:height(e)
        f = out.rows(strcmp({out.rows.id}, sprintf('f%d', rows(j))));
        if isempty(f)
            return
        end
        K = out.rows(strcmp({out.rows.id}, sprintf('KHb%d', rows(j))));
        M(end + 1) = struct('f', f.value, 'w', e.w_Nmm(j), 'c', e.c_gb(j), 'KHb', e.KHb(j), ...
            'SH', e.SH(j), 'SF', e.SF(j)); %#ok<AGROW>
        mesh(end + 1) = struct('mate', e.b{j}, 'f', f.value, 'K_g', K.value, 'K_c', NaN, 'SH', NaN, 'SF', NaN); %#ok<AGROW>
    end
end
r = gbd.calc.housingfea.correction(M, in.SH_min, in.SF_min);
um = ceil(r.crown - 1e-6);
ok = true;
for j = 1:numel(M)
    K = gbd.calc.housingfea.crownedLoad(M(j).f, M(j).w, M(j).c, um);
    share = M(j).KHb / (M(j).KHb + K - 1);
    [mesh(j).K_c, mesh(j).SH, mesh(j).SF] = deal(K, M(j).SH * sqrt(share), M(j).SF * share);
    ok = ok && mesh(j).SH >= in.SH_min && mesh(j).SF >= in.SF_min;
end
c = struct('um', um, 'mesh', mesh, 'SH_min', in.SH_min, 'SF_min', in.SF_min, 'ok', ok, ...
    'width', r.width, 'tilt', r.tilt, 'part', Q.layout.crown.part);
end

function tf = ofDesign(in, own)
% Whether the inputs in hold the housing and the joint of the design own; the loads may be those
% of any of its sets.
ids = {'outline', 'L_mm', 'nose_mm', 'back_mm', 'nose_d_mm', 'joint_mm', 'plate_mm', 'wall_mm', 'joint_thread', 'rib_n', ...
    'rib_t_mm', 'rib_L_mm', 'walls', 'cpl_type', 'cpl_z1_mm', 'cpl_z2_mm'};
place = {'part', 'role', 'x_mm', 'y_mm', 'D_mm', 'B_mm', 'z0_mm'};
tf = isstruct(in) && isscalar(in) && all(isfield(in, [ids, {'seats', 'meshes', 'SH_min', 'SF_min'}])) ...
    && all(cellfun(@(f) isequaln(plain(in.(f)), plain(own.(f))), ids)) ...
    && istable(in.seats) && all(ismember(place, in.seats.Properties.VariableNames)) ...
    && isequaln(plain(in.seats(:, place)), plain(own.seats(:, place)));
end

function x = plain(x)
% A table as a cell, without the texts of its page.
if istable(x)
    x = table2cell(x);
end
end
