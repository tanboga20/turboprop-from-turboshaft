function nu1 = ratedViscosity(n, Dpw)
%RATEDVISCOSITY The reference kinematic viscosity nu1 of a rolling bearing.
%   nu1 = gbd.calc.bearing.ratedViscosity(n, Dpw) is nu1 [mm²/s] at the speed n [rpm]
%   of a bearing of pitch diameter Dpw [mm] (about (d + D)/2), by ISO 281:2007, 9.3.3.3:
%     n < 1000 rpm   nu1 = 45000 n^-0.83 Dpw^-0.5    Equation (28)
%     otherwise      nu1 = 4500 n^-0.5 Dpw^-0.5      Equation (29)
%   n and Dpw are arrays of one size (or scalars); nu1 has their size.

nu1 = 4500 .* n.^-0.5 .* Dpw.^-0.5;
low = 45000 .* n.^-0.83 .* Dpw.^-0.5;
slow = (n < 1000) & true(size(nu1));
nu1(slow) = low(slow);
end
