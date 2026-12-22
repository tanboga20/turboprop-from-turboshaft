function p = drawM4(ax, L)
%DRAWM4 3-D view of an M4 design: the single planetary stage on the propeller axis.
%   p = gbd.viz.drawM4(ax, L)
%
%   The drawing of M4 in gbd.arch.catalog. L is one design of the M4 run (res.R.best of
%   gbd.run, or an element of R.best_N). The view replaces the content of the axes ax.
%   The propeller axis is the x axis, horizontal, z points up; the engine output shaft
%   lies on the same axis (coaxial); the camera looks from the propeller side and
%   slightly from above (view(35, 18)), as in gbd.viz.drawM1.
%   Every diameter, face width, module and tooth count comes from L (mm):
%     sun, planet, ring   spur, module m, face width b_1, z_s, z_p and z_r teeth with
%               pitch diameters d_s, d_p, d_r (L.s); N planets on the circle of diameter
%               d_s + d_p; the ring transparent, with the outer diameter D_h of the mass
%               model (L.env.D_h)
%     carrier   two transparent plates of diameter d_s + 2 d_p and thickness 0.25 b_1
%               and N planet pins of diameter d_pin (the carrier of the mass model,
%               rgb_mass 'carrier'; L.s.brg.d_pin)
%     shaft     the input shaft, the quill shaft of the run, L.quill.L long and ending
%               at the far face of the sun (d_o of L.quill.sh), and the propeller shaft
%               from the carrier (L.prop.sh) with the propeller flange of the mass model
%               (diameter 2 d_o, 20 mm thick)
%   Teeth are drawn as the smooth profile r_pitch + m tanh(3 sin(z theta)), straight
%   along the face width. Along the axis the parts follow the housing envelope of the
%   mass model, L_g = (b_1 + 2 t_c + 30) + 200 with t_c = 0.25 b_1: the carrier with the
%   planets in the first zone (15 mm from each end), the propeller bearings in the
%   second and the flange outside the housing; the input shaft enters the housing from
%   the engine side. The parts are drawn by the private functions of gbd.viz that every
%   drawing shares (planetaryParts draws the stage, as for each stage of gbd.viz.drawM2,
%   with gearPatch, ringPatch and cylinderX; setView sets the camera).
%
%   p, as the drawing of every architecture gives it (gbd.arch.catalog), holds
%     parts    the part ids in legend order: sun, planet, ring, carrier, shaft
%     h        one graphics object of each part, in that order, for a legend
%     counts   counts.planet, the planet count N as text
%     input    [x y z] of the label of the input: above the free end of the input
%              shaft, 8 mm above the outer diameter D_h of the ring (the input shaft
%              lies on the axis behind the stage, which would hide a label nearer to it)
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
%   M4: the stage as in the private planetaryParts; the sun with the input shaft at +1,
%   the carrier with the propeller shaft and its flange at z_s/(z_s + z_r) (the
%   output).

t = L.t;  s = L.s;
b = s.b;
tc = 0.25 * b;                          % carrier plate thickness (rgb_mass 'carrier')

% axial positions [mm], from the input wall of the housing
xPlateA = 15;                           % carrier zone b_1 + 2 t_c + 30
xPlanets = xPlateA + tc;
xPlateB = xPlanets + b;
xInput = xPlanets + b - L.quill.L;      % the free end of the input shaft
xFlange = L.env.L_g + 30;               % outside the housing

C = struct('sun', [0.90 0.70 0.30], 'planet', [0.40 0.62 0.88], 'ring', [0.70 0.72 0.78], ...
    'carrier', [0.50 0.55 0.62], 'shaft', [0.55 0.58 0.63]);

cla(ax);
hold(ax, 'on');
h = gobjects(1, 5);                     % one object of each part, in the order of parts
[h(1:4), stage, meshes] = planetaryParts(ax, t, s, xPlateA, L.env.D_h, C, 1, 1);
[~, quill] = cylinderX(ax, [0, 0], xInput, xPlanets + b, L.quill.sh.d_o / 2, C.shaft, 1, 'shaft');
[h(5), propShaft] = cylinderX(ax, [0, 0], xPlateB + tc, xFlange, L.prop.sh.d_o / 2, C.shaft, 1, 'shaft');
[~, flange] = cylinderX(ax, [0, 0], xFlange, xFlange + 20, L.prop.sh.d_o, C.shaft, 1, 'shaft');
p = struct('parts', {{'sun', 'planet', 'ring', 'carrier', 'shaft'}}, 'h', h, ...
    'counts', struct('planet', sprintf('%d', t.N)), ...
    'input', [xInput, 0, L.env.D_h / 2 + 8], ...             % above the input shaft end, clear of the ring
    'output', [xFlange + 10, 0, -L.prop.sh.d_o - 15]);       % below the flange rim
n = numel(stage);
stage(1).role = 'input';
stage(1).h = [stage(1).h; quill];
stage(n).role = 'output';
stage(n).h = [stage(n).h; propShaft; flange];
p.motion = stage;
p.meshes = meshes;

setView(ax);
end
