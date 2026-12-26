function a = pressureViscosity(T)
%PRESSUREVISCOSITY The pressure-viscosity coefficient of the two aircraft oils.
%   a = gbd.calc.film.pressureViscosity(T) in 1/GPa at the temperatures T [°C]. It falls in a
%   straight line from 12.7e-5 in²/lb at 100 °F to 8.4e-5 at 300 °F, for MIL-PRF-23699 and
%   MIL-PRF-7808 alike.
%   Source: P. Lynwander, Gear Technology, May/June 1985, Fig. 6, read off; the example of the
%   article has 11.4e-5 at 160 °F.

PSI = 6894.757;                             % Pa
a = (12.7 - (1.8 * T + 32 - 100) * (12.7 - 8.4) / 200) * 1e-5 / PSI * 1e9;
end
