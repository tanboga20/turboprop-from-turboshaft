function p = drawM2(ax, L)
%DRAWM2 3-D view of an M2 design: the two planetary stages on the propeller axis.
%   p = gbd.viz.drawM2(ax, L)
%
%   The drawing of M2 in gbd.arch.catalog. L is one design of the M2 run (res.R.best of
%   gbd.run, or an element of R.best_N). The view replaces the content of the axes ax.
%   The propeller axis is the x axis, horizontal, z points up; the engine output shaft
%   lies on the same axis (coaxial); the camera looks from the propeller side and
%   slightly from above (view(35, 18)), as in gbd.viz.drawM1 and gbd.viz.drawM4.
%   Every diameter, face width, module and tooth count comes from L (mm):
%     sun, planet, ring   each stage k spur, module m, face width b_k, its tooth counts
%               (L.tk) and pitch diameters (L.sk); N_k planets on the circle of diameter
%               d_s + d_p; each ring transparent, with the outer diameter of the mass
%               model (L.env.D_h1, L.env.D_h2)
%     carrier   for each stage two transparent plates of diameter d_s + 2 d_p and
%               thickness 0.25 b_k, and N_k planet pins of diameter d_pin (the carrier
%               of the mass model, rgb_mass 'carrier')
%     shaft     the input shaft, the quill shaft of the run, L.quill.L long and ending at
%               the far face of the first sun; the intermediate shaft, L.inter.L long,
%               from the output plate of the first carrier to the far face of the second
%               sun; the propeller shaft from the second carrier (L.prop.sh) with the
%               propeller flange of the mass model (diameter 2 d_o, 20 mm thick)
%   Along the axis the parts follow the housing envelope of the mass model, L_g =
%   (b_1 + 2 t_c1 + 30) + (b_2 + 2 t_c2 + 30) + 200 with t_ck = 0.25 b_k: the first
%   stage in the first zone and the second in the second (each carrier 15 mm from the
%   ends of its zone), the propeller bearings in the third and the flange outside the
%   housing; the input shaft enters the housing from the engine side. Each stage is drawn
%   by the private planetaryParts, the shafts by cylinderX; setView sets the camera.
%
%   p, as the drawing of every architecture gives it (gbd.arch.catalog), holds
%     parts    the part ids in legend order: sun, planet, ring, carrier, shaft
%     h        one graphics object of each part, in that order, for a legend (those of
%              the first stage, and the propeller shaft)
%     counts   counts.planet, the planet counts of both stages as text, '3 + 5'
%     input    [x y z] of the label of the input: above the free end of the input
%              shaft, 8 mm above the larger outer diameter of the two rings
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
%   M2: each stage as in the private planetaryParts; the first sun with the input
%   shaft at +1, the first carrier with the intermediate shaft and the second sun at
%   its speed, the second carrier with the propeller shaft and its flange (the
%   output).

[t1, t2, s1, s2] = deal(L.t1, L.t2, L.s1, L.s2);

% axial positions [mm], from the input wall of the housing
zone1 = s1.b + 2 * 0.25 * s1.b + 30;    % the first stage zone b_1 + 2 t_c1 + 30
x1 = 15;                                % the first carrier
x2 = zone1 + 15;                        % the second carrier
xSun1 = x1 + 0.25 * s1.b;               % the faces of the suns and planets
xSun2 = x2 + 0.25 * s2.b;
xInput = xSun1 + s1.b - L.quill.L;      % the free end of the input shaft
xMid = xSun2 + s2.b - L.inter.L;        % the output plate of the first carrier
xProp = xSun2 + s2.b + 0.25 * s2.b;     % the output plate of the second carrier
xFlange = L.env.L_g + 30;               % outside the housing

C = struct('sun', [0.90 0.70 0.30], 'planet', [0.40 0.62 0.88], 'ring', [0.70 0.72 0.78], ...
    'carrier', [0.50 0.55 0.62], 'shaft', [0.55 0.58 0.63]);

cla(ax);
hold(ax, 'on');
h = gobjects(1, 5);                     % one object of each part, in the order of parts
[h(1:4), stage1, meshes1] = planetaryParts(ax, t1, s1, x1, L.env.D_h1, C, 1, 1);
n1 = numel(stage1);
[~, stage2, meshes2] = planetaryParts(ax, t2, s2, x2, L.env.D_h2, C, stage1(n1).speed, n1 + 1);
[~, quill] = cylinderX(ax, [0, 0], xInput, xSun1 + s1.b, L.quill.sh.d_o / 2, C.shaft, 1, 'shaft');
[~, inter] = cylinderX(ax, [0, 0], xMid, xSun2 + s2.b, L.inter.sh.d_o / 2, C.shaft, 1, 'shaft');
[h(5), propShaft] = cylinderX(ax, [0, 0], xProp, xFlange, L.prop.sh.d_o / 2, C.shaft, 1, 'shaft');
[~, flange] = cylinderX(ax, [0, 0], xFlange, xFlange + 20, L.prop.sh.d_o, C.shaft, 1, 'shaft');
p = struct('parts', {{'sun', 'planet', 'ring', 'carrier', 'shaft'}}, 'h', h, ...
    'counts', struct('planet', sprintf('%d + %d', t1.N, t2.N)), ...
    'input', [xInput, 0, max(L.env.D_h1, L.env.D_h2) / 2 + 8], ...   % above the input shaft end, clear of the rings
    'output', [xFlange + 10, 0, -L.prop.sh.d_o - 15]);               % below the flange rim
stage1(1).role = 'input';
stage1(1).h = [stage1(1).h; quill];
stage1(n1).h = [stage1(n1).h; inter];
n2 = numel(stage2);
stage2(n2).role = 'output';
stage2(n2).h = [stage2(n2).h; propShaft; flange];
p.motion = [stage1, stage2];
p.meshes = [meshes1, meshes2];

setView(ax);
end
