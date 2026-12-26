function P = edgesOf(M, a, k)
% The pieces an operation on the entity k cuts with or runs to: those of the entities
% a.edges, or of every visible one when that is missing or empty; never of k itself.
rows = gbd.sketch.geom.shown(M);
if isfield(a, 'edges') && ~isempty(a.edges)
    rows = find(ismember([M.entities.id], a.edges(:)));
end
P = gbd.sketch.geom.scene(M, rows(rows ~= k));
end
