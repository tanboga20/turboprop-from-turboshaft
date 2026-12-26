function [M, msg, made] = block(M, a)
%BLOCK Make a block of entities and leave it in their place.
%   [M, msg, made] = gbd.sketch.geom.block(M, a), M a drawing (gbd.sketch.empty):
%     a.ids    the entities; they go into the block
%     a.name   its name, not in use yet (small and capital letters are the same)
%     a.base   the point [x y] by which the block is placed
%   made is the id of the entity of the type 'block' that shows it where the entities were.
%   Place it again with a new entity of the type 'block'; its contents, once made, stay as
%   they are. msg (gbd.sketch.refusal) says why nothing was done.

made = zeros(1, 0);
if ~isfield(a, 'ids')
    a.ids = [];
end
name = '';
if isfield(a, 'name')
    name = strtrim(char(a.name));
end
[k, msg] = gbd.sketch.geom.editable(M, a.ids);
base = pointsOf(a, 'base', 1);
if ~isempty(msg)
    return
elseif isempty(name) || numel(name) > 60 || any(name < 32)
    msg = gbd.sketch.refusal('block_name');
    return
elseif any(strcmpi({M.blocks.name}, name))
    msg = gbd.sketch.refusal('block_exists', name);
    return
elseif size(base, 1) ~= 1
    msg = gbd.sketch.refusal('number');
    return
end
E = M.entities(k);
for j = find(strcmp({E.type}, 'dim'))               % its dimensions measure nothing outside
    out = ~ismember(E(j).geom.ref(:, 1), [E.id]);
    E(j).geom.ref(out, :) = 0;
end
M.blocks(end + 1) = struct('name', name, 'base', base, 'entities', E);
M.entities(k) = [];
[M, made] = gbd.sketch.geom.put(M, gbd.sketch.entity('block', struct('p', base), struct('name', name), E(1).layer));
end
