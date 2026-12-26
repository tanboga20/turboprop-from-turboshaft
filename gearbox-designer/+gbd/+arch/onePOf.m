function [M, steps] = onePOf(S)
%ONEPOF The 1P moment of the propeller of a design, estimated over its flight [N·m].
%   [M, steps] = gbd.arch.onePOf(S) takes the parameter values S by id
%   (gbd.params.Registry toStruct): the design torque and speed, the propeller (D_prop_m,
%   prop_blades, prop_chord_mm, n_prop_rpm) and the aircraft (MTOW_kg, S_wing_m2, b_wing_m,
%   V_climb_kmh). The moment of a flight is its largest over the steps
%     1. the climb after take-off: the design power, V_climb_kmh at sea level;
%     2. each step of the mission whose airspeed is given and not 0 (mission_V_kmh, with
%        mission_T and mission_h_m, sea level while that is not given),
%   every one at MTOW_kg. The slow, heavy climb must be among them, as the estimate over
%   faster steps alone can be up to a quarter low (gbd.phys.onePMoment): M is NaN without
%   V_climb_kmh, or while any other input of the climb is not given.
%   It is estimated in two ways, gbd.phys.onePMoment (NACA TR-820) and
%   gbd.phys.onePByActivity (USAAMRDL TR-73-34B), and for three blades while the blade width
%   prop_chord_mm is not given: activity factor 90, 115 and 140, the width being AF D/1560
%   (TR-73-34B, PDF p. 74). 90 and 135 are the narrow and the wide blade of the tests in
%   USAAMRDL TR-73-34A (PDF p. 230); 115 between them is an assumption, no value of a
%   propeller of the design. The propeller of the T56 family is wider still, 169 (chord
%   0.1085 D, NASA TN D-1806, PDF p. 37).
%   M is the largest of these moments, which the design takes.
%   A way that has no value (NaN: gbd.phys.onePByActivity names its limits) is left out.
%   steps is a struct:
%     V_kmh, h_m, share   one column per step, share of the design torque
%     M_Nm                the largest moment of each step
%     alpha_deg           its angle of flow
%     inRange             false beyond the range of the theory (gbd.phys.onePMoment), where
%                         the value is only a rough one; it is counted all the same
%     AF                  the activity factors
%     flight_Nm           the moment of the flight, one row per way (TR-820, TR-73-34B),
%                         one column per AF
%     range_Nm            the smallest and the largest of them; [NaN NaN] when M is NaN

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
AF = [90 115 140];
if S.prop_chord_mm > 0
    AF = 1560 * S.prop_chord_mm / 1e3 / S.D_prop_m;
end
steps = struct('V_kmh', V, 'h_m', h, 'share', share, 'M_Nm', NaN(size(V)), ...
    'alpha_deg', NaN(size(V)), 'inRange', false(size(V)), 'AF', AF, ...
    'flight_Nm', NaN(2, numel(AF)), 'range_Nm', [NaN NaN]);
P = S.T_design_Nm * S.omega_out_rads;               % design power [W]
every = NaN(2, numel(AF), numel(V));                 % way, blade, step
for k = 1:numel(V)
    [a, ~, rho] = gbd.phys.isa(h(k));
    fits = true;
    for j = 1:numel(AF)
        o = struct('P_W', share(k) * P, 'D_m', S.D_prop_m, 'B', S.prop_blades, ...
            'chord_m', AF(j) * S.D_prop_m / 1560, 'n_rpm', S.n_prop_rpm, 'V_ms', V(k) / 3.6, ...
            'rho', rho, 'a_ms', a, 'm_kg', S.MTOW_kg, 'S_m2', S.S_wing_m2, 'b_m', S.b_wing_m);
        [every(1, j, k), d] = gbd.phys.onePMoment(o);
        o.alpha_deg = d.alpha_deg;
        every(2, j, k) = gbd.phys.onePByActivity(o);
        fits = fits && d.inRange;
    end
    steps.alpha_deg(k) = d.alpha_deg;
    steps.inRange(k) = fits;
    steps.M_Nm(k) = max(every(:, :, k), [], 'all');
end
M = NaN;
if ~isnan(steps.M_Nm(1))
    steps.flight_Nm = max(every, [], 3);
    steps.range_Nm = [min(steps.flight_Nm, [], 'all'), max(steps.flight_Nm, [], 'all')];
    M = steps.range_Nm(2);
end
end
