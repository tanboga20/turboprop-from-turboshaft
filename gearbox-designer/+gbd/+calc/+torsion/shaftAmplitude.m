function Ta = shaftAmplitude(s, in)
%SHAFTAMPLITUDE The alternating torque a shaft stands beside its steady loads.
%   Ta = gbd.calc.torsion.shaftAmplitude(s, in) for a shaft s of gbd.arch.parts and the inputs
%   in of its design is the amplitude [N·m] at which the safety factor against fatigue comes
%   down to in.nf_min, a thousandth of its torque when the shaft has nothing left. By Goodman, as in shaft_check,
%     σ_a/S_e + σ_m/S_ut = 1/n_f   with   σ_a = √(σ_b² + 3 (K_fs T_a/W_t)²)
%   where σ_b is the rotating bending. σ_m and S_e are those of the design. A shaft with a
%   spline is judged below its teeth as well (gbd.cad.plan.plainSpline), without bending: its
%   ends are free to tilt. The smaller amplitude counts.

d = [s.d_o, s.d_i];
h = s.ref.sh;
Ta = amplitude(h.sigma_a, h.sigma_m, d);
if ~strcmp(s.key, 'prop')                   % the propeller shaft ends in a flange
    S = gbd.cad.plan.plainSpline(s.T_lim, s.d_o, s.d_i, in.shaft_sy);
    d(1) = S.D_i;
    steady = 0;
    if d(1) > d(2)
        steady = hypot(s.F_a / (pi / 4 * (d(1)^2 - d(2)^2)), sqrt(3) * in.Kfs * s.T * 1e3 / section(d));
    end
    Ta = min(Ta, amplitude(0, steady, d));
end
Ta = max(Ta, s.T / 1000);

    function T = amplitude(bending, steady, d)
        allowed = h.S_e * (1 / in.nf_min - steady / in.shaft_su);
        T = 0;
        if d(1) > d(2) && allowed > bending
            T = sqrt(allowed^2 - bending^2) / (sqrt(3) * in.Kfs) * section(d) / 1e3;
        end
    end
end

function W = section(d)
% The section modulus in torsion [mm³].
W = pi / 16 * (d(1)^4 - d(2)^4) / d(1);
end
