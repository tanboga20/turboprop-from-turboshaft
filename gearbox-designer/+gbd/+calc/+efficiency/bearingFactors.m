function [f0, f1] = bearingFactors()
%BEARINGFACTORS Palmgren's factors of the main and planet bearings, by type.
%   [f0, f1] = gbd.calc.efficiency.bearingFactors() gives structs with the fields roller, QJ and planet.
%     roller   cylindrical roller bearings of series NU 2: f0 2, f1 0.0003, recirculating oil
%              (Schaeffler medias, Friction and increases in temperature,
%              https://medias-at.schaeffler.com/en/friction-and-increases-in-temperature)
%     QJ       four-point bearings of series QJ 2: f0 9, oil injected (ISO/TR 14179-2:2001,
%              Table 4). medias has 2 for recirculating oil, but the heat NASA measured in ball
%              bearings with a split inner ring under an oil jet asks for 4.9 to 12.8 (NASA
%              TP-2275, TM X-68264; the range is the coefficient ball_drag of
%              data/thermal/coefficients.csv). f1 0.001 (P0/C0)^0.33 (medias), taken as 0.0005,
%              its value at P0/C0 = 0.12: an assumption of the app
%     planet   []: the factors follow from the rollers (gbd.calc.efficiency.planetFactors)

f0 = struct('roller', 2, 'QJ', 9, 'planet', []);
f1 = struct('roller', 0.0003, 'QJ', 0.0005, 'planet', []);
end
