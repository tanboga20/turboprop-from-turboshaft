function [f0, f1] = planetFactors(L_w, D_w, d)
%PLANETFACTORS Palmgren's friction factors of a planet bearing, by the shape of its rollers.
%   [f0, f1] = gbd.calc.efficiency.planetFactors(L_w, D_w, d) for the roller length L_w and
%   diameter D_w and the diameter d of the pin the rollers run on [mm]. The rollers of a planet
%   run in a cage between the pin and the bore of the planet, without rings of their own. By
%   the length over the diameter of a roller:
%     1 or less    a cylindrical roller bearing of series 2: f0 = 2, f1 = 0.0003
%     3 or more    a needle roller and cage assembly, series K: f0 = 18 B/(33 + d), f1 = 0.0005,
%                  with the roller length as the width B
%     between      in a straight line between the two
%   Arrays that expand against each other: many bearings at once.
%   Both rows are of Schaeffler medias, Friction and increases in temperature, for recirculating
%   oil (https://medias-at.schaeffler.com/en/friction-and-increases-in-temperature). The two
%   ratios, the line between them and B = L_w are assumptions of the app. ISO/TR 14179-2:2001,
%   Tables 4 and 5, gives needle bearings f0 = 24 with injected oil and f1 = 0.002 without
%   regard to their width. That makes more heat; the newer row for this very build is taken.

needle = 18 * L_w ./ (33 + d);
share = min(max((L_w ./ D_w - 1) / 2, 0), 1);
f0 = 2 + share .* (needle - 2);
f1 = 0.0003 + share * 0.0002;
end
