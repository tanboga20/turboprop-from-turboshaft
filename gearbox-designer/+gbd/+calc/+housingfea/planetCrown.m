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
%     mesh    per mesh and sense the mating part ('mid', 'sun' for one without bearings, or
%             'ring1'), f [µm] with the crown, K_g, the face load factor of the tilt alone
%             without a crown, K_c, the whole one with it, SH and SF, the safety factors that
%             are left; worst, true for the same meshes with the gaps of the bearings at the worst ends
%             of their ranges (gbd.calc.housingfea.worstGaps), where they need less
%     SH_min, SF_min   the ones asked for
%     ok      whether all of them are kept
%     width, tilt      what else would have to change (gbd.calc.housingfea.correction)
%     part    the id of the planet in the part plan
%     X, M    what gbd.calc.housingfea.crownFor needs to do it again: another mount or coupling
%             in X takes about a second, without a new solution of the housing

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
M = struct('f', {}, 'w', {}, 'c', {}, 'KHb', {}, 'KHb_made', {}, 'SH', {}, 'SF', {}, 'over', {}, 'least', {});
mesh = struct('mate', {}, 'f', {}, 'K_g', {}, 'K_c', {}, 'SH', {}, 'SF', {}, 'worst', {});
X = [];
for k = [1 3]
    for f = {'seats', 'meshes', 'cpl_T_Nm', 'pl_M_Nm', 'KAv'}
        in.(f{1}) = sets(k).values.(f{1});
    end
    out = gbd.calc.housingfea.compute(in);
    if ~isfield(out, 'tilt') || isempty(out.tilt)
        return
    end
    X = [X, out.tilt]; %#ok<AGROW>
    rows = find(strcmp(in.meshes.a, 'prop') & ~isfinite(in.meshes.dir_deg));
    ring = startsWith(in.meshes.b(rows), 'ring');
    for j = [reshape(rows(~ring), 1, []), reshape(rows(ring), 1, [])]        % the order of out.tilt
        e = in.meshes(j, :);
        K = out.rows(strcmp({out.rows.id}, sprintf('KHb%d', j)));
        f = out.rows(strcmp({out.rows.id}, sprintf('f%d', j)));
        M(end + 1) = struct('f', f.value, 'w', e.w_Nmm, 'c', e.c_gb, 'KHb', e.KHb, 'KHb_made', e.KHb_made, 'SH', e.SH, 'SF', e.SF, ...
            'over', in.KAv, 'least', []); %#ok<AGROW>
        mesh(end + 1) = struct('mate', e.b{1}, 'f', f.value, 'K_g', K.value, 'K_c', NaN, 'SH', NaN, 'SF', NaN, ...
            'worst', false); %#ok<AGROW>
    end
    W = out.tilt_worst;                              % the same meshes with the gaps at the ends of their ranges
    n = numel(M);
    for i = 1:numel(W.X)
        X = [X, W.X(i)]; %#ok<AGROW>
        for j = 1:size(W.f, 2)
            [M(end + 1), mesh(end + 1)] = deal(M(n - size(W.f, 2) + j), mesh(n - size(W.f, 2) + j)); %#ok<AGROW>
            [M(end).f, M(end).least] = deal(W.f(i, j), gbd.audit.limit('teeth_tilted', 'W') * [1 1]);
            [mesh(end).f, mesh(end).K_g, mesh(end).worst] = deal(W.f(i, j), NaN, true);
        end
    end
end
c = gbd.calc.housingfea.crownFor(X, M, in.SH_min, in.SF_min);
for j = 1:numel(M)
    [mesh(j).f, mesh(j).K_c, mesh(j).SH, mesh(j).SF] = deal(c.f(j), c.K(j), c.SH(j), c.SF(j));
end
c = struct('um', c.um, 'mesh', mesh, 'SH_min', in.SH_min, 'SF_min', in.SF_min, 'ok', c.ok, ...
    'width', c.width, 'tilt', c.tilt, 'part', Q.layout.crown.part, 'X', X, 'M', M);
end

function tf = ofDesign(in, own)
% Whether the inputs in hold the housing and the joint of the design own; the loads may be those
% of any of its sets.
ids = {'outline', 'L_mm', 'nose_mm', 'back_mm', 'nose_d_mm', 'joint_mm', 'plate_mm', 'wall_mm', 'joint_thread', 'rib_n', ...
    'rib_t_mm', 'rib_L_mm', 'walls', 'cpl_type', 'cpl_z1_mm', 'cpl_z2_mm', 'cpl_k', 'pl_mount', 'pl_k1', 'pl_k2'};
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
