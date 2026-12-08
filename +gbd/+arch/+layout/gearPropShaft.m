function [x, top] = gearPropShaft(loads, Fa, m_gear, in)
%GEARPROPSHAFT The propeller shaft that carries a gear between its bearings: diameter, bearings, critical speed.
%   x = gbd.arch.layout.gearPropShaft(loads, Fa, m_gear, in)
%   [x, top] = gbd.arch.layout.gearPropShaft(...)
%
%   The propeller shaft of an offset architecture whose last mesh drives a gear on it
%   (M0, M3), in place of the carrier-driven shaft of gbd.arch.layout.propShaft: the
%   same layout (a roller bearing and a QJ at the outer bearing, a roller bearing at the
%   inner one, the span L_p = prop_span, the propeller overhung by a_p = prop_overhang
%   beyond the outer bearing) with the gear at mid-span, L_p/2 from each bearing.
%     loads   the gear's forces at the rated torque in the two planes, a struct with F1
%             and F2 [N] (the first plane: the tangential force; the second: the
%             separating force) and C1 and C2 [N·m] (point couples in those planes, such
%             as that of the axial force at the pitch radius, F_a d/2/1000), the loads of
%             gbd.arch.layout.beam without their place: the gear is at L_p/2
%     Fa      the axial force of the gear at the rated torque [N]
%     m_gear  the mass of the gear [kg], the disc of the critical speed model
%     in      legacy-form inputs (gbd.arch.baseInputs)
%   Load cases. The gear's forces follow the torque: at the rated torque they are the
%   loads, at limit load K_over times them (LD-01), in step j of the mission tau_j times
%   them. The propeller gives its weight F_w at a_p beyond the outer bearing and a
%   moment M there: at limit load F_w = nz_gyro m_prop g and M = M_gyro (LD-05, the
%   gyroscopic moment), at 1 g F_w = m_prop g and M = M_1P (the steady 1P moment of the
%   fatigue and life cases).
%   The two planes. The first plane holds the gear's F1 and C1 alone. The second holds
%   the gear's F2 and C2 and the propeller's F_w and M: the propeller loads are taken in
%   the plane of the separating force (the engine and the pinion above or below the
%   propeller axis, as on offset turboprops, so that the propeller weight lies in that
%   plane) and, with the couples, in the same direction as the gear's (conservative within
%   that plane): at each bearing and at each section the magnitudes of the gear's and the
%   propeller's contributions add, whether the pinion is above or below the propeller axis
%   and whatever the hand of the helix. With the gear at mid-span:
%     the gear at each bearing     R_g1 = |F1|/2 + 1000 |C1|/L_p,
%                                  R_g2 = |F2|/2 + 1000 |C2|/L_p           [N]
%     the gear at its section      M_g1 = (|F1| L_p/4 + 500 |C1|)/1000,
%                                  M_g2 = (|F2| L_p/4 + 500 |C2|)/1000     [N·m]
%     the propeller at the outer   F_w (1 + a_p/L_p) + 1000 M/L_p, at the inner
%     and inner bearings           F_w a_p/L_p + 1000 M/L_p                [N]
%     the propeller's moment       M_p = F_w a_p/1000 + M at the outer bearing, half of
%                                  it at the gear (zero at the inner bearing)  [N·m]
%   and for a case with the gear factor k (1, K_over or tau_j):
%     R_out = sqrt((k R_g1)^2 + (k R_g2 + F_w (1 + a_p/L_p) + 1000 M/L_p)^2)
%     R_in  = sqrt((k R_g1)^2 + (k R_g2 + F_w a_p/L_p + 1000 M/L_p)^2)
%     M_max = max(sqrt((k M_g1)^2 + (k M_g2 + M_p/2)^2), M_p)
%   the largest bending moment over the bearings, the gear and the propeller (each plane
%   linear between them, so the largest lies at the gear or at the outer bearing).
%   Steps:
%     - moments: M_alt = M_max at the rated torque and 1 g (fatigue: the steady moment,
%       which the rotating shaft sees as fully reversed bending), M_lim = M_max at limit
%       load (k = K_over, nz_gyro, M_gyro);
%     - legacy size_shaft from shaft_d0_prop on: fatigue with T_prop, M_alt and the
%       axial force thrust + Fa, limit load with K_over T_prop, M_lim and thrust +
%       K_over Fa (the thrust and the gear's axial force in the same direction,
%       conservative; the thrust is the design thrust in both, as on the carrier-driven
%       shaft);
%     - reactions R_out_lim, R_in_lim at limit load and R_out_1, R_in_1 at the rated
%       torque and 1 g;
%     - legacy bearing_req: the rollers over the mission, step j [t_j, R(tau_j, 1 g),
%       0], each with its limit-load reaction as static load; the QJ over the mission
%       and the thrust spectrum together, step j [t_j, 0, thrust_j + tau_j Fa] (the two
%       have the same time shares, 1/30, 28/30, 1/30: error gbd:arch:spectrum when they
%       differ), static load thrust + K_over Fa; bearing_req applies the 1.07 of the
%       QJ, no factor is added here;
%     - the first bending critical speed on rigid bearings by Dunkerley's formula over
%       the overhung propeller (legacy critical_speed 'overhung': stiffness
%       3 E I/(a_p^2 (L_p + a_p)) at the propeller) and the gear disc at mid-span
%       (48 E I/L_p^3), 1/w^2 = 1/w_p^2 + 1/w_d^2; the shaft's own mass and the
%       gyroscopic effect neglected, as on the carrier-driven shaft.
%   x has the fields of gbd.arch.layout.propShaft, which the views and the trace builders
%   read as they read those of a carrier-driven shaft: M_lim, M_alt [N·m],
%   sh (size_shaft), R_out_lim, R_in_lim, R_out_1, R_in_1 [N], QJ, roller_out, roller_in
%   (bearing_req), n_cr [rpm] and ncr_ok (n_cr >= ncr_margin n_cont_max n_prop); and
%   gear, which a carrier-driven shaft has not, the gear's share that the trace builders
%   read (gbd.arch.entries.shafts, bearings, critical): a struct with R1, R2 (R_g1, R_g2
%   [N]), M1, M2 (M_g1, M_g2 [N·m]), Fa [N] and m (m_gear [kg]). x is [] when size_shaft
%   finds no diameter up to shaft_d_max; top is then the legacy shaft_check at the
%   largest diameter it tried, which a message names (gbd.arch.layout.shaftReading),
%   and [] when a diameter passes.
%   gbd.arch.m0.run builds its propeller shaft with it.

x = [];
top = [];
mis = in.mission;
th = in.thrust_spectrum;
if size(mis, 1) ~= size(th, 1) || any(abs(mis(:, 1) - th(:, 1)) > 1e-12)
    error('gbd:arch:spectrum', ['The mission and the thrust spectrum must have the same time shares ' ...
        'for the QJ of a gear-driven propeller shaft.']);
end
a = in.prop_overhang;
Lp = in.prop_span;
g = struct('R1', abs(loads.F1) / 2 + 1e3 * abs(loads.C1) / Lp, ...
    'R2', abs(loads.F2) / 2 + 1e3 * abs(loads.C2) / Lp, ...
    'M1', (abs(loads.F1) * Lp / 4 + 500 * abs(loads.C1)) / 1e3, ...
    'M2', (abs(loads.F2) * Lp / 4 + 500 * abs(loads.C2)) / 1e3, ...
    'Fa', Fa, 'm', m_gear);
Fw1 = in.m_prop * in.g;                     % propeller weight at 1 g
Fw_lim = in.m_prop * in.nz_gyro * in.g;     % at the LD-05 load factor
p.M_lim = largestMoment(g, in.K_over, Fw_lim, in.M_gyro, a);
p.M_alt = largestMoment(g, 1, Fw1, in.M_1P, a);
limits = {in.T_prop, p.M_alt, in.thrust + Fa, in.K_over * in.T_prop, p.M_lim, in.thrust + in.K_over * Fa};
p.sh = size_shaft(limits{:}, in.shaft_d0_prop, in);
if isempty(p.sh)
    if nargout > 1
        top = largestCheck(limits, in.shaft_d0_prop, in);
    end
    return
end
[p.R_out_lim, p.R_in_lim] = reactions(g, in.K_over, Fw_lim, in.M_gyro, a, Lp);
[p.R_out_1, p.R_in_1] = reactions(g, 1, Fw1, in.M_1P, a, Lp);
d = p.sh.d_o;
[out, inner] = reactions(g, mis(:, 2), Fw1, in.M_1P, a, Lp);   % the mission steps
zero = zeros(size(mis, 1), 1);
p.QJ = bearing_req('QJ', [mis(:, 1), zero, th(:, 2) + mis(:, 2) * Fa], in.n_prop, in.thrust + in.K_over * Fa, d, in);
p.roller_out = bearing_req('roller', [mis(:, 1), out, zero], in.n_prop, p.R_out_lim, d, in);
p.roller_in = bearing_req('roller', [mis(:, 1), inner, zero], in.n_prop, p.R_in_lim, d, in);
w_p = critical_speed('overhung', d, p.sh.d_i, Lp, in.m_prop, a, in) * 2 * pi / 60;
I = pi / 64 * (d^4 - p.sh.d_i^4);
w_d = sqrt(48 * in.shaft_E * I / Lp^3 * 1e3 / m_gear);   % units as legacy critical_speed
p.n_cr = 1 / sqrt(1 / w_p^2 + 1 / w_d^2) * 60 / (2 * pi);
p.ncr_ok = p.n_cr >= in.ncr_margin * in.n_cont_max * in.n_prop;
p.gear = g;
x = p;
end

function M = largestMoment(g, k, Fw, Mp, a)
% The largest bending moment [N·m] with the gear's forces k times their rated value and
% the propeller's weight Fw [N] and moment Mp [N·m]: at the outer bearing the propeller's
% M_p alone, at the gear the gear's moment with half of M_p in the second plane.
Mout = Fw * a / 1e3 + Mp;
M = max(hypot(k * g.M1, k * g.M2 + Mout / 2), Mout);
end

function [Rout, Rin] = reactions(g, k, Fw, M, a, Lp)
% The outer and inner bearing reactions [N] with the gear's forces k times their rated
% value (k may be a column of factors) and the propeller's weight Fw [N] and moment M [N·m].
Rout = hypot(k * g.R1, k * g.R2 + Fw * (1 + a / Lp) + M * 1e3 / Lp);
Rin = hypot(k * g.R1, k * g.R2 + Fw * a / Lp + M * 1e3 / Lp);
end
