function W = pump(Q, dp, eta_v, eta_hm)
%PUMP The power of an oil pump.
%   W = gbd.calc.lube.pump(Q, dp, eta_v, eta_hm) for the delivered flow Q [L/min], the
%   pressure rise dp [kPa] and the volumetric and hydromechanical efficiencies [-]:
%     P_hyd  power given to the oil, dp Q [W]
%     P      shaft power, dp Q/(eta_v eta_hm) [W]

P_hyd = dp * 1000 * Q / 6e4;
W = struct('P_hyd', P_hyd, 'P', P_hyd / (eta_v * eta_hm));
end
