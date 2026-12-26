function X = gearShafts(in, r, L, T, n, share, E, sized)
%GEARSHAFTS The shafts that carry a gear midway between two rollers, for many gears at once.
%   X = gbd.goal.gearShafts(in, r, L, T, n, share, E)
%   X = gbd.goal.gearShafts(in, r, L, T, n, share, E, sized)
%
%   The shafts of rgb_layout (stage1_shaft): the forces r.Ft, r.Fr and r.Fa [N] of the
%   mesh act at mid-span L [mm], the axial one at the radius r.rg [mm] of the gear; T [N·m]
%   and n [rpm] are the torque and speed. All are arrays that expand against each other. X
%   has the fields
%     d       the outer diameter size_shaft gives [mm]; Inf when none is enough
%     y       how far it bends at the gear under Ft and Fr [mm]
%     loss    what its two rollers and its QJ lose at the torque share of the design torque [W]
%             (gbd.calc.efficiency.bearingLoss with the factors and the mean diameters
%             gbd.calc.efficiency.designLosses takes); E holds nu, the viscosity [mm²/s]. With
%             sized (false) true the least they lose with any diameter gbd.size.shafts can give
%     M       the bending moment at the gear [N·m]
%   The relations are those of shaft_check, written for arrays; GoalMeasureTest
%   compares them with the shafts of whole designs.

M = sqrt((r.Ft .* L / 4).^2 + (r.Fr .* L / 4 + r.Fa .* r.rg / 2).^2) / 1e3;
R = hypot(r.Ft / 2, r.Fr / 2 + r.Fa .* r.rg ./ L);
M = M + 0 * T;
X.d = Inf(size(M));
open = true(size(M));
for d = in.shaft_d0_stage1 : in.shaft_step : in.shaft_d_max
    ok = open & enough(d, in, T, M, r.Fa);
    X.d(ok) = d;
    open = open & ~ok;
    if ~any(open, 'all')
        break
    end
end
X.y = bending(in, X.d, hypot(r.Ft, r.Fr), L);
X.M = M;
X.loss = bearingLosses(in, X.d, n, R, r.Fa, struct('nu', E.nu, 'share', share, 'sized', nargin > 7 && sized));
end

function ok = enough(d, in, T, M, Fa)
% shaft_check: fatigue on the Goodman line, no yielding and no break at limit load.
d_i = in.shaft_bore * d;
A = pi / 4 * (d^2 - d_i^2);
W = pi / 32 * (d^4 - d_i^4) / d;
sigma_a = in.Kf * M * 1e3 / W;
sigma_m = sqrt((Fa / A).^2 + 3 * (in.Kfs * T * 1e3 / (2 * W)).^2);
k_b = 1.51 * d^(-0.157);
if d <= 51
    k_b = 1.24 * d^(-0.107);
end
S_e = min(0.5 * in.shaft_su, 700) * in.ka * k_b * in.ke;
n_f = 1 ./ (sigma_a / S_e + sigma_m / in.shaft_su);
K = in.K_over;
sigma = sqrt((K * M * 1e3 / W + K * Fa / A).^2 + 3 * (K * T * 1e3 / (2 * W)).^2);
ok = n_f >= in.nf_min * (1 - 1e-12) & in.shaft_sy ./ sigma >= 1 - 1e-12 ...
    & in.shaft_su ./ (in.ult_factor * sigma) >= 1 - 1e-12;
end
