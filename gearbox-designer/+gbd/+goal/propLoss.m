function P = propLoss(in, share, nu)
%PROPLOSS What the three bearings of the propeller shaft lose, without the loads of a gear.
%   P = gbd.goal.propLoss(in, share, nu) [W] at share of the design torque, with the
%   viscosity nu [mm²/s], for the propeller shaft the carrier drives
%   (gbd.arch.layout.propShaft): the same for every design of M1, M2 and M4, and less than
%   that of a design whose propeller shaft also carries a gear (M0, M3): the gear only adds to
%   the loads and the diameter, and of the mean diameters of all bores from that one on the
%   smallest is taken. The loads are those of gbd.calc.efficiency.designLosses: the 1P moment
%   and the weight on the rollers, the thrust of the largest mission step on the QJ.
%   Inf when no diameter is enough.

p = gbd.arch.layout.propShaft(in);
if isempty(p)
    P = Inf;
    return
end
[~, hi] = max(in.mission(:, 2));
F_a = in.thrust_spectrum(hi, 2) / in.mission(hi, 2);
one = @(d_m, P1, f1) (1e-7 * 2 * max(nu * in.n_prop, 2000)^(2/3) * d_m^3 + f1 * P1 * d_m) / 1000 * in.n_prop * 2 * pi / 60;
d = least('roller', p.sh.d_o, in);
P = one(d, p.R_out_1, 0.0003) + one(d, p.R_in_1, 0.0003) + one(least('QJ', p.sh.d_o, in), 1.5 * share * F_a, 0.0005);
end

function d_m = least(type, d, in)
d_m = min(arrayfun(@(x) gbd.calc.efficiency.meanDiameter(type, x), d : in.shaft_step : max(d, in.shaft_d_max)));
end
