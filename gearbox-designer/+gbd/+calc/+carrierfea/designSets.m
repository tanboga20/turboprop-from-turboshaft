function sets = designSets(res)
%DESIGNSETS The input sets of the planet carrier tool from the stages of a design.
%   sets = gbd.calc.carrierfea.designSets(res) is a struct array with one set per planetary
%   stage of gbd.arch.parts(res), in its order. Each set has the fields
%     label_tr, label_en   the label of the stage
%     values               the inputs of gbd.calc.carrierfea.spec the stage gives
%     entry                the trace entry of each value that the trace holds, by input id
%   From the design come the teeth, module, face width, the torque of the carrier (that of
%   the sun times 1 + z_r/z_s) and the load factors. The carrier is the one the app draws
%   (gbd.cad.partPlan): its plates with their thickness, the room between them, its bores, its pins and
%   what carries it, the bore of plate B or the rim of a coupling with thin discs. The mass model of
%   the search has a simpler one. The posts stay empty: the page takes the room between the planets, as
%   the drawing does. For flexible pins (gbd.calc.housingfea.flexPin) the pin is its seat in plate B, and what
%   core and sleeve give back of the slope is that of the flexible pin at the load of the page.
%   K_Hβ is the one that uses up what the rating of the stage has left, with the sun as with the ring
%   as it is made (gbd.calc.housingfea.allowedK). The helix correction is that of the design,
%   res.detail.carriers (gbd.calc.carrierfea.sizeCarriers), or 0 while it is not known.
%   E and nu come from the alloy of the carrier where that is no steel (gbd.mat.put).
%   An empty result, a run without a design or a design without a planetary stage gives a
%   0x0 array with these fields.

P = gbd.arch.parts(res);
sets = struct('label_tr', {}, 'label_en', {}, 'values', {}, 'entry', {});
if isempty(P.planetary)
    return
end
made = gbd.calc.shared.designPlan(res);
rings = gbd.calc.planetary.madeRing(res);
known = [];
if isfield(res, 'detail') && isstruct(res.detail) && isfield(res.detail, 'carriers')
    known = res.detail.carriers;
end
for k = 1:numel(P.planetary)
    q = P.planetary(k);
    f = q.in.f;
    tag = '';
    if numel(P.planetary) > 1
        tag = sprintf('%d', k);
    end
    c = paramsOf(made, ['carrier' tag]);
    pin = paramsOf(made, ['planet_pin' tag]);
    T = q.Ts * (1 + q.zr / q.zs);
    v = struct('zs', q.zs, 'zp', q.zp, 'Np', q.N, 'm_mm', q.m, 'alphan_deg', q.in.alpha_n, 'b_mm', q.b, ...
        'dpin_mm', c.d_pin, 'dbore_mm', pin.bore, 'tA_mm', c.plate_t, 'tB_mm', c.plate_t, ...
        'gap_mm', (c.plate_gap - q.b) / 2, 'Dc_mm', c.plate_d, 'dA_mm', c.d_sun_bore, 'dB_mm', c.d_hub, ...
        'post_w_mm', [], 'post_t_mm', [], 'clear_mm', gbd.cad.rule('running_clearance'), ...
        'dboss_mm', [], 'seat_mm', [], 'back_mrad', 0, 'dHi_mm', [], 'dHo_mm', [], ...
        'T_Nm', T, 'Kgam', q.Kgam, 'KA', f.KA, 'Kv', f.Kv, 'KHb', allowed(q, rings), 'corr_um', 0);
    if isfield(q.in, 'carrier_E')           % no steel (gbd.mat.put)
        [v.E_MPa, v.nu] = deal(q.in.carrier_E, q.in.carrier_nu);
    end
    if isfield(c, 'boss_d')
        flex = made.layout.mount.flex;
        F = 1000 * T / (q.N * c.pin_circle_d / 2) * q.Kgam;       % on one pin, as the page has it
        [v.tB_mm, v.dboss_mm, v.seat_mm] = deal(c.plate_b_t, c.boss_d, c.pin_seat_L);
        v.back_mrad = flex.slope(1) * F / flex.P;
    end
    if k == numel(P.planetary) && isfield(made.layout, 'coupling') && isstruct(made.layout.coupling)
        ring = gbd.cad.plan.rimRing(made.layout.coupling);
        if ~isempty(ring)
            [v.dHi_mm, v.dHo_mm] = deal(2 * ring(1), 2 * ring(2));
        end
    end
    if numel(known) >= k && isfinite(known(k).corr_um)
        v.corr_um = abs(known(k).corr_um);
    end
    entry = struct();
    for id = {'zs', 'zp', 'Np', 'm_mm', 'alphan_deg', 'b_mm', 'T_Nm', 'Kgam', 'KA', 'Kv', 'KHb'}
        entry.(id{1}) = q.entry;
    end
    sets(k) = struct('label_tr', q.label_tr, 'label_en', q.label_en, 'values', v, 'entry', entry);
end

    function K = allowed(q, rings)
        % the least of the two meshes
        K = Inf;
        for key = {'_sp', '_pr'}
            e = P.meshes(strcmp({P.meshes.key}, [q.key key{1}]));
            [SH, SF] = deal(e.ref.r.S_H, min(e.ref.r.S_F1, e.ref.r.S_F2));
            r = rings(strcmp({rings.label_en}, q.label_en));
            if strcmp(key{1}, '_pr') && ~isempty(r)
                [SH, SF] = deal(r.SH, r.SF);
            end
            K = min(K, gbd.calc.housingfea.allowedK(q.in.f.KHb, SH, SF, e.SH_min, e.SF_min));
        end
    end
end

function v = paramsOf(P, id)
% The sizes of a part of the plan by their names.
p = P.parts(strcmp({P.parts.id}, id)).params;
v = cell2struct(reshape({p.value}, [], 1), reshape({p.name}, [], 1), 1);
end
