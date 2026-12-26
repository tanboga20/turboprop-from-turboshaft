function [E, gone] = remove(E, id, keep)
%REMOVE An item taken out of an editable part, with what sits on it.
%   [E, gone] = gbd.cad.edit.remove(E, id)
%   [E, gone] = gbd.cad.edit.remove(E, id, true)
%
%   gone are the ids taken out, id first. With true the length of a step goes to the step
%   beside it (gbd.cad.edit.change). The numbers are not given again.
%   Errors: gbd:cad:editItem for an unknown id, gbd:cad:editLocked for the teeth.

k = itemIndex(E, id);
T = gbd.cad.edit.types(E.body);
if T(strcmp({T.type}, E.items(k).type)).locked
    error('gbd:cad:editLocked', 'The design sets %s; it cannot be taken out.', id);
end
if nargin > 2 && keep && strcmp(E.items(k).type, 'step')
    E = giveLength(E, k, E.items(k).L);
end
out = strcmp({E.items.on}, id);
gone = [{E.items(k).id}, {E.items(out).id}];
out(k) = true;
E.items = E.items(~out);
end
