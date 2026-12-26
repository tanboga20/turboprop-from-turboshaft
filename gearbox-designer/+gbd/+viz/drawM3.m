function p = drawM3(ax, L)
%DRAWM3 3-D view of an M3 design: the input pinion, two idler shafts and the output gear on the propeller shaft.
%   p = gbd.viz.drawM3(ax, L)
%
%   The drawing of M3 in gbd.arch.catalog. L is one design of the M3 run (R.best of
%   gbd.arch.m3.run, res.R.best of gbd.run). The view replaces the content of the axes
%   ax. The propeller axis is the x axis, horizontal, z points up and the input pinion
%   sits the offset e above the propeller axis; the two idlers lie at ±y on either side
%   of the vertical plane of the two axes (L.g of gbd.arch.m3.offset: the idler axes at
%   [±a_1 sin α, e − a_1 cos α], a_1 the centre distance of the first stage). The camera
%   looks from the propeller side and slightly from above (view(35, 18)).
%   Every diameter, face width, module and tooth count comes from L (mm):
%     pinion        the input pinion, spur, z_1 teeth, pitch diameter d_1, face width b_1,
%                   module m_n,1 (L.s1)
%     idler_gear    the gears of the two idler shafts, z_2 teeth, pitch diameter d_2,
%                   face width b_1, in the plane of the input pinion
%     idler_pinion  the pinions of the two idler shafts, z_3 teeth, pitch diameter d_3,
%                   face width b_2, module m_n,2 (L.s2), the gap between the idler gear
%                   and its pinion that of the idler shaft model (L.idler: the span L_mid
%                   and the places x_2, x_3 of the gear and the pinion)
%     gear          the output gear, z_4 teeth, pitch diameter d_4, on the propeller axis
%                   in the plane of the idler pinions
%     shaft         the input shaft (d_o of L.inp.sh) from its free end to its second
%                   bearing, the idler shafts (L.idler.sh) between their bearings, the
%                   propeller shaft (L.prop.sh) through the output gear, with the
%                   propeller flange of the mass model (diameter 2 d_o, 20 mm thick)
%   Teeth are drawn as the smooth profile r_pitch + m tanh(3 sin(z theta)), an addendum
%   and a dedendum of about one module. Along the axis the first stage lies 30 mm into
%   the housing, as in the drawing of M0; the bearings of the input and idler shafts sit
%   where their spans (L.inp.L, L.idler.L) place them, and the propeller flange outside
%   the housing of the mass model (L.env.L_g + 30). The free length of the input shaft
%   is a drawing choice. The gears and the cylinders are drawn by the private functions
%   of gbd.viz that every drawing shares (gearPatch, cylinderX; setView sets the camera).
%
%   p, as the drawing of every architecture gives it (gbd.arch.catalog), holds
%     parts    the part ids in legend order: pinion, idler_gear, idler_pinion, gear, shaft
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
%   M3: the pinion with the input shaft at +1; on each idler shaft the idler gear (with
%   the shaft) and the idler pinion at -z_1/z_2; the output gear with the propeller
%   shaft and its flange at (z_1/z_2)(z_3/z_4) (the output); four external meshes.

[s1, s2, g, t] = deal(L.s1, L.s2, L.g, L.t);
[b1, b2] = deal(s1.b, s2.b);
x1 = 30;                                % the first stage, 30 mm into the housing
xc = x1 + b1 / 2;                       % the mid-plane of the input pinion and the idler gears
x0 = xc - L.idler.x(1);                 % the first bearing of the idler shafts
x2 = x0 + L.idler.x(2) - b2 / 2;        % the second stage, where the idler shaft model puts it
xFlange = L.env.L_g + 30;               % outside the housing
Q = [g.y, g.e - s1.g.a * cos(g.alpha)]; % the idler at Q+, [y z]
C = struct('pinion', [0.88 0.56 0.22], 'idler_gear', [0.40 0.62 0.88], 'idler_pinion', [0.90 0.70 0.30], ...
    'gear', [0.60 0.66 0.76], 'shaft', [0.55 0.58 0.63]);

cla(ax);
hold(ax, 'on');
h = gobjects(1, 5);                     % one object of each part, in the order of parts
wIdler = -t.z1 / t.z2;                 % the idler shafts
[h(1), pinion] = gearPatch(ax, [0, g.e], x1, s1.g.d1 / 2, s1.mn, t.z1, b1, s1.g.beta, C.pinion, 'pinion');
idlers = cell(1, 2);                    % the bodies of each idler shaft
for side = [1, -1]                      % the idlers at Q+ and Q-
    c = [side * Q(1), Q(2)];
    [h(2), idlerGear] = gearPatch(ax, c, x1, s1.g.d2 / 2, s1.mn, t.z2, b1, -s1.g.beta, C.idler_gear, 'idler_gear');
    [h(3), idlerPinion] = gearPatch(ax, c, x2, s2.g.d1 / 2, s2.mn, t.z3, b2, s2.g.beta, C.idler_pinion, 'idler_pinion');
    [~, idlerShaft] = cylinderX(ax, c, x0, x0 + L.idler.L, L.idler.sh.d_o / 2, C.shaft, 1, 'shaft');
    idlers{(3 - side) / 2} = [motionBody('idler_gear', '', [idlerGear; idlerShaft], c, wIdler, s1.g.d2 / 2), ...
        motionBody('idler_pinion', '', idlerPinion, c, wIdler, s2.g.d1 / 2)];
end
[h(4), gear] = gearPatch(ax, [0, 0], x2, s2.g.d2 / 2, s2.mn, t.z4, b2, -s2.g.beta, C.gear, 'gear');
[~, inShaft] = cylinderX(ax, [0, g.e], -60, xc + L.inp.L / 2, L.inp.sh.d_o / 2, C.shaft, 1, 'shaft');
[h(5), propShaft] = cylinderX(ax, [0, 0], x2 - 30, xFlange, L.prop.sh.d_o / 2, C.shaft, 1, 'shaft');
[~, flange] = cylinderX(ax, [0, 0], xFlange, xFlange + 20, L.prop.sh.d_o, C.shaft, 1, 'shaft');
p = struct('parts', {{'pinion', 'idler_gear', 'idler_pinion', 'gear', 'shaft'}}, 'h', h, 'counts', struct(), ...
    'input', [-60, 0, g.e + L.inp.sh.d_o / 2 + 8], ...      % above the input shaft end
    'output', [xFlange + 10, 0, -L.prop.sh.d_o - 15]);      % below the flange rim
p.motion = [motionBody('pinion', 'input', [pinion; inShaft], [0, g.e], 1, s1.g.d1 / 2), idlers{:}, ...
    motionBody('gear', 'output', [gear; propShaft; flange], [0, 0], -wIdler * t.z3 / t.z4, s2.g.d2 / 2)];
p.meshes = [gearMesh(1, 2, false, 0), gearMesh(1, 4, false, 0), gearMesh(3, 6, false, 0), ...
    gearMesh(5, 6, false, 0)];              % the idler gears at 2 and 4, their pinions at 3 and 5

setView(ax);
end
