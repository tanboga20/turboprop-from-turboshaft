function [M, d] = onePByActivity(o)
%ONEPBYACTIVITY The 1P bending moment of a propeller by its activity factor, an estimate [N·m].
%   [M, d] = gbd.phys.onePByActivity(o) is a second way to the moment of
%   gbd.phys.onePMoment, whose header says what it is. o holds the scalars
%     P_W, n_rpm        shaft power [W] and speed [rpm] of the propeller
%     D_m, B, chord_m   its diameter [m], number of blades and blade chord [m]
%     V_ms, rho, a_ms   true airspeed [m/s], air density [kg/m³] and speed of sound [m/s]
%     alpha_deg         angle of the flow to the propeller axis [°]
%   Method: USAAMRDL TR-73-34B, Propeller System Design Guide, PDF p. 72-74, in its units
%   (in·lb, lb/ft², ft, hp):
%     (26)  M = k' B (A q) AF D³/K2 cos β (a + 2 C_L cot β), with k' = 1.25 (blades of
%           normal stiffness; 1.15 to 1.35) and K2 = 124,000 (rectangular blade)
%     (27)  C_L = P sin φ/(0.00036 B q V_r D² (c/D)), V_r the tip speed of the rotation
%     (28)  β = φ + C_L/a
%     (29)  a = a_0/(1 + a_0 σ/(4 K_L sin φ)) at 0.7 of the radius
%   AF = 1560 c/D is the activity factor of a rectangular blade (PDF p. 74).
%   Two readings are the app's own. The scan prints (29) without σ, but defines it under the
%   equation: σ = B c/(2 π 0.7 R). And K_L = 1, the largest value of its figure 23, and
%   a_0 = 2 π/√(1 − Mach²) for its figure 22: both raise M.
%   With two blades the source's M pulsates between 0 and twice its mean (PDF p. 72, foot
%   note): twice M is given, as in gbd.phys.onePMoment.
%   d is a struct: C_L, beta_deg, AF and Mach, the numbers at 0.7 of the radius.
%   Against the only published moments, those of the T56/501-D22A gearbox (NASA TM-87014,
%   PDF p. 20): 1.35 times in climb, 1.41 in cruise and 2.0 in descent. So it lies above
%   gbd.phys.onePMoment (1.16, 1.03 and 1.50) there.
%   M is NaN when an input is NaN or not positive (P_W may be 0), when there are fewer than
%   two blades, when 0.7 of the radius moves at the speed of sound or faster, or when β
%   reaches 90°: at so low a speed the blade would have to carry more lift than it can.

M = NaN;
d = struct('C_L', NaN, 'beta_deg', NaN, 'AF', NaN, 'Mach', NaN);
if ~(o.P_W >= 0 && o.B >= 2 && all([o.D_m, o.chord_m, o.n_rpm, o.V_ms, o.rho, o.a_ms, o.alpha_deg] > 0))
    return
end
[ft, psf, hp, inlb] = deal(0.3048, 47.880259, 745.69987, 0.112984829);   % in SI
D = o.D_m / ft;
b = o.chord_m / o.D_m;
q = o.rho * o.V_ms^2 / 2 / psf;
V_r = pi * o.D_m * o.n_rpm / 60;                    % tip speed of the rotation [m/s]
d.AF = 1560 * b;
d.Mach = hypot(o.V_ms, 0.7 * V_r) / o.a_ms;
if d.Mach >= 1
    return
end
phi = atan2(o.V_ms, 0.7 * V_r);
a0 = 2 * pi / sqrt(1 - d.Mach^2);
sigma = o.B * b / (0.7 * pi);
a = a0 / (1 + a0 * sigma / (4 * sin(phi)));                                   % (29)
d.C_L = o.P_W / hp * sin(phi) / (0.00036 * o.B * q * V_r / ft * D^2 * b);     % (27)
beta = phi + d.C_L / a;                                                       % (28)
d.beta_deg = rad2deg(beta);
if beta >= pi / 2
    return
end
M = 1.25 * o.B * o.alpha_deg * q * d.AF * D^3 / 124000 ...
    * (cos(beta) * a + 2 * d.C_L * cos(beta)^2 / sin(beta)) * inlb;           % (26)
if o.B == 2
    M = 2 * M;
end
end
