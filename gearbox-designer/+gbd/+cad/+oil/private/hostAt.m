function k = hostAt(V, z)
%HOSTAT The row of V.parts (bodies): the part of the housing that holds the plane z [mm].
%   In a joint it is the part behind it, outside of the housing the nearest one.

gap = max(max([V.parts.z0] - z, z - [V.parts.z1]), 0);
[~, k] = min(gap);
end
