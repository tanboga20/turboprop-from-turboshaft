function m = missionOf(S)
%MISSIONOF The mission a design is sized for: its steps with their torque and thrust.
%   m = gbd.arch.missionOf(S) takes the parameter values S by id (gbd.params.Registry
%   toStruct) and gives a struct with one row per step in the columns
%     t        time share; together 1 (shares entered as rounded numbers are divided by
%              their sum)
%     T        torque over the design torque, at constant speed
%     F        propeller thrust [N]
%   and
%     basis    'given' (mission_t and mission_T) or 'continuous' (mission_mode): one step,
%              the whole life at the maximum continuous torque T_MC_Nm
%     F_basis  'given' (mission_F_N) or 'bound': the thrust of an ideal propeller at the
%              power of the step (gbd.phys.discThrust), at the airspeed and altitude of the
%              step, standing at sea level while they are not given, which is the most any
%              flight gives; in the continuous mission at V_cruise_kmh and h_cruise_m. It is
%              never above the largest thrust used (thrust_use_N)

continuous = strcmp(S.mission_mode, 'continuous');
if continuous
    [t, T] = deal(1, min(1, S.T_MC_Nm / S.T_design_Nm));
    [F, V, h] = deal(NaN, S.V_cruise_kmh, S.h_cruise_m);
else
    [t, T, F, V, h] = deal(S.mission_t, S.mission_T, S.mission_F_N, S.mission_V_kmh, S.mission_h_m);
    if abs(sum(t) - 1) > 1e-9
        t = t / sum(t);
    end
end
m = struct('t', t(:), 'T', T(:), 'F', F(:), 'basis', 'given', 'F_basis', 'given');
if continuous
    m.basis = 'continuous';
end
if any(isnan(F))
    m.F_basis = 'bound';
    m.F = zeros(size(m.t));
    P = S.T_design_Nm * S.omega_out_rads;           % design power [W]
    for k = 1:numel(m.t)
        [speed, height] = deal(0, 0);
        if ~any(isnan(V))
            speed = V(k) / 3.6;
        end
        if ~any(isnan(h)) && speed > 0
            height = h(k);
        end
        [~, ~, rho] = gbd.phys.isa(height);
        m.F(k) = min(gbd.phys.discThrust(m.T(k) * P, S.D_prop_m, speed, rho), S.thrust_use_N);
    end
end
end
