function p = stageParts(t, s, in)
% The parts of a sized planetary stage in the rough mass model (legacy rgb_mass, as
% rgb_layout takes them for the planetary stage of M1): the sun, the N planets with
% their rollers, the ring with its outer diameter D_h and the carrier with its plate
% thickness t_c [kg, mm].
p.sun = rgb_mass('sun', in, s.ds, s.b);
p.planets = t.N * s.m_planet;
[p.ring, p.D_h] = rgb_mass('ring', in, s.dr, s.m, s.b);
[p.carrier, p.t_c] = rgb_mass('carrier', in, s.ds, s.dp, s.brg.d_pin, t.N, s.b);
end
