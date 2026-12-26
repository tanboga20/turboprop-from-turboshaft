function x_mm = carburizeDepth(t_h, T_K, Cs, C0)
%CARBURIZEDEPTH The case depth a time in the carburizing furnace gives.
%   x_mm = gbd.prod.carburizeDepth(t_h, T_K, Cs, C0): the depth [mm] at which the steel holds
%   0.40 % carbon after t_h hours at the temperature T_K [K], Cs the carbon of the surface and
%   C0 that of the steel before [%]:
%     (0.40 - C0)/(Cs - C0) = 1 - erf(x/(2 sqrt(D t))),  D = 16.2e-6 exp(-137800/(8.314 T)) m²/s
%   0.40 % carbon hardens to about 50 HRC. Valid from 800 to 1000 °C with C0 < 0.40 < Cs; NaN
%   outside.
%   The relation leaves out what the alloying elements do and gives a depth on the low side:
%   0.79 mm for the 9310 gears of NASA/TM-2007-214914 (1172 K, 8 h, taken with Cs 1.0), whose
%   case is 0.97 mm deep.
%   Source: Gear Technology, March/April 2016, pp. 56-57, (2), (3) and (6).

ok = T_K >= 1073.15 - 1e-9 && T_K <= 1273.15 + 1e-9 && C0 >= 0 && C0 < 0.40 && Cs > 0.40;
if ~ok
    x_mm = NaN(size(t_h));
    return
end
D = 16.2e-6 * exp(-137800 / (8.314 * T_K));
x_mm = 1000 * 2 * erfinv(1 - (0.40 - C0) / (Cs - C0)) * sqrt(D * 3600 * t_h);
end
