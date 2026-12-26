function p = stageParts(t, s, in)
% What a pair takes from a sized planetary stage: the mass of its sun, the disc of the critical
% speed of the sun's shaft [kg], the outer diameter D_h of its ring and the thickness t_c of
% its carrier plates [mm] (rgb_mass, as rgb_layout takes them for the stage of M1).
p.sun = rgb_mass('sun', in, s.ds, s.b);
[~, p.D_h] = gbd.arch.stage.ringMass(in, s.dr, s.m, s.b);
[~, p.t_c] = rgb_mass('carrier', in, s.ds, s.dp, s.brg.d_pin, t.N, s.b);
end
