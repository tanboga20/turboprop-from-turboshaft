function T = hottest(res, keys)
%HOTTEST The highest temperature of some bearings, without their clearance.
%   T = hottest(res, keys) for a gbd.run result with a design and the keys of its bearings
%   (gbd.size.running) is that of the rings and rollers of each with the worst coefficients [°C], as in
%   the field hot of gbd.size.running, in a part of its time.

if isfield(res.R.sized, 'running')
    res.R.sized.running = [];
end
p = heat(res, 'hot');
[~, B] = gbd.calc.shared.designPlan(res);
its = bearingsOf(B);
T = -Inf(size(keys));
for x = p
    k = strcmp(keys, its{x.k});
    if any(k)                               % not a plain bearing
        T(k) = max(T(k), x.hot(2));
    end
end
end
