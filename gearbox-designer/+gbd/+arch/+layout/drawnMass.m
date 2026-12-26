function [m, x] = drawnMass(kind, L, in, share, screws)
%DRAWNMASS The mass the drawn parts of a design have, estimated in closed form [kg].
%   m = gbd.arch.layout.drawnMass(kind, L, in): kind 'M0' to 'M4', L a design of
%   gbd.arch.<kind>.build (its stages, shafts and envelope; L.mass is not read) and in the
%   inputs of the calculation (gbd.arch.baseInputs). The search weighs thousands of designs
%   with it; the app shows the mass of the drawn parts of the opened design and this estimate
%   beside it.
%   m = gbd.arch.layout.drawnMass(kind, L, in, share) is for a lower bound of the mass: the joint of
%   the housing gets the bolts for that share of the limit load, with 0 the least ones, and no screw
%   carries the axial force of a gear. With true as the fifth input the screws are there, as for a
%   design whose shafts are final (gbd.arch.select.proofMass).
%
%   The function lays out the same shapes as the drawings do (gbd.cad.partPlan) and with the
%   same rules (data/cad/geometry.csv), but adds up their volumes without drawing them:
%     gears     disc with a rim, a web and a hub; the teeth count up to the pitch circle
%     ring      from the teeth to D_h, less the grooves of the pins that hold it
%     carrier   two full plates, the posts between the planets, the hub and the pins
%     bearings  steel fills rule('bearing_fill') of the ring between d and D
%     shafts    the tube from its first to its last station, its shoulder, the rings between
%               what it carries and the propeller flange; a pinion carries its teeth
%     coupling  the crowned coupling between the carrier and the propeller shaft
%     housing   the shell about the envelope and the nose, its end walls, inner walls and
%               middle plate, the seats of the bearings and of the ring, ribs and flanges, and
%               the steel liners of the bearings with the rings that hold them
%     fasteners bolts, nuts and washers of the joint, dowels, pins and snap rings of the rings,
%               the screws before the liners;
%               the bolts are the least that hold the joint at the limit load, as
%               gbd.cad.plan.jointBolt chooses them
%   The shafts with the coupling, the carriers and the housing have the density of their own
%   metal (gbd.mat.rho), all other parts that of steel.
%   Left out are chamfers, fillets, and where two walls or seats overlap. MassModelTest
%   compares every group with the drawn parts for all arrangements and six engines.
%   Not in the drawn parts, and so not in m: the accessory drives, the oil system, the seals
%   and the sensors.
%   The shafts are those L has. The search calls this before gbd.size.shafts has given a design
%   its final shafts, so its m misses what they add for deflection, bearing life, natural
%   frequency and temperature. gbd.arch.select.weigh sizes the lightest designs and weighs them.
%
%   Fields of m [kg]: the toothed parts and carriers with the names of the arrangement (M0
%   pinion, gear; M1 pinion, gear2, sun, planets, ring, carrier; M2 sun1 to carrier1, sun2 to
%   carrier2; M3 pinion, idler_gears, idler_pinions, gear; M4 sun, planets, ring, carrier),
%   prop_shaft, shafts (all shafts, the propeller shaft among them; the teeth cut on a shaft
%   count as pinion or sun), bearings, coupling (0 where the design has none), housing,
%   fasteners and total. planets has the rollers of the planet bearings, carrier the pins.
%   x: the step and the nose the estimate rests on [mm]; joint, the bolts of the housing joint
%   (thread, FA and T of gbd.calc.bolt.jointLoad, n, Dt).

r = gbd.arch.layout.drawnRules(in);
least = nargin > 3 && ~(nargin > 4 && screws);
if nargin < 4
    share = 1;
end
F_a = 0;                                       % of the gear on the propeller shaft
if strcmp(kind, 'M0') && ~least
    F_a = in.K_over * L.s.r.Fa;
end
P = gbd.arch.layout.propEnd(L.prop.sh.d_o, in, r, L.prop.sh.d_i, F_a);
switch kind
    case 'M0'
        [m, H] = m0(L, in, r, P, F_a);
    case 'M1'
        [m, H] = m1(L, in, r, P, least);
    case 'M2'
        [m, H] = m2(L, in, r, P);
    case 'M3'
        [m, H] = m3(L, in, r, P);
    case 'M4'
        [m, H] = m4(L, in, r, P);
    otherwise
        error('gbd:arch:drawnMass', 'Unknown arrangement: %s.', char(kind));
end
steel = in.rho_steel;
shaft = gbd.mat.rho(in, 'shaft');
m.prop_shaft = shaft * H.prop;
m.shafts = shaft * (H.prop + H.own);
m.bearings = steel * H.bearings;
m.coupling = shaft * H.coupling;
J = r.joint(1);
if share > 0
    J = holding(H, r, in, share);
end
[cast, bolts] = gbd.arch.layout.housingVolume(H, J, r);
m.housing = in.rho_al * (cast + H.seat_cast) + steel * H.lining;
m.fasteners = steel * (bolts + H.seat_steel + H.screws);
total = 0;
for f = reshape(fieldnames(m), 1, [])
    total = total + m.(f{1});
end
m.total = total - m.prop_shaft;                % the shafts have it
x = struct('step', H.step, 'nose', H.D_nose, 'joint', J);
end

% ---------------------------------------------------------------- the arrangements

function [m, H] = m0(L, in, r, P, F_a)
% Pinion shaft beside the propeller shaft, which carries the gear.
s = L.s;
H = blank('M0', struct('b1', s.b, 'd_in', L.inp.sh.d_o, 'di_in', L.inp.sh.d_i, 'F_in', F_a, 'D_z', L.env.D_z, 'a', s.g.a), ...
    P, in, r);
m.pinion = in.rho_steel * teeth(s.g.d1, s.mn, s.b, L.inp.sh.d_o);
m.gear = in.rho_steel * gbd.arch.layout.gearVolume(s.g.d2, s.mn, s.b, P.d, r);
[H, H.on_prop] = pairOf(H, s, H.S, r.stage_side + s.b / 2, in);
end

function [m, H] = m1(L, in, r, P, least)
% Pinion shaft, the mid shaft with the gear and the sun, one planetary stage.
[s1, s2, d] = deal(L.s1, L.s2, L.mid.sh.d_o);
F_a = ~least * in.K_over * s1.r.Fa;
H = blank('M1', struct('b1', s1.b, 'b2', s2.b, 'd_in', L.inp.sh.d_o, 'di_in', L.inp.sh.d_i, 'd_mid', d, ...
    'di_mid', L.mid.sh.d_i, 'F_in', F_a, 'F_mid', F_a, 'room', roomOf(s2, r), 'D_z', L.env.D_z, 'a', s1.g.a), P, in, r);
m.pinion = in.rho_steel * teeth(s1.g.d1, s1.mn, s1.b, L.inp.sh.d_o);
m.gear2 = in.rho_steel * gbd.arch.layout.gearVolume(s1.g.d2, s1.mn, s1.b, d, r);
[m.sun, m.planets, m.ring, m.carrier, H] = planetary(H, L.t, s2, d, P.d, H.L_hub, L.env.D_h, in, r);
[H, onMid] = pairOf(H, s1, H.S, r.stage_side + s1.b / 2, in);
H = held(H, [0 0], middles(H.M), onMid, 0);
zP = s1.b + 2 * r.stage_side + r.carrier_side + gbd.arch.layout.plateOf(s2.b, in, r);
H = ringTorque(H, L.t, s2, zP, -1, in);
end

function [m, H] = m2(L, in, r, P)
% Two planetary stages in line, joined by the intermediate shaft.
[t1, t2, s1, s2, d1, d2] = deal(L.t1, L.t2, L.s1, L.s2, L.quill.sh.d_o, L.inter.sh.d_o);
H = blank('M2', struct('b1', s1.b, 'b2', s2.b, 'd_in', d1, 'di_in', L.quill.sh.d_i, 'L_in', L.quill.L, 'd_mid', d2, ...
    'di_mid', L.inter.sh.d_i, 'room', roomOf(s2, r), 'D_z', L.env.D_z, 'a', 0), P, in, r);
last = H.D_hub;
H.D_hub = [];                                  % the first carrier sits on another spline
[m.sun1, m.planets1, m.ring1, m.carrier1, H] = planetary(H, t1, s1, d1, d2, H.L_hub{1}, L.env.D_h1, in, r);
H.D_hub = last;
[m.sun2, m.planets2, m.ring2, m.carrier2, H] = planetary(H, t2, s2, d2, P.d, H.L_hub{2}, L.env.D_h2, in, r);
H = ringTorque(H, t2, s2, H.joint + r.carrier_side + gbd.arch.layout.plateOf(s2.b, in, r), 1, in);
end

function [m, H] = m3(L, in, r, P)
% Two parallel stages over two idler shafts.
[s1, s2, g, d] = deal(L.s1, L.s2, L.g, L.idler.sh.d_o);
H = blank('M3', struct('b1', s1.b, 'b2', s2.b, 'd_in', L.inp.sh.d_o, 'di_in', L.inp.sh.d_i, 'd_mid', d, ...
    'di_mid', L.idler.sh.d_i, 'L_mid', L.idler.L, 'da1', s2.g.da1, 'beside', g.e - s2.g.da2 / 2 - r.running_clearance, ...
    'D_z', L.env.D_z, 'a', g.e), P, in, r);
rho = in.rho_steel;
m.pinion = rho * teeth(s1.g.d1, s1.mn, s1.b, L.inp.sh.d_o);
m.idler_gears = 2 * rho * gbd.arch.layout.gearVolume(s1.g.d2, s1.mn, s1.b, d, r);
m.idler_pinions = 2 * rho * teeth(s2.g.d1, s2.mn, s2.b, d);
m.gear = rho * gbd.arch.layout.gearVolume(s2.g.d2, s2.mn, s2.b, P.d, r);
at = g.e - s1.g.a * cos(g.alpha);
D = max(s1.g.da2, s2.g.da1) + L.env.D_z - max([s2.g.da2, 2 * g.y + s1.g.da2, 2 * g.y + s2.g.da1]);
if at < 0 || at > g.e                          % the idlers stand out of the belt about the axes
    H.circles = [H.circles; g.y at D; -g.y at D];
    H.outline = outline(H.circles, r);
end
zc = r.stage_side + s1.b / 2;
onInput = zeros(0, 6);
for q = [g.y, -g.y; at, at]
    [u, v] = deal((q.' - [0 g.e]) / s1.g.a, -q.' / s2.g.a);
    F1 = in.K_over * onDriver(s1.r, u, -1, 0);
    F2 = in.K_over * onDriver(s2.r, v, 1, 0);
    onInput = [onInput; u * s1.g.d1 / 2, zc, F1]; %#ok<AGROW>
    H.on_prop = [H.on_prop; -v * s2.g.d2 / 2, H.z2 + s2.b / 2, -F2];
    H = held(H, q.', middles(H.M), [-u * s1.g.d2 / 2, zc, -F1; v * s2.g.d1 / 2, H.z2 + s2.b / 2, F2], 0);
end
H = held(H, [0 g.e], middles(H.S), onInput, 0);
end

function [m, H] = m4(L, in, r, P)
% One planetary stage in line.
[s, d] = deal(L.s, L.quill.sh.d_o);
H = blank('M4', struct('b1', s.b, 'd_in', d, 'di_in', L.quill.sh.d_i, 'L_in', L.quill.L, 'room', roomOf(s, r), ...
    'D_z', L.env.D_z, 'a', 0), P, in, r);
[m.sun, m.planets, m.ring, m.carrier, H] = planetary(H, L.t, s, d, P.d, H.L_hub, L.env.D_h, in, r);
end

function H = blank(kind, q, P, in, r)
% The shafts, bearings and lengths of the design. circles: its outline [x y D]; loads: what the
% seats take at the limit load, rows [x y z Fx Fy Fz Mz] [mm, N, N m], for the two senses of the
% propeller's moment; on_prop: the forces of the gear on the propeller shaft; seat_cast and
% seat_steel: the seats of the ring gears.
H = gbd.arch.layout.frame(kind, q, P, in, r);
H.circles = [0 0 q.D_z; repmat([0 q.a q.D_z], q.a > 0, 1)];
[H.on_prop, H.loads, H.seat_cast, H.seat_steel] = deal(zeros(0, 6), {zeros(0, 7), zeros(0, 7)}, 0, 0);
end

function z = middles(S)
% The middles of the rear roller, the ball and the front roller bearing of a shaft.
z = [S.z_rear, S.z_qj, S.z_end] + [1 1 -1] * S.B / 2;
end

% ---------------------------------------------------------------- toothed parts

function V = teeth(d, m, b, d_o)
% The teeth cut on a shaft of the diameter d_o.
V = (gbd.arch.layout.toothedArea(d, m, 1) - pi / 4 * d_o^2) * b;
end

function [sun, planets, ring, carrier, H] = planetary(H, t, s, d_sun, d_hub, L_hub, D_h, in, r)
% A planetary stage on a sun shaft of d_sun, its carrier with a hub of L_hub on d_hub [kg]; the
% seat of its ring goes to the housing.
brg = s.brg;
rollers = 0;
if ~gbd.arch.stage.isPlain(brg)
    rollers = brg.Z * pi / 4 * brg.D_w^2 * brg.L_w;
end
q = struct('ds', s.ds, 'dp', s.dp, 'dr', s.dr, 'm', s.m, 'b', s.b, ...
    'zs', t.zs, 'zr', t.zr, 'N', t.N, 'D_h', D_h, 'd_pin', brg.d_pin, 'D_or', brg.D_or, 'rollers', rollers, ...
    'Ft', s.Ft_mesh, 'd_sun', d_sun, 'd_hub', d_hub, 'L_hub', L_hub);
if ~isempty(H.D_hub)
    q.D_hub = H.D_hub;
end
[V, h] = gbd.arch.layout.planetaryVolumes(q, in, r);
[sun, planets, ring, carrier] = deal(in.rho_steel * V.sun, in.rho_steel * V.planets, in.rho_steel * V.ring, ...
    gbd.mat.rho(in, 'carrier') * V.carrier + in.rho_steel * V.pins);
[cast, steel] = gbd.arch.layout.ringSeat(D_h, s.b, h, r, H.D_z, H.a);
[H.seat_cast, H.seat_steel] = deal(H.seat_cast + cast, H.seat_steel + steel);
end

% ---------------------------------------------------------------- the joint of the housing

function H = held(H, xy, z, loads, swing)
% Adds what a shaft on the axis xy gives to its seats: rollers at z(1) and z(3), QJ at z(2), loads
% rows [x y from the axis, z, Fx Fy Fz] and the moment swing [N mm] about x, in either sense.
arm = loads(:, 3) - z(1);
Mx = sum(loads(:, 2) .* loads(:, 6) - arm .* loads(:, 5));
My = sum(arm .* loads(:, 4) - loads(:, 1) .* loads(:, 6));
for j = 1:2
    front = [My, -Mx + (2 * j - 3) * swing] / (z(3) - z(1));
    rear = sum(loads(:, 4:5), 1) - front;
    H.loads{j} = [H.loads{j}; xy, z(1), rear, 0, 0; xy, z(2), 0, 0, sum(loads(:, 6)), 0; xy, z(3), front, 0, 0];
end
end

function [H, onGear] = pairOf(H, s, S, z, in)
% The pinion shaft S of the stage s above the propeller axis, its gear on that axis, both with
% their middle at z: what its seats take, and the load of the gear on its own shaft.
F = in.K_over * onDriver(s.r, [0 -1], -1, 1);
H = held(H, [0 s.g.a], middles(S), [0, -s.g.d1 / 2, z, F], 0);
onGear = [0, s.g.d2 / 2, z, -F];
end

function F = onDriver(f, u, sense, hand)
% The force on the driving gear of a mesh with the forces f, u the direction to the other gear,
% sense its turn about +z, hand 1 for a right-handed driver, 0 for spur teeth.
F = [-f.Ft * sense * [-u(2), u(1)] - f.Fr * u, hand * sense * f.Fa];
end

function H = ringTorque(H, t, s, z, sense, in)
% The torque of a ring gear in its seat.
T = in.K_over * s.Ft_mesh * s.ds * t.N / 2000 * t.zr / t.zs;
for j = 1:2
    H.loads{j}(end + 1, :) = [0, 0, z + s.b / 2, 0, 0, 0, sense * T];
end
end

function J = holding(H, r, in, part)
% The first bolts that hold the joint at a part of the limit load (gbd.cad.plan.jointBolt): the loads of
% all seats ahead of the parting plane (gbd.calc.bolt.jointLoad) on n bolts spread evenly about
% the outline, against the limits of gbd.calc.bolt.compute for the load of a bolt and for slip.
turned = [0, 0, H.z_prop{3} + in.prop_overhang, 0, -in.nz_gyro * in.m_prop * in.g, in.thrust];
H = held(H, [0 0], [H.z_prop{:}], [H.on_prop; turned], 1000 * gbd.arch.layout.limitMoment(in));
U = pi * H.D_z + 2 * H.a;
if isfield(H, 'outline')
    U = H.outline.U;
end
for J = r.joint
    n = ceil((U + pi * J.width) / r.housing_bolt_pitch);
    [arm, share, mid] = belt(H.circles, J.width / 2, r);
    K = n * (arm.' * (share .* arm));
    Dt = 2 * share.' * vecnorm(arm, 2, 2);
    [FA, T] = deal(0);
    for plane = H.joint + (0:double(H.plate)) * r.housing_plate_t
        for q = H.loads
            f = q{1}(q{1}(:, 3) >= plane, :);
            [x, y, z] = deal(f(:, 1) - mid(1), f(:, 2) - mid(2), f(:, 3) - plane);
            M = [y.' * f(:, 6) - z.' * f(:, 5), z.' * f(:, 4) - x.' * f(:, 6)];
            FA = max(FA, sum(f(:, 6)) / n + max(arm * (K \ [-M(2); M(1)])));
            T = max(T, abs((x.' * f(:, 5) - y.' * f(:, 4)) / 1000 + sum(f(:, 7))) ...
                + norm(sum(f(:, 4:5), 1)) * Dt / 2000);
        end
    end
    [J.FA, J.T, J.n, J.Dt] = deal(part * FA, part * T, n, Dt);
    if any(J.Phi * J.FA <= J.most & J.clamp - (1 - J.Phi) * J.FA >= J.slip * J.T / (n * Dt))
        return
    end
end
end

function [arm, share, mid] = belt(circles, e, r)
% The line of the bolts, e outside the outline: points on it from its middle mid and their
% shares of its length (Simpson's rule on every piece between two tangents).
[~, k] = max(circles(:, 1) * r.cos + circles(:, 2) * r.sin + circles(:, 3) / 2, [], 1);
R = circles(k, 3) / 2 + e;
p = circles(k, 1:2) + R .* [r.cos.', r.sin.'];
next = p([2:end, 1], :);
L = vecnorm(next - p, 2, 2);
p = [p; (p + next) / 2];
share = [(L + L([end, 1:end - 1])) / 6; 2 * L / 3] / sum(L);
mid = share.' * p;
arm = p - mid;
end

function x = outline(circles, r)
% Area A and perimeter U of the belt about the circles [x y D] and reach, the distances from the
% origin to it at the angles of the ribs, from the distance h of its tangents at the angles r.phi.
[h, k] = max(circles(:, 1) * r.cos + circles(:, 2) * r.sin + circles(:, 3) / 2, [], 1);
slope = circles(k, 2).' .* r.cos - circles(k, 1).' .* r.sin;
step = 2 * pi / numel(h);
x = struct('A', sum(h.^2 - slope.^2) * step / 2, 'U', sum(h) * step, 'reach', min(h ./ r.view, [], 2));
end

function d = roomOf(s, r)
% The largest hub of a carrier between its planet pins (gbd.cad.plan.hubRoom).
d = floor(s.ds + s.dp - s.brg.d_pin - 2 * (r.shaft_edge_chamfer + r.shoulder_fillet) + 1e-9);
end
