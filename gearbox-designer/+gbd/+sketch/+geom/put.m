function [M, ids] = put(M, E)
%PUT Entities added at the end of a drawing, each with an id of its own.
%   [M, ids] = gbd.sketch.geom.put(M, E), E entities as gbd.sketch.entity makes them, on
%   layers that exist.

n = numel(E);
ids = M.next + (0:n - 1);
for k = 1:n
    E(k).id = ids(k);
end
M.entities = [M.entities, reshape(E, 1, [])];
M.next = M.next + n;
end
