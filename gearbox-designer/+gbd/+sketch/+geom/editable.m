function [k, msg] = editable(M, ids)
%EDITABLE The rows of entities that are to be changed, or why they cannot be.
%   [k, msg] = gbd.sketch.geom.editable(M, ids): k are the rows in M.entities of the
%   entities with these ids (each once, in the order of the drawing). msg
%   (gbd.sketch.refusal) says when none is given, one is no longer there or one lies on a
%   locked layer; k is empty then.

k = zeros(1, 0);
msg = gbd.sketch.refusal();
if ~isnumeric(ids) || isempty(ids)
    msg = gbd.sketch.refusal('select');
    return
end
[there, rows] = ismember(unique(double(ids(:))), [M.entities.id]);
if ~all(there)
    msg = gbd.sketch.refusal('gone');
    return
end
rows = sort(rows).';
locked = M.layers([M.layers.locked]);
at = ismember({locked.name}, {M.entities(rows).layer});
if any(at)
    msg = gbd.sketch.refusal('locked', titleOf(locked(find(at, 1))));
    return
end
k = rows;
end

function t = titleOf(layer)
t = {gbd.sketch.layerTitle(layer, 'tr'), gbd.sketch.layerTitle(layer, 'en')};
end
