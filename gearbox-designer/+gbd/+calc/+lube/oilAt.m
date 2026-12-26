function o = oilAt(oil, T)
%OILAT The oil at any temperature, from a cold start to the hot return line.
%   o = gbd.calc.lube.oilAt(oil, T) has the fields of gbd.calc.shared.oil (nu [mm²/s], eta
%   [mPa·s], rho [kg/m³], cp [J/(kg·K)], name) at the temperatures T [°C].
%
%   oil: an id of data/oils.csv or a struct of its values as gbd.calc.shared.oil takes it.
%   The viscosity line through the values at 40 and 100 °C gives far too thick an oil in the
%   cold. So below 40 °C the line runs through the value at 40 °C and one measured in the
%   cold: nu_cold [mm²/s] at T_cold [°C], from data/oils_cold.csv or, for a struct, from its
%   fields of these names. Without them the line of 40 and 100 °C goes on.
%   Relation: Walther's line, log10(log10(nu + 0.7)) over log10(T) (ASTM D341).

o = gbd.calc.shared.oil(oil, T);
if isstruct(oil)
    P = oil;
else
    P = values(oil);
end
if ~isfield(P, 'nu_cold') || isempty(P.nu_cold)
    return
end
cold = T < 40;
line = @(nu) log10(log10(nu + 0.7));
x = @(t) log10(t + 273.15);
slope = (line(P.nu_cold) - line(P.nu40)) / (x(P.T_cold) - x(40));
o.nu(cold) = 10.^(10.^(line(P.nu40) + slope * (x(T(cold)) - x(40)))) - 0.7;
o.eta = o.nu .* o.rho * 1e-3;
end

function P = values(id)
% The values of a library oil that its cold line needs; no fields where it has none.
P = struct();
warm = gbd.calc.shared.oil();
file = fullfile(fileparts(fileparts(fileparts(fileparts(mfilename('fullpath'))))), 'data', 'oils_cold.csv');
cold = gbd.lib.readLibrary(file, {'T_cold', 'nu_cold'});
i = find(strcmp(warm.id, id));
k = find(strcmp(cold.id, id));
if isscalar(i) && isscalar(k)
    P = struct('nu40', warm.nu40(i), 'nu_cold', cold.nu_cold(k), 'T_cold', cold.T_cold(k));
end
end
