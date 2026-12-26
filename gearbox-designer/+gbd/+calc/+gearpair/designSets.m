function sets = designSets(res, which)
%DESIGNSETS The input sets of the gear pair calculator from the meshes of a design.
%   sets = gbd.calc.gearpair.designSets(res) is a struct array with one set per mesh of
%   gbd.arch.parts(res), in its order, each with the fields
%     label_tr, label_en   the label of the mesh
%     values               the inputs of gbd.calc.gearpair.spec the mesh gives: the pair
%                          type, teeth, module, pressure and helix angles, face width,
%                          zero shifts, the torque and speed of gear 1, the rating
%                          factors f and the static ones f_st, the static load factor,
%                          the safeties asked for, the speed limit and the design's root
%                          method
%     entry                the trace entry of each value, by input id: the mesh's entry
%   A factor the mesh's factor struct leaves out takes the value iso6336_lite takes for
%   it (gear 2's life factors those of gear 1, f_ZCa 1). An empty result, a run without
%   a design or a design without meshes gives a 0x0 array with these fields.
%   gbd.calc.gearpair.designSets(res, 'all') has those of the accessory gearbox (res.agb) behind them.

if nargin < 2
    which = 'reducer';
end
P = gbd.arch.parts(res, which);
sets = struct('label_tr', {}, 'label_en', {}, 'values', {}, 'entry', {});
for k = 1:numel(P.meshes)
    m = P.meshes(k);
    f = m.f;
    fs = m.f_st;
    type = 'external';
    if m.internal
        type = 'internal';
    end
    v = struct('pair_type', type, 'z1', m.z1, 'z2', m.z2, 'mn_mm', m.mn, ...
        'alphan_deg', m.alpha_n, 'beta_deg', m.beta, 'b_mm', m.b, 'x1', 0, 'x2', 0, ...
        'T1_Nm', m.T1, 'n1_rpm', m.n1, 'KA', f.KA, 'Kv', f.Kv, 'KHb', f.KHb, 'KHa', f.KHa, ...
        'Kgam', f.Kgam, 'Kst', m.K_st, 'ZE', f.ZE, 'sHlim1_MPa', f.sHlim1, ...
        'sHlim2_MPa', f.sHlim2, 'sFlim1_MPa', f.sFlim1, 'sFlim2_MPa', f.sFlim2, ...
        'YM1', f.YM1, 'YM2', f.YM2, 'ZNT1', f.ZNT, 'ZNT2', fieldOr(f, 'ZNT2', f.ZNT), ...
        'YNT1', f.YNT, 'YNT2', fieldOr(f, 'YNT2', f.YNT), 'ZNTst1', fs.ZNT, ...
        'ZNTst2', fieldOr(fs, 'ZNT2', fs.ZNT), 'YNTst1', fs.YNT, ...
        'YNTst2', fieldOr(fs, 'YNT2', fs.YNT), 'ZLvR', f.ZLvR, 'fZCa', fieldOr(f, 'fZCa', 1), ...
        'SHmin', m.SH_min, 'SFmin', m.SF_min, 'SHminst', m.SH_min_st, ...
        'SFminst', m.SF_min_st, 'vmax_ms', m.v_max, 'root_method', 'design');
    names = fieldnames(v);
    entry = cell2struct(repmat({m.entry}, numel(names), 1), names, 1);
    sets(k) = struct('label_tr', m.label_tr, 'label_en', m.label_en, 'values', v, 'entry', entry);
end
end

function x = fieldOr(s, name, fallback)
% The field name of s, fallback when s has none.
x = fallback;
if isfield(s, name)
    x = s.(name);
end
end
