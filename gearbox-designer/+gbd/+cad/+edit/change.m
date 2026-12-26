function E = change(E, id, field, value, keep)
%CHANGE One size or place of an item changed.
%   E = gbd.cad.edit.change(E, id, field, value)
%   E = gbd.cad.edit.change(E, id, field, value, true)
%
%   field is a size of the item (gbd.cad.edit.types), 'on', 'side' or 'form'; the value is
%   taken as it is, gbd.cad.edit.check says what is wrong with it. With true, the length L of
%   a step comes from or goes to the step beside it, the one after it or, for the last, the
%   one before, so that all the others keep their places; it is left alone when it would
%   have none left or when only the teeth are beside it.
%   Errors: gbd:cad:editItem for an unknown id or field, gbd:cad:editLocked for the teeth.

k = itemIndex(E, id);
T = gbd.cad.edit.types(E.body);
t = T(strcmp({T.type}, E.items(k).type));
if t.locked
    error('gbd:cad:editLocked', 'The design sets %s; it cannot be edited.', id);
end
if ~any(strcmp(field, [t.fields, {'on', 'side', 'form'}]))
    error('gbd:cad:editItem', 'An item of the kind %s has no %s.', t.type, char(field));
end
if nargin > 4 && keep && strcmp(t.type, 'step') && strcmp(field, 'L') && isscalar(value) && value > 0
    E = giveLength(E, k, E.items(k).L - value);
end
E.items(k).(field) = value;
end
