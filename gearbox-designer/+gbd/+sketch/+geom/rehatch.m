function M = rehatch(M0, M)
%REHATCH The hatches of a drawing after a change of the lines around them.
%   M = gbd.sketch.geom.rehatch(M0, M): M0 the drawing before an operation, M after it. A
%   hatch whose outline lies on an entity that has changed or gone is filled anew
%   (gbd.sketch.geom.region). The area is looked for around its point, around that point moved
%   with the entity, and around the middles of its longest lines, for the point itself may lie
%   in a hole now. The one that has most entities in common with the old outline is taken; it
%   has to share half of all of them. When there is none, because the outline is open now, the
%   hatch stays as it was. A hatch that was moved, turned or scaled together with its whole
%   outline is right already, so a drawing with many hatches moves as fast as any other.

rows = find(strcmp({M.entities.type}, 'hatch'));
if isempty(rows)
    return
end
id = [M.entities.id];
[was, at] = ismember([M0.entities.id], id);
moved = [M0.entities(~was).id];
for k = find(was)
    if ~isequal(M0.entities(k).geom, M.entities(at(k)).geom)
        moved(end + 1) = M0.entities(k).id; %#ok<AGROW>
    end
end
for k = rows
    e = M.entities(k);
    mine = intersect(e.geom.from, moved);
    if isempty(mine) || (any(moved == e.id) && numel(mine) == numel(e.geom.from))
        continue
    end
    places = e.geom.at;
    for one = mine
        [now, before] = deal(M.entities(id == one), M0.entities([M0.entities.id] == one));
        if ~isempty(now) && isequal(size(now.geom.p), size(before.geom.p))
            places(end + 1, :) = e.geom.at + now.geom.p(1, :) - before.geom.p(1, :); %#ok<AGROW>
        end
    end
    before = [M0.entities([M0.entities.id] == e.id), e];
    p = gbd.sketch.prims(M0, before(1), 'tr');
    [~, order] = sort(arrayfun(@(q) norm(diff(q.p)), p), 'descend');
    for q = p(order(1:min(end, 12)))
        places(end + 1, :) = mean(q.p, 1); %#ok<AGROW>
    end
    best = 0.5;
    for g = reshape(gbd.sketch.geom.region(M, places), 1, [])
        if isempty(g{1})
            continue
        end
        share = numel(intersect(g{1}.from, e.geom.from)) / numel(union(g{1}.from, e.geom.from));
        if share > best || (share == 0.5 && best == 0.5)
            best = share;
            for f = {'p', 'b', 'loop', 'at', 'from'}
                M.entities(k).geom.(f{1}) = g{1}.(f{1});
            end
        end
    end
end
end
