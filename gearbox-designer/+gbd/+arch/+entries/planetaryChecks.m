function checks = planetaryChecks(s, in, v_max)
%PLANETARYCHECKS The checks of a sized planetary stage, as its stage entry lists them.
%   checks = gbd.arch.entries.planetaryChecks(s, in, v_max)
%
%   s is the legacy planet_stage output of a planetary stage, in the legacy-form inputs
%   and v_max its pitch line speed limit [m/s]. checks (gbd.trace.check) are, in turn: the
%   post gap g_post >= post_gap_min; for the sun-planet (sp) and the planet-ring (pr)
%   mesh the contact and root safeties S_H, S_F,1 and S_F,2 at the rated torque and in
%   the static check (,st) against SH_min and SF_min; the pitch line speed v_sp <= v_max.
%   gbd.arch.entries.planetaryStage checks a stage with them, and gbd.arch.m2.run compares
%   the second stage at two loads by them.

checks = gbd.trace.check('g_post', s.gap, '>=', in.post_gap_min);
mesh = {'sp', s.r_sp, s.rs_sp; 'pr', s.r_pr, s.rs_pr};
for j = 1:2
    [k, r, rs] = mesh{j, :};
    checks = [checks
              gbd.trace.check(['S_H,' k],          r.S_H,   '>=', in.SH_min)
              gbd.trace.check(['S_F,1,' k],        r.S_F1,  '>=', in.SF_min)
              gbd.trace.check(['S_F,2,' k],        r.S_F2,  '>=', in.SF_min)
              gbd.trace.check(['S_H,' k ',st'],    rs.S_H,  '>=', in.SH_min)
              gbd.trace.check(['S_F,1,' k ',st'],  rs.S_F1, '>=', in.SF_min)
              gbd.trace.check(['S_F,2,' k ',st'],  rs.S_F2, '>=', in.SF_min)]; %#ok<AGROW>
end
checks = [checks; gbd.trace.check('v_sp', s.r_sp.v, '<=', v_max)];
end
