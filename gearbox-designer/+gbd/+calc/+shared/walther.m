function nu = walther(nu40, nu100, T)
%WALTHER The kinematic viscosity of an oil at a temperature from two measured points.
%   nu = gbd.calc.shared.walther(nu40, nu100, T) is the viscosity [mm²/s] at the
%   temperatures T [°C] (an array; nu has its size) of an oil of viscosity nu40 at 40 °C
%   and nu100 at 100 °C, by the two-point fit of ASTM D341:
%     log10(log10(nu + 0.7)) = A - B log10(T + 273.15)
%   with A and B through the two points. nu is NaN where the inputs are invalid: a
%   viscosity that is no positive finite number above 0.3 mm²/s (where the fit has no
%   value), nu40 not above nu100, or a temperature at or below absolute zero.

nu = NaN(size(T));
if ~(isnumeric(nu40) && isscalar(nu40) && isnumeric(nu100) && isscalar(nu100) && isnumeric(T)) ...
        || ~(isfinite(nu40) && isfinite(nu100) && nu100 > 0.3 && nu40 > nu100)
    return
end
Y = @(v) log10(log10(v + 0.7));
X = @(t) log10(t + 273.15);
B = (Y(nu40) - Y(nu100)) / (X(100) - X(40));
A = Y(nu40) + B * X(40);
ok = isfinite(T) & T > -273.15;
nu(ok) = 10.^(10.^(A - B * X(T(ok)))) - 0.7;
end
