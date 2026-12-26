function [T, oil, T_in, T_out] = oilMean(res)
%OILMEAN The mean temperature of a design's oil between the inlet and the outlet, at take-off.
%   [T, oil, T_in, T_out] = gbd.calc.film.oilMean(res) for a result res of gbd.run with a design:
%     T       (T_in + T_out)/2 [°C]
%     oil     id of the oil (gbd.calc.shared.oil)
%     T_in    the oil at the inlet, that of the lubrication calculator [°C]
%     T_out   T_in plus the losses at take-off over flow times specific heat [°C]. The housing
%             is taken to give no heat away: the oil comes out a little warmer than it does
%   The flow is the one the lubrication calculator finds for the losses at the maximum
%   continuous power (gbd.therm.oilFlows).

F = gbd.therm.oilFlows(res);
top = 1;                                    % the take-off power over the continuous one
if isfield(res.params, 'P_MC_kW') && isfinite(res.params.P_MC_kW)
    top = res.R.in.P / (1000 * res.params.P_MC_kW);
end
D = gbd.calc.efficiency.designLosses(res, struct('f_T', top));
oil = F.oil;
T_in = F.T_feed;
T_out = T_in + D.P_loss / (sum(structfun(@(x) x, F.mcp)) + F.leak);
T = (T_in + T_out) / 2;
end
