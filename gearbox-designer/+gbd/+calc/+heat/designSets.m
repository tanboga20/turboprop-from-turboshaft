function sets = designSets(res)
%DESIGNSETS The input sets of the heat treatment calculator from the gears of a design.
%   sets = gbd.calc.heat.designSets(res): two sets per mesh of gbd.arch.parts(res), its
%   smaller gear first, each with the fields label_tr, label_en, values and entry (the trace
%   entry of each value, that of the mesh). The values: the treatment and the quality of the
%   steel the design took for the gear, its module, the thickness of its tooth at the tip (a
%   ring has the shorter teeth of gbd.calc.planetary.ringTip), the contact of
%   gbd.prod.meshLoad and the grinding stock the production plan takes for this gear
%   (gbd.prod.grindStock; 0 for a nitrided one). An empty result, a run without a design or a design without meshes
%   gives a 0x0 array with these fields.

sets = struct('label_tr', {}, 'label_en', {}, 'values', {}, 'entry', {});
P = gbd.arch.parts(res);
for m = reshape(P.meshes, 1, [])
    g = m.ref.g;
    z = [g.z1, g.z2];
    d = [g.d1, g.d2];
    da = [g.da1, g.da2];
    if g.internal
        da(2) = gbd.calc.planetary.ringTip(g.z1, g.z2, g.mn, m.alpha_n);
    end
    for i = 1:2
        c = gbd.prod.meshLoad(m, i);
        G = struct('z', z(i), 'mn', g.mn, 'alpha_n', m.alpha_n, 'beta', m.beta, 'x', 0, 'da', da(i), ...
            'internal', g.internal && i == 2);
        v = struct('heat_process', c.heat, 'heat_quality', c.quality, 'mn_mm', g.mn, ...
            'san_mm', gbd.prod.tipThickness(G), 'p0_MPa', c.p0, 'R_mm', c.R, ...
            'E_GPa', 2 * (1 - 0.3^2) * c.E / 1000, 'stock_mm', stockOf(c, g.mn, d(i), m.alpha_n, G));
        label = gbd.calc.shared.say('heat_set_label', {m.label_tr, m.label_en}, z(i));
        names = fieldnames(v);
        sets(end + 1) = struct('label_tr', label{1}, 'label_en', label{2}, 'values', v, ...
            'entry', cell2struct(repmat({m.entry}, numel(names), 1), names, 1)); %#ok<AGROW>
    end
end
end

function s = stockOf(c, mn, d, alpha_n, G)
% The grinding stock [mm] of a gear with the depth the app proposes for it.
s = 0;
if strcmp(c.heat, 'carburize')
    D = gbd.prod.caseDesign(struct('process', c.heat, 'contact', 'tooth', 'quality', c.quality, 'mn', mn, ...
        'san', gbd.prod.tipThickness(G), 'p0', c.p0, 'R', c.R, 'E', c.E, 'k', 2, 'HV', NaN, 'core', NaN, ...
        'depth_lo', [], 'depth_hi', [], 'stock', 0, 'T_C', NaN, 'Cs', NaN, 'C0', NaN, 'why', {{}}));
    s = gbd.prod.grindStock(d, alpha_n, D.depth_lo).take;
end
end
