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
%     in      sizing inputs (gbd.arch.baseInputs)
%   Load cases. The gear's forces follow the torque: at the rated torque they are the
%   loads, at limit load K_over times them, in step j of the mission tau_j times
%   them. The propeller gives its weight F_w at a_p beyond the outer bearing and a
%   moment M there: at limit load F_w = nz_gyro m_prop g and M = M_gyro (the
%   gyroscopic moment), at 1 g F_w = m_prop g and M = M_1P (the steady 1P moment of the
%   fatigue and life cases).
%   The planes. The first plane holds the gear's F1 and C1, the second its F2 and C2, and
%   the gear's share at a bearing or at its section is the resultant of the two. The
%   propeller's loads add to that resultant by magnitude, at each bearing and at each
%   section: a worst-direction sum, an upper bound independent of the plane. Neither the
%   orientation of the gearbox (the pinion above, below or beside the propeller axis,
%   which sets the plane of the weight) nor the plane of the 1P or gyroscopic moment
%   (which the flight condition sets) is an input, and loads placed in one plane can
%   fall below that bound; rgb_layout adds the propeller's loads in the same way
%   on the carrier-driven shaft. The hand of the helix is not known either, so in each
%   plane the gear's couple adds to its force. With the gear at mid-span:
%     the gear at each bearing     R_g1 = |F1|/2 + 1000 |C1|/L_p,
%                                  R_g2 = |F2|/2 + 1000 |C2|/L_p           [N]
%     the gear at its section      M_g1 = (|F1| L_p/4 + 500 |C1|)/1000,
%                                  M_g2 = (|F2| L_p/4 + 500 |C2|)/1000     [N·m]
%     the propeller at the outer   F_w (1 + a_p/L_p) + 1000 M/L_p, at the inner
%     and inner bearings           F_w a_p/L_p + 1000 M/L_p                [N]
%     the propeller's moment       M_p = F_w a_p/1000 + M at the outer bearing, half of
%                                  it at the gear (zero at the inner bearing)  [N·m]
%   and for a case with the gear factor k (1, K_over or tau_j):
%     R_out = k sqrt(R_g1^2 + R_g2^2) + F_w (1 + a_p/L_p) + 1000 M/L_p
%     R_in  = k sqrt(R_g1^2 + R_g2^2) + F_w a_p/L_p + 1000 M/L_p
%     M_max = max(k sqrt(M_g1^2 + M_g2^2) + M_p/2, M_p)
%   the largest bending moment over the bearings, the gear and the propeller (the
%   gear's resultant and the propeller's moment each grow linearly from a bearing to the
%   gear, so their sum is largest at the gear or at the outer bearing).
%   Steps:
%     - moments: M_alt = M_max at the rated torque and 1 g (fatigue: the steady moment,
%       which the rotating shaft sees as fully reversed bending), M_lim = M_max at limit
%       load (k = K_over, nz_gyro, M_gyro);
%     - size_shaft from shaft_d0_prop on: fatigue with T_prop, M_alt and the
%       axial force thrust + Fa, limit load with K_over T_prop, M_lim and thrust +
%       K_over Fa (the thrust and the gear's axial force in the same direction, the
%       worst one; the thrust is the design thrust in both, as on the carrier-driven
%       shaft);
%     - reactions R_out_lim, R_in_lim at limit load and R_out_1, R_in_1 at the rated
%       torque and 1 g;
%     - bearing_req: the rollers over the mission, step j [t_j, R(tau_j, 1 g),
%       0], each with its limit-load reaction as static load; the QJ over the mission
%       and the thrust spectrum together, step j [t_j, 0, thrust_j + tau_j Fa] (the two
%       have the same time shares, 1/30, 28/30, 1/30: error gbd:arch:spectrum when they
%       differ), static load thrust + K_over Fa; bearing_req applies the 1.07 of the
%       QJ, no factor is added here;
%     - the first bending critical speed on rigid bearings by Dunkerley's formula over
%       the overhung propeller (critical_speed 'overhung': stiffness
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
%   finds no diameter up to shaft_d_max; top is then shaft_check at the
%   largest diameter it tried, which a message names (gbd.arch.layout.shaftReading),
%   and [] when a diameter passes.
%   gbd.arch.m0.run and gbd.arch.m3.run build their propeller shafts with it.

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
Fw_lim = in.m_prop * in.nz_gyro * in.g;     % at the load factor of 14 CFR 23.371
[Mout_alt, Mout_lim] = gbd.arch.layout.propMoments(in);   % the propeller's own, outer bearing
p.M_lim = largestMoment(g, in.K_over, Mout_lim);
p.M_alt = largestMoment(g, 1, Mout_alt);
limits = {in.T_prop, p.M_alt, in.thrust + Fa, in.K_over * in.T_prop, p.M_lim, in.thrust + in.K_over * Fa};
p.sh = size_shaft(limits{:}, in.shaft_d0_prop, in);
if isempty(p.sh)
    if nargout > 1
        top = largestCheck(limits, in.shaft_d0_prop, in);
    end
    return
end
[p.R_out_lim, p.R_in_lim] = reactions(g, in.K_over, Fw_lim, gbd.arch.layout.limitMoment(in), a, Lp);
[p.R_out_1, p.R_in_1] = reactions(g, 1, Fw1, in.M_1P, a, Lp);
d = p.sh.d_o;
[out, inner] = reactions(g, mis(:, 2), Fw1, in.M_1P, a, Lp);   % the mission steps
zero = zeros(size(mis, 1), 1);
% The static equivalent load of the QJ is its axial load at limit load, P_0 = F_a, on the
% conservative side: ISO 76:2006, 5.2.1, formulas (5) and (6) with Table 2 (PDF p. 15),
% give a double-row angular contact ball bearing of 35 deg X_0 = 1 and Y_0 = 0.58, the
% factors the catalogues take for a four-point contact bearing (the help of the bearing
% calculator, bearing_m_P0_qj), so P_0r = max(F_r + 0.58 F_a, F_r) = 0.58 F_a without a
% radial load, and P_0 = F_a asks for 1/0.58 = 1.72 times the static rating.
p.QJ = gbd.arch.layout.steelRating(bearing_req('QJ', [mis(:, 1), zero, th(:, 2) + mis(:, 2) * Fa], in.n_prop, in.thrust + in.K_over * Fa, d, in), in);
p.roller_out = gbd.arch.layout.steelRating(bearing_req('roller', [mis(:, 1), out, zero], in.n_prop, p.R_out_lim, d, in), in);
p.roller_in = gbd.arch.layout.steelRating(bearing_req('roller', [mis(:, 1), inner, zero], in.n_prop, p.R_in_lim, d, in), in);
w_p = critical_speed('overhung', d, p.sh.d_i, Lp, in.m_prop, a, in) * 2 * pi / 60;
I = pi / 64 * (d^4 - p.sh.d_i^4);
w_d = sqrt(48 * in.shaft_E * I / Lp^3 * 1e3 / m_gear);   % units as critical_speed
p.n_cr = 1 / sqrt(1 / w_p^2 + 1 / w_d^2) * 60 / (2 * pi);
p.ncr_ok = p.n_cr >= in.ncr_margin * in.n_cont_max * in.n_prop;
p.gear = g;
x = p;
end

function M = largestMoment(g, k, Mout)
% The largest bending moment [N·m] with the gear's forces k times their rated value and
% the propeller's own moment Mout at the outer bearing [N·m] (propMoments): at the outer
% bearing Mout alone, at the gear the resultant of the gear's moments with half of Mout
% added by magnitude (the worst direction).
M = max(k * hypot(g.M1, g.M2) + Mout / 2, Mout);
end

function [Rout, Rin] = reactions(g, k, Fw, M, a, Lp)
% The outer and inner bearing reactions [N] with the gear's forces k times their rated
% value (k may be a column of factors) and the propeller's weight Fw [N] and moment M
% [N·m], added to the resultant of the gear's share by magnitude (the worst direction).
Rout = k * hypot(g.R1, g.R2) + (Fw * (1 + a / Lp) + M * 1e3 / Lp);
Rin = k * hypot(g.R1, g.R2) + (Fw * a / Lp + M * 1e3 / Lp);
end
