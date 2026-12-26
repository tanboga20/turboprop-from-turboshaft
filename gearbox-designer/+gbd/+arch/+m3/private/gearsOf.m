function g = gearsOf(s1, s2)
% The four gears of the stages s1 and s2 on their shafts, as gbd.arch.layout.gearFit
% takes them: the input pinion (1) on the input shaft, an idler's gear (2) and pinion (3)
% on the idler shaft, the output gear (4) on the propeller shaft.
g = struct('name', {'1', '2', '3', '4'}, 'shaft', {'in', 'mid', 'mid', 'prop'}, ...
    'd', {s1.g.d1, s1.g.d2, s2.g.d1, s2.g.d2}, 'm', {s1.mn, s1.mn, s2.mn, s2.mn});
end
