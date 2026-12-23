function X = gearShafts(in, r, L, T, n, share, E)
%GEARSHAFTS The shafts that carry a gear midway between two rollers, for many gears at once.
%   X = gbd.goal.gearShafts(in, r, L, T, n, share, E)
%
%   The shafts of legacy rgb_layout (stage1_shaft): the forces r.Ft, r.Fr and r.Fa [N] of the
%   mesh act at mid-span L [mm], the axial one at the radius r.rg [mm] of the gear; T [N·m]
%   and n [rpm] are the torque and speed. All are arrays that expand against each other. X
%   has the fields
%     d       the outer diameter legacy size_shaft gives [mm]; Inf when none is enough
%     loss    what its two rollers and its QJ lose at the torque share of the design torque [W]
%             (gbd.calc.efficiency.bearingLoss with the factors and the mean diameters
%             gbd.calc.efficiency.designLosses takes); E holds nu, the viscosity [mm²/s]
%   The relations are those of legacy shaft_check, written for arrays; GoalMeasureTest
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
[dm, bores] = means(in);
[~, k] = ismember(X.d, bores);
[roller, qj] = deal(NaN(size(k)));
roller(k > 0) = dm(k(k > 0), 1);
qj(k > 0) = dm(k(k > 0), 2);
P = @(d_m, P1, f1) (1e-7 * 2 * max(E.nu * abs(n), 2000).^(2/3) .* d_m.^3 + f1 * P1 .* d_m) / 1000 .* abs(n) * 2 * pi / 60;
X.loss = 2 * P(roller, share .* R, 0.0003) + P(qj, 1.5 * share .* abs(r.Fa), 0.0005);
X.loss(k == 0) = Inf;
end

function ok = enough(d, in, T, M, Fa)
% Legacy shaft_check: fatigue on the Goodman line, no yielding and no break at limit load.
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

function [dm, bores] = means(in)
% The mean diameters of a roller and a QJ for every diameter a shaft can take [mm].
persistent kept key
bores = in.shaft_d0_stage1 : in.shaft_step : in.shaft_d_max;
if ~isequal(key, bores)
    kept = [arrayfun(@(d) gbd.calc.efficiency.meanDiameter('roller', d), bores).', ...
        arrayfun(@(d) gbd.calc.efficiency.meanDiameter('QJ', d), bores).'];
    key = bores;
end
dm = kept;
end
