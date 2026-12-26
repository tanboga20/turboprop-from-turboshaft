function [x, top] = gearShaft(loads, Fa, T, n, L, discs, in)
%GEARSHAFT A shaft with gears between two roller bearings and a QJ: diameter, bearings, critical speed.
%   x = gbd.arch.layout.gearShaft(loads, Fa, T, n, L, discs, in)
%   [x, top] = gbd.arch.layout.gearShaft(...)
%
%   The shaft lies between two cylindrical roller bearings with the span L [mm]; a
%   four-point contact ball bearing (QJ), radially free, carries the axial force (the
%   layout of the first-stage shafts of rgb_layout, its stage1_shaft).
%     loads   the gear forces at the rated torque as beam loads (gbd.arch.layout.beam:
%             x, F1, F2, C1, C2)
%     Fa      axial force at the rated torque [N]
%     T, n    torque [N·m] and speed [rpm] of the shaft
%     discs   the gears as discs of the critical speed model: struct array with x [mm],
%             the place between the bearings, and m [kg]
%     in      sizing inputs (gbd.arch.baseInputs)
%   Steps:
%     - gbd.arch.layout.beam gives the bending moment M and the reactions of the rated
%       loads; R is the larger reaction;
%     - size_shaft gives the smallest diameter from shaft_d0_stage1 on: fatigue
%       with T, M and Fa, limit load with K_over times all three;
%     - bearing_req gives the roller bearing with the load steps tau_j R and the
%       QJ with the axial steps tau_j Fa, over the mission of in (time shares t_j, torque
%       shares tau_j), static loads K_over R and K_over Fa; bearing_req applies the 1.07
%       of the QJ, no factor is added here;
%     - the first bending critical speed on rigid bearings: each disc at its place x_k
%       with the stiffness k_k = 3 E I L/(x_k^2 (L - x_k)^2) (48 E I/L^3 at mid-span),
%       w_k^2 = k_k/m_k, combined with the shaft's own mass (w_s as
%       critical_speed, 'simply_supported') by Dunkerley's formula,
%       1/w^2 = sum(1/w_k^2) + 1/w_s^2.
%   x has the fields of rgb_layout's shaft: M [N·m], R, F_a [N], n [rpm], sh (size_shaft),
%   roller and QJ (bearing_req), n_cr [rpm] and ncr_ok (n_cr >= ncr_margin n_cont_max n).
%   With one gear at mid-span x equals that shaft. x is [] when size_shaft finds
%   no diameter up to shaft_d_max; top is then shaft_check at the largest
%   diameter it tried, which a message names (gbd.arch.layout.shaftReading), and []
%   when a diameter passes.

x = [];
top = [];
B = gbd.arch.layout.beam(L, loads);
s.M = B.M;
s.R = max(B.R0, B.RL);
s.F_a = Fa;
s.n = n;
limits = {T, s.M, Fa, in.K_over * T, in.K_over * s.M, in.K_over * Fa};
s.sh = size_shaft(limits{:}, in.shaft_d0_stage1, in);
if isempty(s.sh)
    if nargout > 1
        top = largestCheck(limits, in.shaft_d0_stage1, in);
    end
    return
end
mis = in.mission;                           % loads follow the torque, speed constant
zero = zeros(size(mis, 1), 1);
s.roller = gbd.arch.layout.steelRating(bearing_req('roller', [mis(:, 1), s.R * mis(:, 2), zero], n, in.K_over * s.R, s.sh.d_o, in), in);
% The static equivalent load of the QJ is its axial load at limit load, P_0 = F_a, on the
% conservative side: ISO 76:2006, 5.2.1, formulas (5) and (6) with Table 2 (PDF p. 15),
% give a double-row angular contact ball bearing of 35 deg X_0 = 1 and Y_0 = 0.58, the
% factors the catalogues take for a four-point contact bearing (the help of the bearing
% calculator, bearing_m_P0_qj), so P_0r = max(F_r + 0.58 F_a, F_r) = 0.58 F_a without a
% radial load, and P_0 = F_a asks for 1/0.58 = 1.72 times the static rating.
s.QJ = gbd.arch.layout.steelRating(bearing_req('QJ', [mis(:, 1), zero, Fa * mis(:, 2)], n, in.K_over * Fa, s.sh.d_o, in), in);
s.n_cr = criticalSpeed(s.sh.d_o, s.sh.d_i, L, discs, in);
s.ncr_ok = s.n_cr >= in.ncr_margin * in.n_cont_max * n;
x = s;
end

function n_cr = criticalSpeed(d_o, d_i, L, discs, in)
% Dunkerley's formula over the discs and the shaft's own mass; units as
% critical_speed (E in N/mm^2, lengths in mm, stiffness in N/m).
E = in.shaft_E;
I = pi / 64 * (d_o^4 - d_i^4);
m_sh = gbd.mat.rho(in, 'shaft') * pi / 4 * (d_o^2 - d_i^2) * L;
w_s = (pi / (L / 1000))^2 * sqrt(E * 1e6 * I * 1e-12 / (m_sh / (L / 1000)));
flex = 1 / w_s^2;
for d = reshape(discs, 1, [])
    k = 3 * E * I * L / (d.x^2 * (L - d.x)^2) * 1e3;
    flex = flex + d.m / k;
end
n_cr = 1 / sqrt(flex) * 60 / (2 * pi);
end
