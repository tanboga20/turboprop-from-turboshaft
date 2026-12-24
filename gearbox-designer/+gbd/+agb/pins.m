function p = pins(M, D, xy, d, l)
%PINS What two dowel pins between the accessory gearbox and the reducer carry.
%   p = gbd.agb.pins(M, D, xy, d, l): M the bolts of gbd.cad.agb.mount (m_kg is read), D the load
%   across the joint as gbd.agb.slip takes it (F_R, T, xy, cg, cast), xy the places of the pins, 2x2 [mm],
%   d and l their diameter and length [mm], half of l in each housing. The two pins carry all of
%   the load across the joint. Friction is not counted.
%
%   Load of a pin, everything in the worst direction and on the same pin
%     F         in flight: (F_R + W)/2 + M_z/a, W the weight of the box at the rule g_flight, M_z
%               the torque of the teeth and of both forces about the middle of the pins, a the way
%               from one pin to the other
%     F_c       in a crash: W_c/2 + W_c e_m/a, W_c the weight at the rule g_vertical
%   Safety against yielding, the smaller of
%     S_shear   Rp0.2/sqrt(3) over 4 F/(pi d^2), Rp0.2 of 4340 as for the dowels of the propeller
%               flange (gbd.cad.plan.propFlange). A hardened pin to ISO 8734 is stronger
%     S_press   R_b over the pressure in the cast housing 4 F/(d s): Springer Handbook of
%               Mechanical Engineering (2021), 15.2, p. 517, (15.18), a pin in one housing loaded
%               at the joint. s = l/2 - c is its depth without the chamfer c. It holds for both
%               sides, as both housings are cast from the same alloy and touch in the joint. R_b
%               is that of gbd.agb.boss, which asks for 1.5 d from the middle of the pin to the
%               edge (gbd.cad.agb.mount keeps it)
%   In a crash the loads are ultimate loads (NASA CR-135192, p. 188; CS 25.305, 25.561): the pin
%   may still not yield, S_cs, and the housing may not break out at the hole, S_cp with the
%   ultimate bearing strength R_u of gbd.agb.boss.
%   The pin also bends, by 4/27 F s at most. With l up to 3 d, as the pins of the mount are, this
%   stress stays under a quarter of what the steel may carry whenever the pressure is allowed, so
%   it is left out.
%
%   p has the fields d, l, c, s, a, e_R, e_m, W, W_c, M_z [N·m], F, F_c, tau, press, Rp02, R_b, S_shear,
%   S_press, S, S_min, R_u, S_cs, S_cp, S_c, S_c_min (S_c the smaller safety in the crash).

r = gbd.agb.rules();
g = 9.80665;
mid = mean(xy, 1);
k = find([6 8 10 12 16 20] == d, 1);
c = [1.2 1.6 2 2.5 3 3.5];                  % ISO 8734:1997, Table 1
p = struct('d', d, 'l', l, 'c', c(k), 's', l / 2 - c(k), 'a', norm(diff(xy, 1, 1)), ...
    'e_R', norm(D.xy - mid), 'e_m', norm(D.cg - mid), 'W', M.m_kg * g * r.g_flight, 'W_c', M.m_kg * g * r.g_vertical);
p.M_z = abs(D.T) + (D.F_R * p.e_R + p.W * p.e_m) / 1000;
p.F = (D.F_R + p.W) / 2 + 1000 * p.M_z / p.a;
p.F_c = p.W_c / 2 + p.W_c * p.e_m / p.a;
p.tau = 4 * p.F / (pi * d^2);
p.press = 4 * p.F / (d * p.s);
p.Rp02 = gbd.cad.grade('4340').Rp02_MPa;
if isfield(D, 'cast')
    [p.R_b, p.R_u] = deal(D.cast.bearing, D.cast.bearing_u);
else
    [p.R_b, p.R_u] = deal(r.boss_bearing, r.boss_bearing_u);
end
p.S_shear = p.Rp02 / sqrt(3) / p.tau;
p.S_press = p.R_b / p.press;
p.S = min(p.S_shear, p.S_press);
p.S_min = 1.5;                              % the one asked for against slip (gbd.agb.slip)
p.S_cs = p.S_shear * p.F / p.F_c;
p.S_cp = p.R_u * d * p.s / (4 * p.F_c);
p.S_c = min(p.S_cs, p.S_cp);
p.S_c_min = 1;
end
