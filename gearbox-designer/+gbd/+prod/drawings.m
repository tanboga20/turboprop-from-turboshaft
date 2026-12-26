function M = drawings(P, res)
%DRAWINGS The tolerances of the drawing rules for every part the shop makes.
%   M = gbd.prod.drawings(P, res): P the output of gbd.cad.partPlan, res the gbd.run result it
%   comes from ([] for none). A containers.Map from the id of a part to its
%   gbd.cad.drw.proposals, the setting proposals of gbd.prod.plan. What sits on the bearing
%   seats comes from the plan (gbd.cad.drw.seatBearings). A part the rules cannot read has no
%   entry; its inspection then says that the tolerances of the drawing are missing.

M = containers.Map('KeyType', 'char', 'ValueType', 'any');
if isempty(P)
    return
end
more = {};
if ~isempty(res)
    more = {res};
end
R = gbd.cad.drw.rules();
for part = reshape(P.parts, 1, [])
    if ~strcmp(part.make_buy, 'make')
        continue
    end
    try
        M(part.id) = gbd.cad.drw.proposals(gbd.cad.drw.seatBearings(part, P, more{:}), R);
    catch err
        if ~startsWith(err.identifier, 'gbd:')
            rethrow(err);
        end
    end
end
end
