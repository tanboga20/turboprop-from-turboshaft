function [M, msg, made] = explode(M, a)
%EXPLODE Take polylines and placed blocks apart.
%   [M, msg, made] = gbd.sketch.geom.explode(M, a), M a drawing (gbd.sketch.empty), a.ids
%   the entities: a polyline becomes its lines and arcs, on its layer; a placed block the
%   entities it shows, on their own layers. made are the ids of the parts, the entities
%   themselves are gone. msg (gbd.sketch.refusal) says when one of them has no parts.

made = zeros(1, 0);
if ~isfield(a, 'ids')
    a.ids = [];
end
[k, msg] = gbd.sketch.geom.editable(M, a.ids);
if ~isempty(msg)
    return
end
if ~all(ismember({M.entities(k).type}, {'polyline', 'block'}))
    msg = gbd.sketch.refusal('explode');
    return
end
new = M.entities([]);
for e = M.entities(k)
    if strcmp(e.type, 'block')
        E = gbd.sketch.geom.contents(M, e);
        for j = find(strcmp({E.type}, 'dim'))
            E(j).geom.ref(:) = 0;
        end
        new = [new, E]; %#ok<AGROW>
    else
        P = gbd.sketch.geom.pieces(e.type, e.geom);
        for j = 1:size(P, 1)
            f = e;
            [f.type, f.geom] = gbd.sketch.geom.toGeom(P(j, :), false);
            new(end + 1) = f; %#ok<AGROW>
        end
    end
end
M.entities(k) = [];
[M, made] = gbd.sketch.geom.put(M, new);
end
