function L = boltLength(least, most)
%BOLTLENGTH A nominal length of hexagon bolts (ISO 4014, ISO 4017) [mm].
%   L = gbd.cad.plan.boltLength(least) is the shortest one of at least that length, however long that is;
%   L = gbd.cad.plan.boltLength(least, most) the longest one of at most the length most where the first
%   would be longer. Beyond 160 mm the lengths go up by 20 mm.

LENGTHS = [16 20 25 30 35 40 45 50 55 60 65 70 80 90 100 110 120 130 140 150 160 180 200 220 240 260 280 300 320 340 360 380 400];
L = min([LENGTHS(LENGTHS >= least - 1e-9), ceil(least / 20) * 20]);
if nargin > 1 && L > most
    L = max([LENGTHS(LENGTHS <= most + 1e-9), 0]);
end
end
