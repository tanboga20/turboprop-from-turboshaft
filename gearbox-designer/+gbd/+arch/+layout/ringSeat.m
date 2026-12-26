function [cast, steel] = ringSeat(D_h, b, h, r, D_z, a)
%RINGSEAT The seat of a ring gear in the housing and the parts that hold it there [mm^3].
%   [cast, steel] = gbd.arch.layout.ringSeat(D_h, b, h, r, D_z, a): D_h and b are the outer diameter and
%   the width of the ring [mm], h describes its seat (the second output of
%   gbd.arch.layout.planetaryVolumes) and r is gbd.arch.layout.drawnRules; arrays expand
%   against each other. cast is what the seat adds to a full wall of the housing, steel the pins
%   and the snap ring. D_z and a are the diameter of the housing and the offset of its axes [mm];
%   left out, the sleeve stands free of the shell.

circle = @(D) pi / 4 * D.^2;
[w, depth] = deal(r.housing_wall, r.ring_snap_depth);
long = b + w + r.ring_snap_t + 3 * depth;
cast = (circle(h.sleeve) - circle(D_h)) .* long - (circle(h.sleeve) - circle(D_h) + circle(h.lip)) * w ...
    - (circle(D_h + 2 * depth) - circle(D_h)) * r.ring_snap_t - h.n .* circle(h.d) / 2 .* (long - w);
if nargin > 4
    cast = cast + gbd.arch.layout.sleeveInShell(h.sleeve, b, D_z, a, r);
end
steel = h.n .* circle(h.d) .* b + (circle(D_h + 2 * depth) - circle(D_h - h.d - 2)) * r.ring_snap_t;
end
