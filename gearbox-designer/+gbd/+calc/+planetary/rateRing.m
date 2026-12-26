function [g, r, rs] = rateRing(g, G, Tp, nrel, L)
%RATERING The planet-ring mesh of a stage rated again with the ring's own tip diameter.
%   [g, r, rs] = gbd.calc.planetary.rateRing(g, G, Tp, nrel, L)
%     g      the mesh of planet_stage (g_pr)
%     G      gbd.calc.gearpair.geometry with the ring's tip: its tip diameter and contact
%            ratio replace those of g, nothing else changes
%     Tp     the torque on a planet in one mesh, T_s/N z_p/z_s [N m]
%     nrel   the speed of the planet in the carrier [rpm]
%     L      the sizing inputs (gbd.calc.planetary.legacyInputs)
%   The life factors are those of gbd.arch.stage.gearLife for a planet and the ring, whose
%   load cycles in a minute are nrel and N nrel z_p/z_r.
%   r is the rating at the rated torque, with the size factor of the tooth root, rs the static
%   one at K_over times it, both by iso6336_lite with the factors planet_stage gives the mesh.

g.da2 = G.da2;
g.eps_alpha = G.eps_alpha;
f = L.f;
life = gbd.arch.stage.gearLife(L, nrel * [1, L.N_list * g.z1 / g.z2], {'case', gbd.arch.stage.ringSteel(L)});
f = gbd.arch.stage.lifeFactors(f, life, [1 2]);
f.Kgam = L.Kgam;
f.YM1 = L.YM_planet;
f.sHlim2 = L.ring_sHlim;
f.sFlim2 = L.ring_sFlim;
fs = f;
fs.ZNT = L.ZNT_static;
fs.YNT = L.YNT_static;
fs.ZNT2 = L.ring_ZNT_static;
fs.YNT2 = L.ring_YNT_static;
r = iso6336_lite(g, Tp, nrel, f);
Y_X = gbd.calc.shared.sizeFactor(g.mn);
[r.S_F1, r.S_F2] = deal(r.S_F1 * Y_X, r.S_F2 * Y_X);
rs = iso6336_lite(g, L.K_over * Tp, nrel, fs);
end
