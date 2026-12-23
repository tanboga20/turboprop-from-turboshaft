function N = flat(M)
%FLAT A drawing as it is seen: without blocks and without what is on hidden layers.
%   N = gbd.sketch.geom.flat(M): in the place of each placed block N has the entities it
%   shows (gbd.sketch.geom.contents), blocks inside it too. For the outputs, which draw and
%   never edit: the ids in N are not unique.

N = M;
parts = cell(1, numel(M.entities));
for k = 1:numel(parts)
    parts{k} = leaves(M, M.entities(k));
end
N.entities = [M.entities([]), parts{:}];
N.entities = N.entities(gbd.sketch.geom.shown(N));
end

function L = leaves(M, e)
L = e;
if strcmp(e.type, 'block')
    parts = arrayfun(@(f) leaves(M, f), gbd.sketch.geom.contents(M, e), 'UniformOutput', false);
    L = [M.entities([]), parts{:}];
end
end
