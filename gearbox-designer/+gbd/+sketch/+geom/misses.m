function [d, C] = misses(M)
%MISSES How far a drawing is from its constraints and driving dimensions.
%   [d, C] = gbd.sketch.geom.misses(M): C are the links (gbd.sketch.geom.links), d is for
%   each of them the largest distance [mm] by which it is not fulfilled, 0 for a fixed
%   entity.

[~, ~, d, C] = gbd.sketch.geom.solve(M, [], zeros(0, 2));
end
