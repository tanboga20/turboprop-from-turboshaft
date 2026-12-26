function H = ringHold(G, D, z, open, T, phase, w, D_case, cast)
%RINGHOLD What holds a ring gear in its housing half against turning and sliding.
%   H = gbd.cad.plan.ringHold(G, D, z, open, T, phase, w, D_case, cast): G the ring (z, mn, b) as
%   gbd.cad.part.gear takes it, D its outer diameter, z [z0 z1] its two faces in the frame of
%   the assembly [mm], open -1 or 1, the side of smaller or larger z on which its half is
%   open, T the torque on the ring at the short-time torque [N m], phase its turn [deg], w the
%   wall of the housing (rule('housing_wall') when left out), D_case the outer diameter of the
%   shell round the ring in the design: a sleeve that comes near the shell is one with it
%   (gbd.cad.plan.sleeveOf). cast is the grade of the housing (gbd.cad.grade), 'A357' when it is left out.
%
%   The ring lies in a sleeve of the housing. Pins along the axis, half in the ring and half
%   in the sleeve, keep it from turning. A lip of the sleeve at the closed end and a snap
%   ring in a groove at the open end keep ring and pins from sliding. A spur ring gives no
%   axial force. The ring goes in from the open end, then the pins, whose grooves run on to
%   that end, then the snap ring; what the grooves leave of the shoulder in front of it is
%   shoulder, a share of the whole round.
%   Pins: the largest of the usual diameters (rule 'ring_pin_d') whose half is no deeper than
%   a third of the rim of the ring; at least rule('ring_pins_min') and as many as keep the
%   pressure on the housing, p = 2 T/(D n b d/2), below its yield strength over the casting
%   factor and rule('ring_pin_margin').
%   Fields of H: d, n, L (= b), T, p, p_all [MPa], tau (shear in the pins) [MPa], at (the
%   angles of the pins in the assembly) and at_ring (in the ring part, the first one behind a
%   tooth) [deg]; shoulder; sleeve_d, the outer diameter of the sleeve, z_sleeve [z0 z1]; lip_d and
%   lip_z; groove_d and groove_z; snap_t and snap_d_i, the snap ring.

rim = (D - G.mn * (G.z + 2.5)) / 2;
D_PINS = [3 4 5 6 8 10 12 16];             % mm, diameters of parallel pins (ISO 8734)
d = max([D_PINS(1), D_PINS(D_PINS / 2 <= rim / 3 + 1e-9)]);
if nargin < 9
    cast = 'A357';
end
g = gbd.cad.grade(cast);
b = diff(z);
p_all = g.Rp02_MPa / gbd.cad.rule('casting_factor') / gbd.cad.rule('ring_pin_margin');
F = 2000 * T / D;
n = max(gbd.cad.rule('ring_pins_min'), ceil(F / (b * d / 2 * p_all) - 1e-9));
if nargin < 7 || isempty(w)
    w = gbd.cad.rule('housing_wall');
end
[t, depth] = deal(gbd.cad.rule('ring_snap_t'), gbd.cad.rule('ring_snap_depth'));
first = 90 + 180 / G.z;                    % the space is centred on +Y, the next tooth beside it
H = struct('d', d, 'n', n, 'L', b, 'T', T, 'p', F / (n * b * d / 2), 'p_all', p_all, ...
    'tau', F / (n * b * d), 'shoulder', 1 - n * d / (pi * D), 'at_ring', first + 360 / n * (0:n - 1), 'at', [], ...
    'sleeve_d', D + d + 2 * w, 'z_sleeve', [], 'lip_d', D - rim, 'lip_z', [], ...
    'groove_d', D + 2 * depth, 'groove_z', [], 'snap_t', t, 'snap_d_i', D - d - 2);
H.at = H.at_ring + phase;
if open < 0
    H.lip_z = z(2) + [0 w];
    H.groove_z = z(1) - [t 0];
    H.z_sleeve = [z(1) - t - 3 * depth, z(2) + w];
else
    H.lip_z = z(1) - [w 0];
    H.groove_z = z(2) + [0 t];
    H.z_sleeve = [z(1) - w, z(2) + t + 3 * depth];
end
if nargin > 7
    H.sleeve_d = gbd.cad.plan.sleeveOf(H.sleeve_d, D_case - 2 * gbd.cad.rule('housing_wall'), w);
end
end
