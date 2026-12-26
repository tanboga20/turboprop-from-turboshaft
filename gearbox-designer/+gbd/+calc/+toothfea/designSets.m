function sets = designSets(res, which)
%DESIGNSETS The input sets of the tooth root calculator from the meshes of a design.
%   sets = gbd.calc.toothfea.designSets(res) is a struct array with two sets, one per gear,
%   for each external mesh of gbd.arch.parts(res), in its order, each with the fields
%     label_tr, label_en   the label of the mesh, the gear and its tooth number
%     values               the inputs of gbd.calc.toothfea.spec the mesh gives: teeth, module,
%                          pressure and helix angles, face width, zero shifts, the gear
%                          and the torque of gear 1; for a planet its rim, from the root
%                          circle to the bore that is its bearing's outer race, s_R =
%                          (d_p - 2.5 m - D_or)/2
%     entry                the trace entry of each value, by input id: the mesh's entry, the
%                          rim's that of the bearings
%   The planet-ring meshes are left out: the page rates external pairs. An empty result, a run without a design or a design without
%   an external mesh gives a 0x0 array with these fields.
%   gbd.calc.toothfea.designSets(res, 'all') has those of the accessory gearbox (res.agb) behind them.

if nargin < 2
    which = 'reducer';
end
P = gbd.arch.parts(res, which);
sets = struct('label_tr', {}, 'label_en', {}, 'values', {}, 'entry', {});
for m = reshape(P.meshes, 1, [])
    if m.internal
        continue
    end
    v = struct('z1', m.z1, 'z2', m.z2, 'mn_mm', m.mn, 'alphan_deg', m.alpha_n, 'beta_deg', m.beta, ...
        'b_mm', m.b, 'x1', 0, 'x2', 0, 'T1_Nm', m.T1);
    for k = 1:2
        w = v;
        w.gear = sprintf('%d', k);
        names = fieldnames(w);
        entry = cell2struct(repmat({m.entry}, numel(names), 1), names, 1);
        s = planetOf(P, m, k);
        if ~isempty(s)
            w.sR_mm = (s.dp - 2.5 * s.m - s.brg.D_or) / 2;
            entry.sR_mm = 'layout.bearings';
        end
        label = say('toothfea_set', {m.label_tr, m.label_en}, say(sprintf('toothfea_gear%d', k)), ...
            sprintf('%d', m.(sprintf('z%d', k))));
        sets(end + 1) = struct('label_tr', label{1}, 'label_en', label{2}, 'values', w, 'entry', entry); %#ok<AGROW>
    end
end
end

function s = planetOf(P, m, k)
% The stored planetary stage whose planet is gear k of the sun-planet mesh m, [] otherwise.
s = [];
for e = reshape(P.planetary, 1, [])
    planet = 1 + (e.zs <= e.zp);
    if strcmp(e.key, m.entry) && strcmp(m.tag, 'sp') && k == planet
        s = e.ref;
    end
end
end
