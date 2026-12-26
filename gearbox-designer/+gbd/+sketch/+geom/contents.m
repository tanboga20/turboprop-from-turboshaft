function E = contents(M, e)
%CONTENTS The entities of a block where a drawing places it.
%   E = gbd.sketch.geom.contents(M, e), e an entity of the type 'block', is a struct array
%   like M.entities; ids and layers are those of the block's own entities. A name without
%   a block gives none.

E = M.entities([]);
b = find(strcmp({M.blocks.name}, e.props.name), 1);
if isempty(b)
    return
end
A = gbd.sketch.geom.similarity('block', e.geom, M.blocks(b).base);
E = M.blocks(b).entities;
for k = 1:numel(E)
    E(k) = gbd.sketch.geom.mapped(E(k), A);
end
end
