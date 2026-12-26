function P = propLoss(in, share, nu, sized)
%PROPLOSS What the three bearings of the propeller shaft lose, without the loads of a gear.
%   P = gbd.goal.propLoss(in, share, nu)
%   P = gbd.goal.propLoss(in, share, nu, sized) [W] at share of the design torque, with the
%   viscosity nu [mm²/s], for the propeller shaft the carrier drives
%   (gbd.arch.layout.propShaft): the same for every design of M1, M2 and M4, and less than
%   that of a design whose propeller shaft also carries a gear (M0, M3): the gear only adds to
%   the loads and the diameter, and of the mean diameters of all bores from that one on the
%   smallest is taken. The loads are those of gbd.calc.efficiency.designLosses: the 1P moment
%   and the weight on the rollers, the thrust of the largest mission step on the QJ.
%   sized (false) true starts at the thinnest one gbd.size.shafts can give it.
%   Inf when no diameter is enough.

p = gbd.arch.layout.propShaft(in);
if isempty(p)
    P = Inf;
    return
end
[~, hi] = max(in.mission(:, 2));
F_a = in.thrust_spectrum(hi, 2) / in.mission(hi, 2);
[f0, f1] = gbd.calc.efficiency.bearingFactors();
one = @(type, d_m, P1) gbd.calc.efficiency.bearingLoss(d_m, in.n_prop, nu, P1, f0.(type), f1.(type)).P;
d_o = p.sh.d_o;
if nargin > 3 && sized
    d_o = d_o - in.shaft_step * thinner(d_o, in);
end
d = least('roller', d_o, in);
P = one('roller', d, p.R_out_1) + one('roller', d, p.R_in_1) + one('QJ', least('QJ', d_o, in), 1.5 * share * F_a);
end

function d_m = least(type, d, in)
d_m = min(arrayfun(@(x) gbd.calc.efficiency.meanDiameter(type, x), d : in.shaft_step : max(d, in.shaft_d_max)));
end
