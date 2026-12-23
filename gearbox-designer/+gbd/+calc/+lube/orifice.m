function [dp, Cd, Re] = orifice(Q, d, nu, rho, Cd_inf, l_d)
%ORIFICE The pressure a jet needs for its flow, in thin and in thick oil.
%   [dp, Cd, Re] = gbd.calc.lube.orifice(Q, d, nu, rho, Cd_inf, l_d) for the flow Q [L/min]
%   through a bore d [mm] whose length is l_d times d, oil of nu [mm²/s] and rho [kg/m³]:
%     dp   pressure drop rho/2 (v/Cd)² [kPa]
%     Cd   discharge coefficient [-], 1/Cd = 1/Cd_inf + 20 (1 + 2.25 l_d)/Re; Cd_inf is its
%          value in thin oil
%     Re   Reynolds number of the jet [-]
%   Q and d may be arrays of one size. Without flow dp is 0.
%   Relation: Lichtarowicz, Duggins and Markland (1965) in the form of the earlier T700
%   study, calc/oil_system/os_solve.m. Since Re = v d/nu, v/Cd is v/Cd_inf + 20 (1 + 2.25
%   l_d) nu/d: the relation gives no flow below a certain pressure. It is meant for Re
%   above about 10, a jet below that passes next to nothing.

v = Q / 6e4 ./ (pi / 4 * (d * 1e-3).^2);
Re = v .* d * 1e-3 / (nu * 1e-6);
Cd = 1 ./ (1 / Cd_inf + 20 * (1 + 2.25 * l_d) ./ Re);
dp = rho / 2 * (v ./ Cd).^2 / 1000;
dp(Q == 0) = 0;
end
