function [M, d] = onePMoment(o)
%ONEPMOMENT The 1P bending moment of a propeller in steady flight, an estimate [N·m].
%   [M, d] = gbd.phys.onePMoment(o) estimates the moment a propeller whose axis is inclined
%   to the flow puts on its shaft, constant in space and so reversed once per revolution in
%   the shaft. o holds scalars:
%     P_W, n_rpm        shaft power [W] and speed [rpm] of the propeller
%     D_m, B, chord_m   its diameter [m], number of blades and blade chord at 0.75 R [m]
%     V_ms, rho         true airspeed [m/s] and air density [kg/m³]
%     m_kg, S_m2, b_m   mass [kg], wing area [m²] and wing span [m] of the aircraft
%   Propeller: the moment equation of H. S. Ribner, Propellers in Yaw, NACA TR-820, eq. (14),
%   (35) to (37) and (40) to (45), PDF p. 7-13, with its spinner factor 1.14. The app does
%   not know the blade: its chord is taken constant, its angle as the flow angle and the
%   angle of attack at which a uniform lift coefficient gives the thrust of
%   gbd.phys.discThrust. With two blades the moment pulsates between 0 and twice its mean
%   (PDF p. 7): the shaft bends with twice the mean as amplitude, which is given.
%   Flow angle alpha: the wing carries the weight at 1 g with flaps up,
%   alpha q = m g/(S a_w), a_w = 2 pi/(1 + 2/A) (MIT 16.Unified, fluids lecture F9), and the
%   propeller axis lies along its zero-lift line; upwash and nacelle tilt are left out.
%   d is a struct:
%     alpha_deg   the flow angle [°]
%     inRange     true within the range of the theory: alpha up to 15° (NACA TN 3228, PDF
%                 p. 15) and the blade below its stall, 1/4 rad (TR-820, PDF p. 9); beyond
%                 it M is only a rough value
%     S_side      projected side area of the blades [m²]
%     Y_N         force in the propeller's plane [N]
%     Vdisc       air speed at the propeller disc [m/s]
%   M against published values. Of the engines in the app only the T56 has any, a moment of
%   its gearbox that is not tied to a flight condition; the rest are propellers alone:
%     1.16, 1.03, 1.50   T56/501-D22A gearbox in climb, cruise and descent (NASA TM-87014,
%            PDF p. 20), on the Electra at its largest mass; 1.8 at take-off, beyond 15°
%     1.04   design moment of the SR-7L propeller's shaft (NASA CR-174786, PDF p. 15)
%     1.0 to 1.8   wind tunnel, NASA TN D-318 and, up to V/(n D) = 2, NACA TN 3228
%   So the largest M of a flight is 1.0 to 1.8 times the published one if its slowest and
%   heaviest step, take-off climb, is among the steps. A single step can be low: above
%   V/(n D) = 2.4 (0.6 to 0.9 of the tunnel's) and, by up to a quarter in fast climb and
%   cruise, for a propeller ahead of a highly loaded wing whose nacelle is not tilted down.
%   Not for contra-rotating propellers, manoeuvres and gusts.
%   M and the numbers of d are NaN when an input is NaN or not positive (P_W may be 0) or
%   when there are fewer than two blades.

M = NaN;
d = struct('alpha_deg', NaN, 'inRange', false, 'S_side', NaN, 'Y_N', NaN, 'Vdisc', NaN);
given = [o.D_m, o.chord_m, o.n_rpm, o.V_ms, o.rho, o.m_kg, o.S_m2, o.b_m];
if ~(o.P_W >= 0 && o.B >= 2 && all(given > 0))
    return
end
R = o.D_m / 2;
disc = pi * R^2;                                    % disc area [m²]
w = gbd.phys.rpm2rads(o.n_rpm);
q = o.rho * o.V_ms^2 / 2;                           % dynamic pressure of the flight [Pa]
J = 2 * pi * o.V_ms / (w * o.D_m);                  % advance ratio V/(n D)

% The axis against the flow: alpha q [Pa] from the lift at 1 g
A_w = o.b_m^2 / o.S_m2;
alpha_q = o.m_kg * 9.81 / (o.S_m2 * 2 * pi / (1 + 2 / A_w));

% The blade: flow angle phi, lift coefficient of the thrust, angle beta to the zero-lift line
T = gbd.phys.discThrust(o.P_W, o.D_m, o.V_ms, o.rho);
a = (sqrt(1 + T / (q * disc)) - 1) / 2;             % inflow factor
Vd = o.V_ms * (1 + a);
x = linspace(0.2, 1, 401);                          % r/R; the shank inside 0.2 has no lift
phi = atan2(Vd, w * R * x);
c_la = 0.95 * 2 * pi;                               % slope of the section's lift, TR-820
lift = o.rho / 2 * o.B * o.chord_m * R * trapz(x, (Vd^2 + (w * R * x).^2) .* cos(phi));
alpha_b = T / lift / c_la;                          % angle of attack of the blade
beta = phi + alpha_b;

% The derivatives of force and moment with alpha
s = 4 * o.B * o.chord_m / (3 * pi * o.D_m);         % solidity at 0.75 R
side = trapz(x, sin(beta));
I1 = 0.75 * c_la * side;
I2 = 0.75 * c_la * trapz(x, cos(beta) .* x);
I3 = 0.75 * c_la * trapz(x, cos(phi).^2 ./ sin(phi) .* x.^2);
t = J * 2 * a / pi;
Delta = (s * I2 - t) * (s * I2 + 2 * t) / (s * (1 + s * I3));
m = (s * I2 + 2 * t) / (2 * (1 + s * I3));
far = (1 + 2 * a)^2;
f = (1 + a) * (1 + a + far) / (1 + far);
k_a = 2 * far / (1 + far) * trapz(x, sin(beta).^2 ./ x) / (8 * side^2);
k_s = 1.14;                                         % spinner of the usual size, 0.16 R
C_Y = k_s * f * s * I1 / (I1 / (I1 - Delta) + k_a * s * I1);
C_M = k_s * f * m / (1 + k_a * s * (I1 - Delta));

peak = 1 + (o.B == 2);                              % two blades: twice the mean
M = peak * C_M * alpha_q * disc * o.D_m;
d.alpha_deg = alpha_q / q * 180 / pi;
d.inRange = d.alpha_deg <= 15 && alpha_b <= 0.25;
d.S_side = o.B / 2 * o.chord_m * R * side;
d.Y_N = peak * C_Y * alpha_q * disc;
d.Vdisc = Vd;
end
