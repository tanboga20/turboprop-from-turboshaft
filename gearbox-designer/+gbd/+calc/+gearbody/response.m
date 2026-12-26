function [n, sa] = response(m, K, body, e, order, spin, r, gain, zeta)
%RESPONSE How well a gear body stands one vibration driven by its teeth.
%   [n, sa] = gbd.calc.gearbody.response(m, K, body, e, order, spin, r)
%
%   m, K: a mode and the stress points of gbd.calc.gearbody.modes. body, e: section and mesh of
%   gbd.calc.gearbody.compute. order: how often a tooth force changes in one turn against the mesh.
%   spin: the speed of the body [rpm]. r: the frequency of the force over that of the mode, 1 in resonance.
%   gain: the movement as a share of that without a damping ring (gbd.calc.gearbody.damped), or the push
%   as a share of the full one; 1 when left out. zeta: the damping as a share of critical, 0.0023 when left
%   out.
%   n is the safety against fatigue [-] and sa the changing stress [MPa], both where n is lowest.
%
%   Force. The dynamic factor of the design says how much a running mesh adds to the tooth force
%   (ISO 6336-1): F = (K_v - 1) K_A F_t. It is taken as a push that swings once per tooth, and as much
%   again twice per tooth. That is cautious: a body in resonance gives way and lightens the push. The
%   push acts where the design's K_Hβ puts it, (K_Hβ - 1) b/6 beside the middle of the tooth.
%   Equal planets push together when order is a multiple of their number. Otherwise only the unequal
%   part of their load is left, (K_γ - 1) N/(N - 1).
%   A wave with D > 0 gets half the push, the other half drives the wave the other way round.
%   Damping: 0.0023 of critical is what NASA measured on a hanging steel gear (NASA/TM-2012-217630,
%   Table 3). Meshes, oil and the seat on the shaft add to it, so a safety with it is a lowest one.
%   gbd.calc.gearbody.crossings takes the most likely one with what is known of running gears.
%   Strength: the rule of the shafts of this design (shaft_check), with the core of the gear steel.

if nargin < 8
    gain = 1;
end
if nargin < 9
    zeta = 0.0023;
end
F = push(m, e, order) / (1 + (m.D > 0));
w = 2 * pi * m.f;
q = F / w^2 / sqrt((1 - r^2)^2 + (2 * zeta * r)^2);
s = gain * q * m.sa;
t = 1000 * e.T ./ (2 * pi * K.r.^2 .* 2 .* K.h);          % the torque on its way through the body
c = (2 * pi * spin / 60)^2 * K.s0;
mean2 = c(1, :).^2 + c(2, :).^2 + c(3, :).^2 - c(1, :) .* c(2, :) - c(2, :) .* c(3, :) - c(3, :) .* c(1, :) + 3 * c(4, :).^2;
still = sqrt(mean2 + 3 * (body.Kfs * t).^2);
[n, i] = min(1 ./ (body.Kf * s / body.Se + still / body.Rm));
sa = s(i);
end
