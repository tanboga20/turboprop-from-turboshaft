function [M, steps] = onePOf(S)
%ONEPOF The 1P moment of the propeller of a design, estimated over its flight [N·m].
%   [M, steps] = gbd.arch.onePOf(S) takes the parameter values S by id
%   (gbd.params.Registry toStruct): the design torque and speed, the propeller (D_prop_m,
%   prop_blades, prop_chord_mm, n_prop_rpm) and the aircraft (MTOW_kg, S_wing_m2, b_wing_m,
%   V_climb_kmh). M is the largest moment gbd.phys.onePMoment gives over the steps
%     1. the climb after take-off: the design power, V_climb_kmh at sea level;
%     2. each step of the mission whose airspeed is given and not 0 (mission_V_kmh, with
%        mission_T and mission_h_m, sea level while that is not given),
%   every one at MTOW_kg. The slow, heavy climb must be among them, as the estimate over
%   faster steps alone can be up to a quarter low (gbd.phys.onePMoment): M is NaN without
%   V_climb_kmh, or while any other input of the climb is not given.
%   steps is a struct with one column per step: V_kmh, h_m, share (of the design torque),
%   M_Nm, alpha_deg and inRange (false beyond the range of the theory, where the value is
%   only a rough one; it is counted all the same).

[V, h, share] = deal(S.V_climb_kmh, 0, 1);
n = numel(S.mission_V_kmh);
if all(S.mission_V_kmh >= 0) && numel(S.mission_T) == n
    height = zeros(1, n);
    if numel(S.mission_h_m) == n && ~any(isnan(S.mission_h_m))
        height = S.mission_h_m;
    end
    flying = S.mission_V_kmh > 0;
    V = [V, S.mission_V_kmh(flying)];
    h = [h, height(flying)];
    share = [share, S.mission_T(flying)];
end
steps = struct('V_kmh', V, 'h_m', h, 'share', share, 'M_Nm', NaN(size(V)), ...
    'alpha_deg', NaN(size(V)), 'inRange', false(size(V)));
P = S.T_design_Nm * S.omega_out_rads;               % design power [W]
for k = 1:numel(V)
    [~, ~, rho] = gbd.phys.isa(h(k));
    [steps.M_Nm(k), d] = gbd.phys.onePMoment(struct('P_W', share(k) * P, 'D_m', S.D_prop_m, ...
        'B', S.prop_blades, 'chord_m', S.prop_chord_mm / 1e3, 'n_rpm', S.n_prop_rpm, ...
        'V_ms', V(k) / 3.6, 'rho', rho, 'm_kg', S.MTOW_kg, 'S_m2', S.S_wing_m2, 'b_m', S.b_wing_m));
    steps.alpha_deg(k) = d.alpha_deg;
    steps.inRange(k) = d.inRange;
end
M = NaN;
if ~isnan(steps.M_Nm(1))
    M = max(steps.M_Nm);
end
end
