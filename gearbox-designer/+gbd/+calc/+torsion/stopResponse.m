function r = stopResponse(m, w0, t_stop, zeta)
%STOPRESPONSE The torques in a drive train whose turbine is stopped.
%   r = gbd.calc.torsion.stopResponse(m, w0, t_stop, zeta) brings the first rotor of the
%   model m (gbd.calc.torsion.assemble) from w0 [rad/s] to rest at a constant rate in
%   t_stop [s]. Its angle is prescribed; the other rotors run on and twist the links:
%     M x'' + C x' + K x = M ρ w0/t_stop    while it stops, 0 after it
%   with x the angles relative to the rigid rotation and ρ the speed ratios, solved by the
%   modes of the train with its first rotor held, each with the damping ratio zeta and the
%   closed step response. The steady torque and the air's torque on the propeller are left
%   out: r is the torque the event adds. r has the fields
%     t      time [s]
%     T      torque of each link (row) over t [N·m], negative against the drive
%     peak   largest |T| of each link [N·m]
%     qs     |T| of each link under the same deceleration without vibration [N·m]
%     daf    peak/qs, the dynamic amplification
%     f1     lowest natural frequency with the first rotor held [Hz]
%   The method is that of the earlier project (turboprop-from-turboshaft,
%   calc/torsion/sudden_stop.m).

free = 2:size(m.M, 1);
[Phi, w] = normalModes(m.M(free, free), m.K(free, free));
r.f1 = w(1) / (2 * pi);
F = Phi' * (m.M(free, free) * m.ratio(free)) * w0 / t_stop;
toTorque = m.arm .* m.k .* (m.A(:, free) * Phi) .* (F ./ w.^2)';
r.t = timeGrid(t_stop, r.f1);
r.T = toTorque * (unitStep(w, zeta, r.t) - unitStep(w, zeta, r.t - t_stop));
r.peak = max(abs(r.T), [], 2);
r.qs = abs(sum(toTorque, 2));
r.daf = r.peak ./ r.qs;
end
