function c = takeoffCheck(res, t, q)
%TAKEOFFCHECK Whether the gear and the shaft of a take-off carry the accessory gearbox.
%   c = gbd.agb.takeoffCheck(res, t, q) checks the take-off t, an element of
%   gbd.agb.site(res).takeoffs, under the extra loads q. The design is read, never changed.
%   Fields of q, each 0 when left out:
%     T         torque the accessories take from the shaft [N·m]; read for an idler shaft
%     w         load per face width of an accessory gear on the teeth of t.gears(1) [N/mm]:
%               2000 T/(d b) of that gear. 0 when the accessories have a gear of their own
%               on the shaft
%     M, M_lim  bending moment the drive gear adds to the shaft, at the rated and at the
%               static torque of the accessories [N·m]
%
%   The power of the accessories is taken from the engine, for whose whole power the gears and
%   shafts are sized, so on a single power path no torque in the gearbox rises. What can
%   rise is
%     the first stage  of M3, behind one of its two idler shafts: the output gear takes the
%                      same power from both, so the path of the accessories carries
%                      (P + P_acc)/2 in place of P/2. Its first mesh and the moments of its
%                      idler shaft rise by rise = 1 + T/(2 t.T)
%     the tooth root   a gear that its mesh drives gives its power on with the free flank of
%                      its teeth, which then bend both ways. With a = w/w_main the stress
%                      ratio is R = -1.2 a for the flank of the mesh and -1.2/a for the free
%                      flank, and gbd.agb.secondFlank gives Y_M of each; a = 1 is an idler. A
%                      gear that drives its mesh gives power with the same flank: Y_M = 1
%     the bending      M and M_lim add to the moments of the shaft by magnitude, the worst
%                      direction (legacy shaft_check)
%   c has the fields
%     rise    load of the first mesh over that of the design [-], 1 but for an idler shaft
%     mesh    S_H and S_F_mate: the pitting safety of that mesh and the root safety of its
%             other gear with the raised load, S_H0 without it, limits ([SH_min SF_min]), ok;
%             [] while rise is 1
%     root    R, Y_M, S_F0 (of the design), S_F (of the flank of the mesh), S_F_acc (of the
%             flank under w, NaN without w), limit (SF_min), ok; [] for a take-off without a
%             gear of the gearbox
%     shaft   n_f, n_yield, n_ult and before (the same three without the accessories),
%             limit (nf_min), ok; [] for a floating shaft, which can take no bending
%     ok      true when all that applies is ok; false for bending on a floating shaft
%   An accessory gear on the second gear of an idler shaft is not covered. The factor 1.2 is
%   that of an idler in ISO 6336-3, Annex B, as the earlier T700 study applies it (gd_rate.m).

q = filled(q);
in = res.R.in;
P = gbd.arch.parts(res);
c = struct('rise', 1, 'mesh', [], 'root', [], 'shaft', [], 'ok', true);
if startsWith(t.id, 'idler')
    c.rise = 1 + q.T / (2 * t.T);
end
if ~isempty(t.gears)
    g = t.gears(1);
    if c.rise > 1
        r = P.meshes(strcmp({P.meshes.key}, g.mesh)).ref.r;
        mate = [r.S_F2, r.S_F1];
        c.mesh = struct('S_H0', r.S_H, 'S_H', r.S_H / sqrt(c.rise), 'S_F_mate', mate(g.gear) / c.rise, ...
            'limits', [in.SH_min, in.SF_min], 'ok', false);
        c.mesh.ok = c.mesh.S_H >= in.SH_min && c.mesh.S_F_mate >= in.SF_min;
        c.ok = c.mesh.ok;
    end
    a = q.w / (g.w * c.rise);
    [R, Y_M, Y_acc, S_F_acc] = deal(0, 1, 1, NaN);
    if g.driven && a > 0
        R = -1.2 * a;
        Y_M = gbd.agb.secondFlank(R, g.Y_S);
        Y_acc = gbd.agb.secondFlank(-1.2 / a, g.Y_S);
    end
    if a > 0
        S_F_acc = g.S_F / (c.rise * a) * Y_acc;
    end
    S_F = g.S_F / c.rise * Y_M;
    c.root = struct('R', R, 'Y_M', Y_M, 'S_F0', g.S_F, 'S_F', S_F, 'S_F_acc', S_F_acc, 'limit', in.SF_min, ...
        'ok', S_F >= in.SF_min && ~(S_F_acc < in.SF_min));
    c.ok = c.ok && c.root.ok;
end
if t.floating
    c.ok = c.ok && q.M == 0 && q.M_lim == 0;
    return
end
s = P.shafts(strcmp({P.shafts.key}, t.part));
section = @(k, M, M_lim) shaft_check(s.d_o, s.d_i, s.T, k * s.M_alt + M, k * s.F_a, s.T_lim, ...
    k * s.M_lim + M_lim, k * s.F_a_lim, in);
old = section(1, 0, 0);
new = section(c.rise, q.M, q.M_lim);
c.shaft = struct('n_f', new.n_f, 'n_yield', new.n_yield, 'n_ult', new.n_ult, ...
    'before', [old.n_f, old.n_yield, old.n_ult], 'limit', in.nf_min, 'ok', new.ok);
c.ok = c.ok && new.ok;
end

function q = filled(q)
% The loads with 0 for those left out.
for name = {'T', 'w', 'M', 'M_lim'}
    if ~isfield(q, name{1})
        q.(name{1}) = 0;
    end
end
end
