function [R, A] = rollerContact(x, f_T, f_n)
%ROLLERCONTACT Where the rollers of a bearing touch its rings and give heat to them.
%   [R, A] = gbd.therm.rollerContact(x, f_T, f_n)
%     x        the bearing: count (alike bearings), type ('roller', 'ball' for a four-point
%              bearing or 'planet'), Z, D_w and L [mm] (number, diameter and length of the
%              rollers), d_m [mm] (their pitch diameter), n [rpm] (the speed of one ring as the
%              other sees it), F_t and F_0 [N] (the load of one bearing, the part that follows the
%              torque and the rest: radial, for 'ball' axial), k [W/(m·K)] and alpha [m²/s],
%              conductivity and thermal diffusivity of the steel
%     f_T, f_n   shares of the torque and of the speeds [-]
%   R [K/W] is the resistance of the steel and A [mm²] the area of contact, both 1x2: at the
%   inner ring and at the outer one. The oil film lies in series with R, 1/(h A) with h the
%   coefficient 'roller_film' of gbd.therm.coef. A is 0 without load or speed.
%   Source: R. J. Kleckner, J. Pirvics, High speed cylindrical roller bearing analysis, SKF
%   computer program CYBEAN, Volume I, NASA CR-159460, 1978, pages 97-98,
%   https://ntrs.nasa.gov/api/citations/19790009051/downloads/19790009051.pdf: at each roller
%   the film s/(k_oil A) in series with sqrt(pi alpha/(2 a v))/(k l), the steel of a contact of
%   the width 2 a that passes with the rolling speed v; l is the length of the contact, 0.8
%   times the long axis of an ellipse; all rollers in parallel. gbd.therm.meshContact takes
%   the teeth in the same way.
%   The load is hypot(f_T F_t, F_0), F_0 of a planet with f_n². It is spread as follows:
%     - over rollers: on half of the circle, a roller at the angle psi carries
%       Q_max cos(psi)^(10/9) (line contact, no clearance: assumption of the app), Q_max
%       follows from the balance of forces, 4.08 F/Z. The half width of the band is that of
%       Hertz, a = sqrt(4 Q r/(pi E* L)), 1/r = 2/D_w ± 1/(radius of the raceway);
%     - over balls: evenly, Q = F/(Z sin 35°); the ellipse of Hertz in the closed form of
%       Hamrock and Brewe, the groove with a radius of 0.52 D_w (assumptions of the app).
%   E = 206 GPa and nu = 0.3 for steel (assumption of the app). The centrifugal force that
%   presses the rollers against the outer ring is left out: the rollers come out a little too
%   hot, and the clearance too small, which is the safe side.

F = hypot(f_T * x.F_t, x.F_0 * f_n^(2 * strcmp(x.type, 'planet')));
omega = f_n * abs(x.n) * pi / 30;
[R, A] = deal([0 0]);
if ~(F > 0 && omega > 0)
    return
end
turn = 0;
if strcmp(x.type, 'ball')
    turn = 35;                              % contact angle [°]
end
Dw = x.D_w * 1e-3;
gam = x.D_w * cosd(turn) / x.d_m;
v = omega * x.d_m * 1e-3 / 4 * (1 - gam^2);
r = Dw / 2 * (1 + [-1 1] * gam);            % in the rolling direction, at the inner and at the outer raceway
if strcmp(x.type, 'ball')
    Q = F / (x.Z * sind(turn));
    ry = 0.52 / (2 * 0.52 - 1) * Dw;
    q = 1.0339 * (ry ./ r).^0.6360;         % long axis over short axis
    a = (6 * q.^2 .* (1.0003 + 0.5968 * r / ry) * Q ./ (1 ./ r + 1 / ry) / (pi * 206e9 / (1 - 0.3^2))).^(1 / 3) ./ q;
    S = x.Z * pi * a.^2 .* q;
    G = x.k * x.Z * 0.8 * 2 * a .* q .* sqrt(2 * a * v / (pi * x.alpha));
else
    J = @(p) gamma((p + 1) / 2) / (2 * sqrt(pi) * gamma(p / 2 + 1));        % mean of cos^p, 0 on the other half
    Q = F / (x.Z * J(1 + 10 / 9));
    L = x.L * 1e-3;
    a = sqrt(4 * Q / L * r / (pi * 206e9 / (2 * (1 - 0.3^2))));
    S = x.Z * L * 2 * a * J(5 / 9);
    G = x.k * x.Z * L * sqrt(2 * a * v / (pi * x.alpha)) * J(5 / 18);
end
A = x.count * S * 1e6;
R = 1 ./ (x.count * G);
end
