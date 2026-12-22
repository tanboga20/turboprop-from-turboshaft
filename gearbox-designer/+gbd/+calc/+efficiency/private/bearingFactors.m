function [f0, f1] = bearingFactors()
%BEARINGFACTORS Palmgren's factors of the main and planet bearings, by type.
%   [f0, f1] = bearingFactors() gives structs with the fields roller and QJ, for
%   recirculating oil (Schaeffler medias, Friction and increases in temperature,
%   https://medias-at.schaeffler.com/en/friction-and-increases-in-temperature): f0 2 and
%   f1 0.0003 for cylindrical roller bearings of series NU 2; f0 2 and f1 0.001
%   (P0/C0)^0.33 for four-point bearings of series QJ 2, taken as 0.0005, its value at
%   P0/C0 = 0.12: an assumption of the app.

f0 = struct('roller', 2, 'QJ', 2);
f1 = struct('roller', 0.0003, 'QJ', 0.0005);
end
