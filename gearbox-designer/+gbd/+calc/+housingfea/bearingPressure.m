function a = bearingPressure(Fx, Fy)
%BEARINGPRESSURE The pressure of a roller bearing on its seat, as a sum of harmonics.
%   a = gbd.calc.housingfea.bearingPressure(Fx, Fy), 9x1, for the radial force (Fx, Fy) [N] on
%   a seat: the parts of 1, cos θ, sin θ, cos 2θ, sin 2θ, cos 4θ, sin 4θ, cos 6θ, sin 6θ (θ from
%   x; third output of gbd.calc.housingfea.coupling) in a pressure that acts on the loaded half
%   of the bore only and falls off as the cosine of the angle ψ from the force:
%     max(cos ψ, 0) = 1/π + cos ψ/2 + (2/(3π)) cos 2ψ - (2/(15π)) cos 4ψ + (2/(35π)) cos 6ψ - ...
%   What is left out is below 5 % of the peak, at the two edges of the loaded half. The parts
%   are scaled for fields of which cos θ/2 has the resultant 1, so that the whole has the
%   resultant (Fx, Fy).

F = hypot(Fx, Fy);
phi = atan2(Fy, Fx);
part = @(c, m) c * [cos(m * phi); sin(m * phi)];
a = F * [1 / pi; part(1 / 2, 1); part(2 / (3 * pi), 2); part(-2 / (15 * pi), 4); part(2 / (35 * pi), 6)];
end
