function h = planetaryParts(ax, t, s, x0, D_h, C)
%PLANETARYPARTS One planetary stage of a 3-D view: its sun, planets, ring and carrier.
%   h = planetaryParts(ax, t, s, x0, D_h, C) draws into ax, on the x axis, the planetary
%   stage of the tooth set t (zs, zp, zr, N) sized as s (the planet_stage output: m, b,
%   ds, dp, dr and the pin diameter brg.d_pin), its carrier starting at x0: the first
%   carrier plate from x0, 0.25 b thick (rgb_mass 'carrier'), the sun and the N planets
%   on the circle of diameter ds + dp over the face width b after it, then the second
%   plate; the planet pins of diameter d_pin through both plates; the transparent ring
%   with the outer diameter D_h of the mass model; the transparent plates of diameter
%   ds + 2 dp. C holds the colours of the parts (fields sun, planet, ring, carrier and
%   shaft, that of the pins). h holds one object of each part, in the order sun, planet,
%   ring, carrier, and every object has its part as its Tag. gbd.viz.drawM4 draws its
%   stage with it, gbd.viz.drawM2 each of its two.

b = s.b;
tc = 0.25 * b;                          % carrier plate thickness (rgb_mass 'carrier')
rc = (s.ds + s.dp) / 2;                 % planet centre radius
xPlanets = x0 + tc;
xPlateB = xPlanets + b;
h = gobjects(1, 4);
h(1) = gearPatch(ax, [0, 0], xPlanets, s.ds / 2, s.m, t.zs, b, 0, C.sun, 'sun');
for k = 0:t.N - 1
    th = pi / 2 + pi / t.N + 2 * pi * k / t.N;
    planet = gearPatch(ax, rc * [cos(th), sin(th)], xPlanets, s.dp / 2, s.m, t.zp, b, 0, C.planet, 'planet');
    cylinderX(ax, rc * [cos(th), sin(th)], x0, xPlateB + tc, s.brg.d_pin / 2, C.shaft, 1, 'carrier');
    if k == 0
        h(2) = planet;
    end
end
h(3) = ringPatch(ax, xPlanets, s.dr / 2, s.m, t.zr, b, D_h / 2, C.ring, 'ring');
h(4) = cylinderX(ax, [0, 0], x0, x0 + tc, (s.ds + 2 * s.dp) / 2, C.carrier, 0.35, 'carrier');
cylinderX(ax, [0, 0], xPlateB, xPlateB + tc, (s.ds + 2 * s.dp) / 2, C.carrier, 0.35, 'carrier');
end
