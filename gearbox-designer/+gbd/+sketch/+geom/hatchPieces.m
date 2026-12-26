function P = hatchPieces(g)
%HATCHPIECES The outlines of a hatch as pieces (gbd.sketch.geom.pieces), one loop after the
%   other. P = gbd.sketch.geom.hatchPieces(g), g the geometry of an entity 'hatch'.

P = cell(1, 0);
for n = 1:max(g.loop)
    k = g.loop == n;
    P{end + 1} = gbd.sketch.geom.pieces('polyline', struct('p', g.p(k, :), 'b', g.b(k), 'closed', true)); %#ok<AGROW>
end
P = vertcat(P{:});
end
