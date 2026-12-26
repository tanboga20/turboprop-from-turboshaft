function k = thinGrowth(t)
%THINGROWTH How much a casting that is as thin as it may be raises the bending stress of a wall.
%   k = gbd.calc.housingfea.thinGrowth(t): t the thickness on the drawing [mm], of any size. The bending stress of
%   a wall goes with 1/t^2, and half of the tolerance of ISO 8062-3 may be missing (gbd.cad.castTolerance).

if size(t, 2) == 9
    t(:, 5) = max(t(:, 4:5), [], 2);                 % without a ring the free end is as thick as the nose
end
k = (t ./ (t - gbd.cad.castTolerance(t))) .^ 2;
if size(t, 2) == 9
    ring = t(:, 5) > t(:, 4);
    k(ring, 5) = k(ring, 5) .* sqrt(k(ring, 4));     % the ring, as wide as the nose is thick, is narrower too
end
end
