function [h, motion, meshes] = planetaryParts(ax, t, s, x0, D_h, C, ws, first)
%PLANETARYPARTS One planetary stage of a 3-D view: its sun, planets, ring and carrier.
%   h = planetaryParts(ax, t, s, x0, D_h, C) draws into ax, on the x axis, the planetary
%   stage of the tooth set t (zs, zp, zr, N) sized as s (the planet_stage output: m, b,
%   ds, dp, dr and the pin diameter brg.d_pin), its carrier starting at x0: the first
%   carrier plate from x0, 0.25 b thick (rgb_mass 'carrier'), the sun and the N planets
%   on the circle of diameter ds + dp over the face width b after it, then the second
%   plate; the planet pins of diameter d_pin through both plates; the transparent ring
%   with the outer diameter D_h of the mass model; the transparent plates of diameter
%   ds + 2 dp. C holds the colours of the parts (fields sun, planet, ring, carrier and
%   shaft, that of the pins). With plain planet bearings (gbd.arch.stage.isPlain) each
%   planet also has the bush of its bearing, a sleeve on the pin that shows a little on
%   both faces of the planet, and turns with it; its wall and that overhang are drawing
%   choices, as the lining is not sized. h holds one object of each part, in the order sun, planet,
%   ring, carrier, and every object has its part as its Tag. gbd.viz.drawM1 draws its
%   planetary stage with it, gbd.viz.drawM4 its stage and gbd.viz.drawM2 each of its two.
%   [h, motion, meshes] = planetaryParts(ax, t, s, x0, D_h, C, ws, first) also gives the
%   motion of the stage with its sun turning at ws (the input shaft +1), its bodies
%   numbered from first in the motion of the drawing: the sun, the N planets, the fixed
%   ring (speed 0: the planets mesh with it) and the carrier with its plates and pins,
%   all with the role '' (motionBody); the carrier turns at w_c = ws z_s/(z_s + z_r)
%   (ring fixed, carrier output) and each planet at w_c - (ws - w_c) z_s/z_p about its
%   own axis, its centre at w_c about the stage's axis. meshes holds, for each planet,
%   its mesh with the sun and its internal mesh with the ring, both with the carrier
%   speed w_c (gearMesh).

BRONZE = [0.72 0.45 0.20];               % the colour of a lined bush
b = s.b;
tc = 0.25 * b;                          % carrier plate thickness (rgb_mass 'carrier')
rc = (s.ds + s.dp) / 2;                 % planet centre radius
xPlanets = x0 + tc;
xPlateB = xPlanets + b;
h = gobjects(1, 4);
[h(1), sun] = gearPatch(ax, [0, 0], xPlanets, s.ds / 2, s.m, t.zs, b, 0, C.sun, 'sun');
planets = cell(1, t.N);
centres = zeros(t.N, 2);
pins = gobjects(0, 1);
for k = 0:t.N - 1
    th = pi / 2 + pi / t.N + 2 * pi * k / t.N;
    centres(k + 1, :) = rc * [cos(th), sin(th)];
    [planet, planets{k + 1}] = gearPatch(ax, centres(k + 1, :), xPlanets, s.dp / 2, s.m, t.zp, b, 0, ...
        C.planet, 'planet');
    [~, pin] = cylinderX(ax, centres(k + 1, :), x0, xPlateB + tc, s.brg.d_pin / 2, C.shaft, 1, 'carrier');
    pins = [pins; pin]; %#ok<AGROW>
    if gbd.arch.stage.isPlain(s.brg)
        [~, bush] = cylinderX(ax, centres(k + 1, :), xPlanets - 0.4 * tc, xPlateB + 0.4 * tc, ...
            0.53 * s.brg.d_pin, BRONZE, 1, 'planet');
        planets{k + 1} = [planets{k + 1}; bush];
    end
    if k == 0
        h(2) = planet;
    end
end
[h(3), ring] = ringPatch(ax, xPlanets, s.dr / 2, s.m, t.zr, b, D_h / 2, C.ring, 'ring');
[h(4), plateA] = cylinderX(ax, [0, 0], x0, x0 + tc, (s.ds + 2 * s.dp) / 2, C.carrier, 0.35, 'carrier');
[~, plateB] = cylinderX(ax, [0, 0], xPlateB, xPlateB + tc, (s.ds + 2 * s.dp) / 2, C.carrier, 0.35, 'carrier');
if nargout < 2
    return
end
wc = ws * t.zs / (t.zs + t.zr);
wp = wc - (ws - wc) * t.zs / t.zp;
motion = motionBody('sun', '', sun, [0 0], ws, s.ds / 2);
for k = 1:t.N
    motion(1 + k) = motionBody('planet', '', planets{k}, centres(k, :), wp, s.dp / 2, [0 0], wc);
end
motion(t.N + 2) = motionBody('ring', '', ring, [0 0], 0, s.dr / 2);
motion(t.N + 3) = motionBody('carrier', '', [plateA; plateB; pins], [0 0], wc, NaN);
iSun = first;
iRing = first + t.N + 1;
meshes = gearMesh(iSun, first + 1, false, wc);
for k = 1:t.N
    meshes(2 * k - 1) = gearMesh(iSun, first + k, false, wc);
    meshes(2 * k) = gearMesh(first + k, iRing, true, wc);
end
end
