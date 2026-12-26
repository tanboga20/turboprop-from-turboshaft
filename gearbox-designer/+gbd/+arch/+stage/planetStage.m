function s = planetStage(zs, zp, zr, N, m, b, Ts, ns, in, life)
%PLANETSTAGE Rate one planetary stage, its gears over the mission.
%   s = gbd.arch.stage.planetStage(zs, zp, zr, N, m, b, Ts, ns, in)
%   s = gbd.arch.stage.planetStage(zs, zp, zr, N, m, b, Ts, ns, in, life)
%
%   The inputs are those of planet_stage, and so is s, whose gears are rated with the
%   life factors of gbd.arch.stage.planetLife (life; given by a caller that rates the same
%   stage at several modules, since the module does not change it) instead of one factor for
%   all of them, and with the size factor of their module. The static check and the planet bearing are those of planet_stage.
%   s has one field more, life.

if nargin < 10
    life = gbd.arch.stage.planetLife(zs, zp, zr, N, ns, in);
end
with = in;
with.L10_req = gbd.arch.stage.leastL10(in);     % the life its bearing is held against
s = planet_stage(zs, zp, zr, N, m, b, Ts, ns, with);
k = [1 2];                              % the sun and the planet as gears 1 and 2 of the mesh
if zs > zp
    k = [2 1];                          % planet_stage takes the smaller one as gear 1
end
s.r_sp = gbd.arch.stage.lifeRating(s.r_sp, life, k, m);
s.r_pr = gbd.arch.stage.lifeRating(s.r_pr, life, [2 3], m);
s.S_H_sp = s.r_sp.S_H;
S_F = [s.r_sp.S_F1, s.r_sp.S_F2];
s.S_F_sun = S_F(k == 1);
s.S_F_planet_sp = S_F(k == 2);
s.S_H_ring = s.r_pr.S_H2;
s.S_F_planet_pr = s.r_pr.S_F1;
s.S_F_ring = s.r_pr.S_F2;
s.bearing_ok = s.bearing_ok && s.brg.d_pin > 0;         % a thick rim (planet_rim_m) can leave no room for a pin
s.gears_ok = all(cellfun(@(r) r.S_H >= in.SH_min && min(r.S_F1, r.S_F2) >= in.SF_min, ...
    {s.r_sp, s.rs_sp, s.r_pr, s.rs_pr}));
s.life = life;
end
