function [b, standard] = boltThread(d, L)
%BOLTTHREAD How much of a hexagon bolt carries thread, and which standard has it in that length.
%   [b, standard] = gbd.cad.plan.boltThread(d, L): d the nominal diameter and L the length [mm]. Up to 10 d and 200 mm a
%   bolt has thread up to its head, and b is L (BS EN ISO 4017:2022, legend of Figure 1). A longer one is
%   of ISO 4014. It has a plain shank of the diameter d and the thread b = 2 d + 6 mm up to 125 mm, 2 d + 12 mm up to
%   200 mm and 2 d + 25 mm beyond.
%   Read on 2026-12-24 at fasteners.eu/standards/ISO/4014, whose values of M5 to M24 follow these sums.

[b, standard] = deal(L, 'ISO 4017');
if L > min(10 * d, 200) + 1e-9
    [b, standard] = deal(2 * d + 6 + 6 * (L > 125) + 13 * (L > 200), 'ISO 4014');
end
end
