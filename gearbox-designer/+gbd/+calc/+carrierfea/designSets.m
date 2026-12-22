function sets = designSets(res)
%DESIGNSETS The input sets of the planet carrier tool from the stages of a design.
%   sets = gbd.calc.carrierfea.designSets(res) is a struct array with one set per planetary
%   stage of gbd.arch.parts(res), in its order. Each set has the fields
%     label_tr, label_en   the label of the stage
%     values               the inputs of gbd.calc.carrierfea.spec the stage gives
%     entry                the trace entry of each value that the trace holds, by input id
%   From the design come the teeth, module, face width, the torque of the carrier (that of
%   the sun times 1 + z_r/z_s), the load factors, the pin diameter (for a plain planet
%   bearing the bearing's diameter: the pin is its journal) and the bore of plate B, the
%   outer diameter of the shaft the carrier drives (the propeller shaft of the last
%   planetary stage, the intermediate shaft of an earlier one).
%   The carrier itself is that of the mass model (legacy rgb_mass, 'carrier'): plates of
%   0.25 b that stand b apart, an outer diameter of d_s + 2 d_p, a pin bore of 0.5 d_pin. The
%   mass model has no posts; their sizes stay empty, so the page takes the room between the
%   planets. Plate A's bore lets the sun through: its tip diameter and twice the clearance of
%   the page. The helix correction is 0: the design has none. The clearance and the elastic
%   constants keep the page's values.
%   An empty result, a run without a design or a design without a planetary stage gives a
%   0x0 array with these fields.

P = gbd.arch.parts(res);
sets = struct('label_tr', {}, 'label_en', {}, 'values', {}, 'entry', {});
if isempty(P.planetary)
    return
end
S = gbd.calc.carrierfea.spec();
c = S.inputs(strcmp({S.inputs.id}, 'clear_mm')).default;
for k = 1:numel(P.planetary)
    q = P.planetary(k);
    f = q.in.f;
    out = 'prop';
    if k < numel(P.planetary)
        out = 'inter';
    end
    shaft = P.shafts(strcmp({P.shafts.key}, out));
    v = struct('zs', q.zs, 'zp', q.zp, 'Np', q.N, 'm_mm', q.m, 'alphan_deg', q.in.alpha_n, 'b_mm', q.b, ...
        'dpin_mm', q.ref.brg.d_pin, 'dbore_mm', 0.5 * q.ref.brg.d_pin, 'tA_mm', 0.25 * q.b, ...
        'tB_mm', 0.25 * q.b, 'gap_mm', 0, 'Dc_mm', q.ref.ds + 2 * q.ref.dp, ...
        'dA_mm', q.m * (q.zs + 2) + 2 * c, 'dB_mm', shaft.d_o, 'post_w_mm', [], 'post_t_mm', [], ...
        'T_Nm', q.Ts * (1 + q.zr / q.zs), 'Kgam', q.Kgam, 'KA', f.KA, 'Kv', f.Kv, 'KHb', f.KHb, ...
        'corr_um', 0);
    entry = struct();
    for id = {'zs', 'zp', 'Np', 'm_mm', 'alphan_deg', 'b_mm', 'T_Nm', 'Kgam', 'KA', 'Kv', 'KHb'}
        entry.(id{1}) = q.entry;
    end
    for id = {'dbore_mm', 'tA_mm', 'tB_mm', 'gap_mm', 'Dc_mm'}
        entry.(id{1}) = 'mass';
    end
    entry.dpin_mm = 'layout.bearings';
    entry.dB_mm = shaft.entry;
    sets(k) = struct('label_tr', q.label_tr, 'label_en', q.label_en, 'values', v, 'entry', entry);
end
end
