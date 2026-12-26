function r = bearingLoss(d_m, n, nu, P1, f0, f1)
%BEARINGLOSS The friction loss of one rolling bearing (Palmgren's method).
%   r = gbd.calc.efficiency.bearingLoss(d_m, n, nu, P1, f0, f1)
%     d_m   mean diameter (d + D)/2, the roller pitch diameter of a planet bearing [mm]
%     n     speed of one ring relative to the other [rpm]
%     nu    kinematic viscosity at the operating temperature [mm²/s]
%     P1    load that sets the load-dependent torque [N]
%     f0    factor of the no-load torque: bearing type and lubrication [-]
%     f1    factor of the load-dependent torque [-]
%   r has the fields
%     M0    no-load torque [N·mm], 1e-7 f0 (nu n)^(2/3) d_m^3; below nu n = 2000,
%           160e-7 f0 d_m^3
%     M1    load-dependent torque [N·mm], f1 P1 d_m
%     P     power loss (M0 + M1) omega [W]; 0 at no speed
%   Arrays that expand against each other: many bearings at once.
%   Sources: M0, M1 and their units, NSK, Frictional moment
%   (https://www.nsk.com/engineering/knowledge-base/brgcalc-frictional-oment-reference-speed-thermal-permissible-speed);
%   the two branches at nu n = 2000, NASA TM-81426, eq. (9), after Harris, and Schaeffler
%   medias, Friction and increases in temperature. The constant 160e-7 is
%   Palmgren's as Harris gives it (Rolling Bearing Analysis); it joins the branches within 1 %.

n = abs(n);
slow = nu .* n < 2000;
M0 = ~slow .* (1e-7 * f0 .* (nu .* n).^(2 / 3) .* d_m.^3) + slow .* (160e-7 * f0 .* d_m.^3);
M1 = f1 .* abs(P1) .* d_m;
r = struct('M0', M0, 'M1', M1, 'P', (M0 + M1) / 1000 .* n * 2 * pi / 60);
end
