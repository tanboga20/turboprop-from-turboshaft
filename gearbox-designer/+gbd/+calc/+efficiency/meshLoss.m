function r = meshLoss(g, T1, n1, eta, Ra, XL)
%MESHLOSS The load-dependent power loss of one gear mesh.
%   r = gbd.calc.efficiency.meshLoss(g, T1, n1, eta, Ra, XL)
%     g     pair geometry with the fields of legacy gear_geometry (gear 1 the pinion, in an
%           internal pair the external gear; gear 2 the ring of an internal pair)
%     T1    torque on gear 1 [N·m]
%     n1    speed of gear 1 [rpm]; of a planetary stage, relative to the carrier
%     eta   dynamic viscosity of the oil [mPa·s]
%     Ra    mean arithmetic roughness of the two flanks [µm]
%     XL    lubricant factor [-], 1 for a mineral oil
%   r has the fields
%     eps1, eps2   addendum contact ratios of gears 1 and 2 [-]
%     H_V          gear loss factor [-]
%     F_bt         tooth normal force in the transverse plane [N]
%     v_sum        sum velocity at the pitch point [m/s]
%     rho_red      equivalent radius of curvature at the pitch point [mm]
%     mu_mz        mean coefficient of friction [-]; NaN at no speed
%     P_mesh       power through the mesh, T1 omega1 [W]
%     P_loss       mesh loss, P_mesh mu_mz H_V [W]; 0 without load or speed
%   Method of Ohlendorf and Schlenk in the form Fernandes et al. give it (Mech. Sci. 6, 81-88,
%   2015, https://doi.org/10.5194/ms-6-81-2015, eqs. (1), (2) and (13), units of its
%   Table A1):
%     H_V   = pi (u ± 1)/(z1 u cos(beta_b)) (1 - eps_alpha + eps1^2 + eps2^2), u = z2/z1
%     mu_mz = 0.048 ((F_bt/b)/(v_sum rho_red))^0.2 eta^-0.05 Ra^0.25 X_L
%   The paper writes H_V for the external pair (+); the internal one (-, the ring's part
%   of the path of contact with its sign) follows from the same integral with the ring's
%   sliding speed: a derivation of the app.
%   Range: one or two tooth pairs in contact, 1 <= eps_alpha <= 2 (the integral behind
%   (2)). Outside it, or for a tip circle inside the base circle, H_V and P_loss are NaN.
%   The paper calls (2) mostly valid for spur gears; its tests, one centre distance of
%   91.5 mm, reach 323 N·m and 1200 rpm, about 7 m/s at the pitch circle.

at = g.alpha_t;
u = g.z2 / g.z1;
sgn = 1 - 2 * double(g.internal);
t1 = sqrt((g.da1 / g.db1)^2 - 1);
t2 = sqrt((g.da2 / g.db2)^2 - 1);
r = struct('eps1', g.z1 / (2 * pi) * (t1 - tan(at)), 'eps2', sgn * g.z2 / (2 * pi) * (t2 - tan(at)), ...
    'H_V', NaN, 'F_bt', NaN, 'v_sum', NaN, 'rho_red', NaN, 'mu_mz', NaN, 'P_mesh', NaN, 'P_loss', NaN);
if isreal([r.eps1, r.eps2, g.eps_alpha]) && g.eps_alpha >= 1 && g.eps_alpha <= 2
    r.H_V = pi * (u + sgn) / (g.z1 * u * cos(g.beta_b)) * (1 - g.eps_alpha + r.eps1^2 + r.eps2^2);
else
    [r.eps1, r.eps2] = deal(real(r.eps1), real(r.eps2));
end
T1 = abs(T1);
n1 = abs(n1);
r.F_bt = 2000 * T1 / (g.d1 * cos(at));
r.v_sum = 2 * pi * g.d1 * n1 / 60000 * sin(at);
r1 = g.d1 / 2 * sin(at) / cos(g.beta_b);
r2 = g.d2 / 2 * sin(at) / cos(g.beta_b);
r.rho_red = r1 * r2 / (r2 + sgn * r1);
r.P_mesh = T1 * n1 * 2 * pi / 60;
if n1 > 0
    r.mu_mz = 0.048 * ((r.F_bt / g.b) / (r.v_sum * r.rho_red))^0.2 * eta^(-0.05) * Ra^0.25 * XL;
end
if r.P_mesh == 0
    r.P_loss = 0 * r.H_V;
else
    r.P_loss = r.P_mesh * r.mu_mz * r.H_V;
end
end
