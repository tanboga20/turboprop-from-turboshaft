function k = ringWidth(res, id)
%RINGWIDTH How much wider the ring gears of a finished design get with another steel.
%   k = gbd.mat.ringWidth(res, id) for a gbd.run result with a design: every planet-ring mesh of the
%   reducer is rated again (ISO 6336, iso6336_lite) with the strength and the life curve the
%   ring has with the grade id (gbd.mat.put), at the rated torque over the mission and in the static
%   check. k is the largest of
%     (SH_min / S_H)^2    the contact stress falls with the root of the face width
%     SF_min / S_F        the root stress of the ring falls with the face width
%   and at least 1: the width of a stage follows from its sun, its planets and their bearings too, so
%   a stronger ring alone makes no design lighter. NaN without a planetary stage.

k = NaN;
in = gbd.mat.put(res.R.in, struct('ring', id));
P = gbd.arch.parts(res);
for m = P.meshes(strcmp({P.meshes.tag}, 'pr'))
    f = m.f;
    [f.sHlim2, f.sFlim2] = deal(in.ring_sHlim, in.ring_sFlim);
    life = gbd.arch.stage.gearLife(m.in, m.life.rate, {m.life.steel{1}, gbd.arch.stage.ringSteel(in)});
    r = iso6336_lite(m.ref.g, m.T1, m.n1, gbd.arch.stage.lifeFactors(f, life, [1 2]));
    f = m.f_st;
    [f.sHlim2, f.sFlim2] = deal(in.ring_sHlim, in.ring_sFlim);
    [f.ZNT2, f.YNT2] = deal(in.ring_ZNT_static, in.ring_YNT_static);
    rs = iso6336_lite(m.ref.g, m.K_st * m.T1, m.n1, f);
    k = max([k, 1, (m.SH_min / min(r.S_H, rs.S_H))^2, m.SF_min / min(r.S_F2, rs.S_F2)]);
end
end
