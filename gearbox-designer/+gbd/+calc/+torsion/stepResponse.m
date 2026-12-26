function r = stepResponse(m, T0, factor, t_ramp, zeta)
%STEPRESPONSE The torques in a drive train whose turbine torque rises.
%   r = gbd.calc.torsion.stepResponse(m, T0, factor, t_ramp, zeta) raises the torque on the
%   first rotor of the model m (gbd.calc.torsion.assemble) from T0 to factor T0 [N·m],
%   linearly in t_ramp [s] (0: at once). The turbine is free and the torque of the air on
%   the last rotor, the propeller, keeps its steady value T0/ρ (ρ its speed ratio), so the
%   train speeds up. Modal superposition with the damping ratio zeta in every mode and the
%   closed response to a ramp. r has the fields
%     t       time from the start of the rise [s]
%     T       torque of each link (row) over t [N·m], the steady torque included
%     start   steady torque of each link before the rise [N·m]
%     final   torque of each link after it, without vibration [N·m]
%     peak    largest |T| of each link [N·m]
%     daf     largest change over the change without vibration

n = size(m.M, 1);
[Phi, w] = normalModes(m.M, m.K);
Phi = Phi(:, m.motions + 1:end);
w = w(m.motions + 1:end);
steady = zeros(n, 1);
steady(1) = T0;
steady(n) = steady(n) - T0 / m.ratio(n);
rise = zeros(n, 1);
rise(1) = (factor - 1) * T0;
toTorque = m.arm .* m.k .* (m.A * Phi) ./ (w.^2)';
r.start = toTorque * (Phi' * steady);
r.final = r.start + toTorque * (Phi' * rise);
r.t = timeGrid(t_ramp, w(1) / (2 * pi));
if t_ramp > 0
    s = (unitRamp(w, zeta, r.t) - unitRamp(w, zeta, r.t - t_ramp)) / t_ramp;
else
    s = unitStep(w, zeta, r.t);
end
r.T = r.start + toTorque * ((Phi' * rise) .* s);
r.peak = max(abs(r.T), [], 2);
r.daf = max(abs(r.T - r.start), [], 2) ./ abs(r.final - r.start);
end
