function p = drawM1(ax, L)
%DRAWM1 3-D view of an M1 design: offset first stage (helical or spur) and planetary stage.
%   p = gbd.viz.drawM1(ax, L)
%
%   The drawing of M1 in gbd.arch.catalog. L is one design of the M1 search (an
%   rgb_layout output such as res.R.best of gbd.run). The view replaces the content of
%   the axes ax. The propeller axis is the x axis, horizontal, z points up and the
%   offset pinion sits above the propeller axis; the camera looks from the propeller
%   side and slightly from above (view(35, 18)).
%   Every diameter, face width, module and tooth count comes from L (mm):
%     pinion    helical, or spur when the helix angle beta of the first stage
%               (L.s1.g.beta) is 0 (stage1_tooth 'spur'); z_1 teeth, pitch diameter d_1,
%               face width b_1, normal module m_n; its axis lies the centre distance a_1
%               above the propeller axis
%     gear      the tooth of the pinion (the opposite hand when helical), z_2 teeth,
%               pitch diameter d_2, on the propeller axis
%     sun, planet, ring   spur, module m, face width b_2, z_s, z_p and z_r teeth with
%               pitch diameters d_s, d_p, d_r; N planets on the circle of diameter
%               d_s + d_p; the ring transparent, with the outer diameter D_h of the mass
%               model (L.env.D_h)
%     carrier   two transparent plates of diameter d_s + 2 d_p and thickness 0.25 b_2
%               and N planet pins of diameter d_pin (the carrier of the mass model,
%               rgb_mass 'carrier'; L.s2.brg.d_pin)
%     shaft     input shaft (d_o of L.inp.sh), intermediate shaft from the gear to the
%               sun (L.mid.sh), propeller shaft from the carrier (L.prop.sh) with the
%               propeller flange of the mass model (diameter 2 d_o, 20 mm thick)
%   Teeth are drawn as the smooth profile r_pitch + m tanh(3 sin(z theta)), an addendum
%   and a dedendum of about one module, twisted along the face width by the helix angle
%   on the first stage; at beta = 0, a spur first stage, they run straight, as on the
%   planetary stage. Along the axis the parts follow the housing envelope of the
%   mass model, L_g = (b_1 + 60) + (b_2 + 2 t_c + 30) + 200 with t_c = 0.25 b_2
%   (rgb_layout.m:89-92): the first stage in the middle of the first zone, the carrier
%   with the planets in the second (15 mm from each end), the propeller bearings in the
%   third and the flange outside the housing. The shaft lengths are drawing choices.
%   The gears and the cylinders are drawn by the private functions of gbd.viz that every
%   drawing shares (gearPatch, cylinderX; planetaryParts draws the planetary stage, as
%   for gbd.viz.drawM4; setView sets the camera).
%
%   p, as the drawing of every architecture gives it (gbd.arch.catalog), holds
%     parts    the part ids in legend order: pinion, gear, sun, planet, ring, carrier,
%              shaft
%     h        one graphics object of each part, in that order, for a legend
%     counts   counts.planet, the planet count N as text
%     input    [x y z] of the label of the input: above the free end of the input
%              shaft by its radius and 8 mm
%     output   [x y z] of the label of the output: 15 mm below the bottom of the
%              propeller flange rim
%   Every object of a part has the part id as its Tag.
%   The motion of the drawing (kinematics only, from the design's tooth counts; the
%   input shaft turns at +1 about +x):
%     motion   one element per body that turns and per fixed ring (speed 0: its
%              planets mesh with it), which gbd.viz.Animator turns, with the fields
%              part (its part id), role ('input' for the input shaft and what
%              turns with it, 'output' for the propeller shaft and what turns with it,
%              '' for the others), h (every object of the body, a column), centre and
%              pivot ([y z] of its own axis and of the axis its centre turns about, mm),
%              speed (its angular speed about its own axis), orbit (the angular speed of
%              its centre about the pivot, 0 for a fixed axis) and r (its pitch radius,
%              mm; NaN for a body that is no gear)
%     meshes   one element per mesh, with the fields a and b (the indices of its two
%              bodies in motion), internal (true for a planet in its ring) and carrier
%              (the angular speed of the carrier the two axes turn with, 0 for two
%              fixed axes)
%   M1: the pinion with the input shaft at +1; the gear with the intermediate shaft,
%   and the sun, at -z_1/z_2; the planets, the fixed ring and the carrier with the
%   propeller shaft and its flange (the output) as in the private planetaryParts.

t = L.t;  s1 = L.s1;  g1 = s1.g;  s2 = L.s2;
b1 = s1.b;
b2 = s2.b;
tc = 0.25 * b2;                         % carrier plate thickness (rgb_mass 'carrier')

% axial positions [mm], from the input wall of the housing
xStage1 = 30;                           % first stage in its zone of b_1 + 60
zone2 = b1 + 60;
xPlateA = zone2 + 15;                   % carrier zone b_2 + 2 t_c + 30
xPlanets = xPlateA + tc;
xPlateB = xPlanets + b2;
xFlange = L.env.L_g + 30;               % outside the housing

C = struct('pinion', [0.88 0.56 0.22], 'gear', [0.60 0.66 0.76], 'sun', [0.90 0.70 0.30], ...
    'planet', [0.40 0.62 0.88], 'ring', [0.70 0.72 0.78], 'carrier', [0.50 0.55 0.62], ...
    'shaft', [0.55 0.58 0.63]);

cla(ax);
hold(ax, 'on');
h = gobjects(1, 7);                     % one object of each part, in the order of parts
wGear = -t.z1 / t.z2;                  % the gear, the intermediate shaft and the sun
[h(1), pinion] = gearPatch(ax, [0, g1.a], xStage1, g1.d1 / 2, s1.mn, t.z1, b1, g1.beta, C.pinion, 'pinion');
[h(2), gear] = gearPatch(ax, [0, 0], xStage1, g1.d2 / 2, s1.mn, t.z2, b1, -g1.beta, C.gear, 'gear');
[h(3:6), stage, meshes] = planetaryParts(ax, t, s2, xPlateA, L.env.D_h, C, wGear, 3);
[~, inShaft] = cylinderX(ax, [0, g1.a], -60, zone2, L.inp.sh.d_o / 2, C.shaft, 1, 'shaft');
[~, midShaft] = cylinderX(ax, [0, 0], 10, xPlanets + b2, L.mid.sh.d_o / 2, C.shaft, 1, 'shaft');
[h(7), propShaft] = cylinderX(ax, [0, 0], xPlateB + tc, xFlange, L.prop.sh.d_o / 2, C.shaft, 1, 'shaft');
[~, flange] = cylinderX(ax, [0, 0], xFlange, xFlange + 20, L.prop.sh.d_o, C.shaft, 1, 'shaft');
p = struct('parts', {{'pinion', 'gear', 'sun', 'planet', 'ring', 'carrier', 'shaft'}}, 'h', h, ...
    'counts', struct('planet', sprintf('%d', t.N)), ...
    'input', [-60, 0, g1.a + L.inp.sh.d_o / 2 + 8], ...     % above the input shaft end
    'output', [xFlange + 10, 0, -L.prop.sh.d_o - 15]);      % below the flange rim
carrier = numel(stage);
stage(carrier).role = 'output';
stage(carrier).h = [stage(carrier).h; propShaft; flange];
p.motion = [motionBody('pinion', 'input', [pinion; inShaft], [0, g1.a], 1, g1.d1 / 2), ...
    motionBody('gear', '', [gear; midShaft], [0, 0], wGear, g1.d2 / 2), stage];
p.meshes = [gearMesh(1, 2, false, 0), meshes];

setView(ax);
end
