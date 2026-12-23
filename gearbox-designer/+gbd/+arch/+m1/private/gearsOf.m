function g = gearsOf(L)
% The gears of the design L on their shafts, as gbd.arch.layout.gearFit takes them: the
% first-stage pinion (1) on the input shaft, its gear (2) and the sun (s) on the
% intermediate shaft (rgb_layout); the planets turn on their bearings (layout.bearings).
g = struct('name', {'1', '2', 's'}, 'shaft', {'in', 'mid', 'mid'}, ...
    'd', {L.s1.g.d1, L.s1.g.d2, L.s2.ds}, 'm', {L.s1.mn, L.s1.mn, L.s2.m});
end
