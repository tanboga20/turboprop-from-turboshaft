function [E, moved] = move(E, id, way)
%MOVE A step changes places with the one beside it.
%   [E, moved] = gbd.cad.edit.move(E, id, way): way -1 towards the start of the part, 1
%   towards its end. What sits on a step goes with it. moved is false, and the list as it
%   was, for an item that is no step, at an end of the part or beside the teeth, which the
%   design holds in their place.
%   Error gbd:cad:editItem for an unknown id.

k = itemIndex(E, id);
S = find(ismember({E.items.type}, {'step', 'teeth'}));
j = find(S == k);
moved = ~isempty(j) && strcmp(E.items(k).type, 'step') && j + way >= 1 && j + way <= numel(S) ...
    && strcmp(E.items(S(j + way)).type, 'step');
if moved
    E.items(S([j, j + way])) = E.items(S([j + way, j]));
end
end
