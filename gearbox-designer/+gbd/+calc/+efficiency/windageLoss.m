function P = windageLoss(d, b, n, mu_mist)
%WINDAGELOSS The windage loss of one gear turning in the air-oil mist of the gearbox.
%   P = gbd.calc.efficiency.windageLoss(d, b, n, mu_mist) [W]
%     d         pitch diameter [mm]
%     b         face width [mm]
%     n         speed [rpm]
%     mu_mist   the viscosity mu of the source's mist term 0.028 mu + 0.019 [mPa·s]: the
%               dynamic viscosity of the oil. The term itself makes the mist, 34.25 parts
%               of air (0.019) to one of oil (1/35.25 = 0.028)
%   P = 2.82e-7 (1 + 2.3 b/R) n^2.8 R^4.6 (0.028 mu + 0.019)^0.2 in kW, R = d/2 in m.
%   Arrays that expand against each other: many gears at once.
%   Source: NASA TM-83716 (Anderson, Loewenthal and Black, 1984), eq. (8), the pinion and
%   the gear of a pair on fixed axes; NASA TM-81426, eqs. (5) and (6), gives the mist, the
%   air at 339 K and the base of the relation, measured windage of turbine discs. It is
%   meant for jet lubrication: no gear dips into oil.

R = d / 2000;
P = 1000 * 2.82e-7 * (1 + 2.3 * b / 1000 ./ R) .* abs(n).^2.8 .* R.^4.6 * (0.028 * mu_mist + 0.019)^0.2;
end
