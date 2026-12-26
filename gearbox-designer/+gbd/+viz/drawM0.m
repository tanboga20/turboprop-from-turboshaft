function p = drawM0(ax, L)
%DRAWM0 3-D view of an M0 design: a single offset helical stage, the gear on the propeller shaft.
%   p = gbd.viz.drawM0(ax, L)
%
%   The drawing of M0 in gbd.arch.catalog. L is one design of the M0 run (R.best of
%   gbd.arch.m0.run, res.R.best of gbd.run). The view replaces the content of the axes
%   ax. The propeller axis is the x axis, horizontal, z points up and the pinion sits
%   above the propeller axis; the camera looks from the propeller side and slightly from
%   above (view(35, 18)).
%   Every diameter, face width, module and tooth count comes from L (mm):
%     pinion    helical, z_1 teeth, pitch diameter d_1, face width b, normal module m_n,
%               helix angle beta of the stage (L.s.g); its axis lies the centre distance a
%               above the propeller axis
%     gear      helical of the opposite hand, z_2 teeth, pitch diameter d_2, on the
%               propeller axis
%     shaft     the input shaft (d_o of L.inp.sh) through the pinion, the propeller shaft
%               (L.prop.sh) through the gear, with the propeller flange of the mass model
%               (diameter 2 d_o, 20 mm thick)
%   Teeth are drawn as the smooth profile r_pitch + m tanh(3 sin(z theta)), an addendum
%   and a dedendum of about one module, twisted along the face width by the helix angle.
%   Along the axis the parts follow the housing envelope of the mass model,
%   L_g = (b + 60) + 200 (L.env.L_g): the stage 30 mm into the first zone, the propeller
%   bearings in the second and the flange outside the housing. The shaft lengths are
%   drawing choices. The gears and the cylinders are drawn by the private functions of
%   gbd.viz that every drawing shares (gearPatch, cylinderX; setView sets the camera).
%
%   p, as the drawing of every architecture gives it (gbd.arch.catalog), holds
%     parts    the part ids in legend order: pinion, gear, shaft
%     h        one graphics object of each part, in that order, for a legend
%     counts   struct() (no part names a count)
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
%   M0: the pinion with the input shaft at +1, the gear with the propeller shaft and
%   its flange at -z_1/z_2 (the output); one external mesh.

s = L.s;  g = s.g;  b = s.b;
xStage = 30;                            % the stage in its zone of b + 60
zone = b + 60;
xFlange = L.env.L_g + 30;               % outside the housing
C = struct('pinion', [0.88 0.56 0.22], 'gear', [0.60 0.66 0.76], 'shaft', [0.55 0.58 0.63]);

cla(ax);
hold(ax, 'on');
h = gobjects(1, 3);                     % one object of each part, in the order of parts
[h(1), pinion] = gearPatch(ax, [0, g.a], xStage, g.d1 / 2, s.mn, L.t.z1, b, g.beta, C.pinion, 'pinion');
[h(2), gear] = gearPatch(ax, [0, 0], xStage, g.d2 / 2, s.mn, L.t.z2, b, -g.beta, C.gear, 'gear');
[~, inShaft] = cylinderX(ax, [0, g.a], -60, zone, L.inp.sh.d_o / 2, C.shaft, 1, 'shaft');
[h(3), propShaft] = cylinderX(ax, [0, 0], 0, xFlange, L.prop.sh.d_o / 2, C.shaft, 1, 'shaft');
[~, flange] = cylinderX(ax, [0, 0], xFlange, xFlange + 20, L.prop.sh.d_o, C.shaft, 1, 'shaft');
p = struct('parts', {{'pinion', 'gear', 'shaft'}}, 'h', h, 'counts', struct(), ...
    'input', [-60, 0, g.a + L.inp.sh.d_o / 2 + 8], ...      % above the input shaft end
    'output', [xFlange + 10, 0, -L.prop.sh.d_o - 15]);      % below the flange rim
p.motion = [motionBody('pinion', 'input', [pinion; inShaft], [0, g.a], 1, g.d1 / 2), ...
    motionBody('gear', 'output', [gear; propShaft; flange], [0, 0], -L.t.z1 / L.t.z2, g.d2 / 2)];
p.meshes = gearMesh(1, 2, false, 0);

setView(ax);
end
