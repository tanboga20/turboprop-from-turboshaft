function [prop, top] = propShaft(in)
%PROPSHAFT The propeller shaft driven by a carrier: diameter, bearings, critical speed.
%   prop = gbd.arch.layout.propShaft(in)
%   [prop, top] = gbd.arch.layout.propShaft(in)
%
%   The propeller shaft block of rgb_layout (rgb_layout.m:53-73), for any
%   architecture whose last stage is a planetary stage: the carrier delivers pure torque,
%   the shaft has a roller bearing and a QJ at the outer bearing and a roller bearing at
%   the inner one (span prop_span), and the propeller is overhung by prop_overhang. in
%   are the sizing inputs (gbd.arch.baseInputs).
%     - moments at the outer bearing: M_lim = nz_gyro m_prop g a + M_gyro at limit load
%       (14 CFR 23.371) and M_alt = M_1P + m_prop g a for fatigue;
%     - size_shaft from shaft_d0_prop on: fatigue with T_prop, M_alt and the
%       thrust, limit load with K_over T_prop, M_lim and the thrust;
%     - reactions F_w (1 + a/L_p) + M/L_p (outer) and F_w a/L_p + M/L_p (inner), at
%       limit load (F_w = nz_gyro m_prop g, M = gbd.arch.layout.limitMoment: M_gyro, or M_1P
%       where it is larger) and at 1 g (F_w = m_prop g,
%       M = M_1P);
%     - bearing_req: the QJ over the thrust spectrum, the rollers with their 1 g
%       reaction and their limit-load reaction as static load;
%     - critical_speed ('overhung'): the propeller mass a beyond the outer bearing.
%   prop has the fields of rgb_layout's shaft (L.prop of rgb_layout): M_lim, M_alt [N·m],
%   sh (size_shaft), R_out_lim, R_in_lim, R_out_1, R_in_1 [N], QJ, roller_out, roller_in
%   (bearing_req), n_cr [rpm] and ncr_ok (n_cr >= ncr_margin n_cont_max n_prop). prop is
%   [] when size_shaft finds no diameter up to shaft_d_max; top is then the
%   shaft_check at the largest diameter it tried, which a message names
%   (gbd.arch.layout.shaftReading), and [] when a diameter passes.

a = in.prop_overhang;
Lp = in.prop_span;
Fw1 = in.m_prop * in.g;                     % propeller weight at 1 g
Fw_lim = in.m_prop * in.nz_gyro * in.g;     % at the load factor of 14 CFR 23.371
[M_alt, M_lim] = gbd.arch.layout.propMoments(in);   % at the outer bearing
p.M_lim = M_lim;
p.M_alt = M_alt;                            % fatigue: 1P moment and 1 g weight
limits = {in.T_prop, p.M_alt, in.thrust, in.K_over * in.T_prop, p.M_lim, in.thrust};
p.sh = size_shaft(limits{:}, in.shaft_d0_prop, in);
top = [];
if isempty(p.sh)
    prop = [];
    if nargout > 1
        top = largestCheck(limits, in.shaft_d0_prop, in);
    end
    return
end
M_top = gbd.arch.layout.limitMoment(in);    % M_gyro, or M_1P where it is larger
p.R_out_lim = Fw_lim * (1 + a / Lp) + M_top * 1e3 / Lp;
p.R_in_lim = Fw_lim * a / Lp + M_top * 1e3 / Lp;
p.R_out_1 = Fw1 * (1 + a / Lp) + in.M_1P * 1e3 / Lp;
p.R_in_1 = Fw1 * a / Lp + in.M_1P * 1e3 / Lp;
d = p.sh.d_o;
th = in.thrust_spectrum;
% The static equivalent load of the QJ is its axial load at limit load, P_0 = F_a, on the
% conservative side: ISO 76:2006, 5.2.1, formulas (5) and (6) with Table 2 (PDF p. 15),
% give a double-row angular contact ball bearing of 35 deg X_0 = 1 and Y_0 = 0.58, the
% factors the catalogues take for a four-point contact bearing (the help of the bearing
% calculator, bearing_m_P0_qj), so P_0r = max(F_r + 0.58 F_a, F_r) = 0.58 F_a without a
% radial load, and P_0 = F_a asks for 1/0.58 = 1.72 times the static rating.
p.QJ = gbd.arch.layout.steelRating(bearing_req('QJ', [th(:, 1), zeros(size(th, 1), 1), th(:, 2)], in.n_prop, in.thrust, d, in), in);
p.roller_out = gbd.arch.layout.steelRating(bearing_req('roller', [1, p.R_out_1, 0], in.n_prop, p.R_out_lim, d, in), in);
p.roller_in = gbd.arch.layout.steelRating(bearing_req('roller', [1, p.R_in_1, 0], in.n_prop, p.R_in_lim, d, in), in);
p.n_cr = critical_speed('overhung', d, p.sh.d_i, Lp, in.m_prop, a, in);
p.ncr_ok = p.n_cr >= in.ncr_margin * in.n_cont_max * in.n_prop;
prop = p;
end
