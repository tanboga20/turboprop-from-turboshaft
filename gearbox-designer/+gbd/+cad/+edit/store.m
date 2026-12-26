function S = store(S, E, part)
%STORE An edited part among the inputs of the part editor, as the project file keeps them.
%   S = gbd.cad.edit.store(S, E, part): S the inputs of the tool (setToolInputs), [] for
%   none yet; E the list, part the design's part it belongs to. For a list that is not that
%   of the design S gets
%     items_<id>   table, one row per item: id, type, on, side, form and the sizes (NaN, an
%                  empty cell, where the item has none)
%     last_<id>    the highest number an item has had
%     base_<id>    the text gbd.cad.edit.load knows the design's part by
%   with <id> the id of the part; for a list that is that of the design they are taken out.

if ~isstruct(S)
    S = struct();
end
names = strcat({'items_', 'last_', 'base_'}, E.part);
if isequaln(E.items, gbd.cad.edit.fromPart(part).items)
    S = rmfield(S, intersect(names, fieldnames(S)));
    return
end
T = table();
for f = fieldnames(E.items).'
    v = reshape({E.items.(f{1})}, [], 1);
    if ~ischar(v{1})
        v = vertcat(v{:});
    end
    T.(f{1}) = v;
end
S.(names{1}) = T;
S.(names{2}) = E.last;
S.(names{3}) = fingerprint(part);
end
