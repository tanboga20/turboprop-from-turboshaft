function R = madeRing(res)
%MADERING The ring gears of a design as they are made: how much shorter their teeth are.
%   R = gbd.calc.planetary.madeRing(res), res a gbd.run result, has one element per planetary
%   stage of the design whose ring is made with shorter teeth than the full addendum of the
%   search (gbd.calc.planetary.ringTip); 1x0 without one:
%     label_tr, label_en   the stage
%     several              true for a design with two planetary stages
%     da_full, da          tip diameter with the full addendum and as made [mm]
%     cut                  what comes off the addendum, (da - da_full)/2 [mm]
%     SH_full, SH, SH_min  pitting safety of the planet-ring mesh with either, and the least
%                          one of the design
%     SF_full, SF, SF_min  the same for the tooth root, the smaller of planet and ring
%   The mesh is rated as the design rates it, with the tip diameter and the contact ratio of
%   the ring that is made (gbd.calc.planetary.rateRing).

R = gbd.calc.shared.ofDesign('made_ring', res, @made);
end

function R = made(res)
R = reshape(struct('label_tr', {}, 'label_en', {}, 'several', {}, 'da_full', {}, 'da', {}, 'cut', {}, ...
    'SH_full', {}, 'SH', {}, 'SH_min', {}, 'SF_full', {}, 'SF', {}, 'SF_min', {}), 1, 0);
P = gbd.arch.parts(res);
sets = gbd.calc.planetary.designSets(res);
base = gbd.calc.defaults(gbd.calc.planetary.spec());
for k = 1:numel(sets)
    p = base;
    for id = fieldnames(sets(k).values).'
        p.(id{1}) = sets(k).values.(id{1});
    end
    full = p.m_mm * (p.zr - 2);
    da = gbd.calc.planetary.ringTip(p.zp, p.zr, p.m_mm, p.alphan_deg);
    if da <= full
        continue
    end
    L = gbd.calc.planetary.legacyInputs(p);
    q = P.planetary(k).ref;
    pair = struct('z1', p.zp, 'z2', p.zr, 'mn', p.m_mm, 'alpha_n', p.alphan_deg, 'beta', 0, 'b', p.b_mm, ...
        'x1', 0, 'x2', 0, 'internal', true, 'haP', 1, 'hfP', 1.25, 'rhofP', 0.38, 'aw', [], ...
        'da1', [], 'da2', da);
    [~, r] = gbd.calc.planetary.rateRing(q.g_pr, gbd.calc.gearpair.geometry(pair), ...
        p.Ts_Nm / p.Np * p.zp / p.zs, q.n_p_rel, L);
    R(end + 1) = struct('label_tr', P.planetary(k).label_tr, 'label_en', P.planetary(k).label_en, ...
        'several', numel(sets) > 1, 'da_full', full, 'da', da, 'cut', (da - full) / 2, ...
        'SH_full', q.r_pr.S_H, 'SH', r.S_H, 'SH_min', p.SHmin, ...
        'SF_full', min(q.r_pr.S_F1, q.r_pr.S_F2), 'SF', min(r.S_F1, r.S_F2), 'SF_min', p.SFmin); %#ok<AGROW>
end
end
