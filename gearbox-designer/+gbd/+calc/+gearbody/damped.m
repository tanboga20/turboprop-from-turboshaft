function [gain, zeta] = damped(m, body, e, order, spin, area)
%DAMPED What a split ring under the rim does to a resonance.
%   [gain, zeta] = gbd.calc.gearbody.damped(m, body, e, order, spin, area): m, body, e, order and spin
%   as for gbd.calc.gearbody.response, area the section of the ring [mm²]. gain is the movement in
%   resonance with the ring over that without it, zeta the damping it adds, as a share of critical.
%
%   The ring lies in a groove at the inner edge of the rim and turns with the gear, which presses it
%   outwards with q = ρ A R Ω² per length. Friction holds it until the rim stretches too much below it.
%   Then it slides and takes energy out of the vibration (friction ring of a thin gear: Symmetry 2018,
%   10, 677, equations 22 and 26). Here for a wave that runs around the gear, so that all of the ring
%   slides alike: it slides by s = ε R/D, holds up to s_0 = μ q R²/(E A D²), and one vibration takes
%   4 μ q (s - s_0) from every millimetre. For D = 0 the ring only breathes along and does nothing.
%   The friction of the ring is taken as 0.15, a usual value for oiled steel (app assumption).

mu = 0.15;
zeta0 = 0.0023;                                       % as gbd.calc.gearbody.response
[gain, zeta] = deal(1, 0);
if m.D == 0 || isnan(m.strain) || isempty(body.web)
    return
end
R = body.web(2) / 1000;
A = area * 1e-6;
q = body.rho * A * R * (2 * pi * spin / 60)^2;
s1 = m.strain * R / m.D;
s0 = mu * q * R^2 / (body.E * 1e6 * A * m.D^2);
w = 2 * pi * m.f;
F = push(m, e, order);
free = F / (4 * zeta0 * w^2);
% energy in = energy of the damping + energy of the ring:  pi F x = 4 pi zeta w² x² + 8 pi mu q R (s1 x - s0)
a = 4 * zeta0 * w^2;
b = 8 * mu * q * R * s1 - F;
c = -8 * mu * q * R * s0;
x = (-b + sqrt(b^2 - 4 * a * c)) / (2 * a);
if s1 * free <= s0
    return                                            % the ring never slides
end
gain = min(1, max(x, s0 / s1) / free);
zeta = zeta0 * (1 / gain - 1);
end
