function ids = pickBox(M, box, crossing)
%PICKBOX The entities inside a rectangle.
%   ids = gbd.sketch.geom.pickBox(M, box, crossing), box two opposite corners [x y; x y],
%   has the ids of the entities on visible layers that lie wholly inside it; with crossing
%   true of those too that only reach into it. In the order of the drawing, 1x0 for none.

b = [min(box, [], 1), max(box, [], 1)];
[~, B] = gbd.sketch.geom.extent(M);
in = B(:, 1) >= b(1) & B(:, 2) >= b(2) & B(:, 3) <= b(3) & B(:, 4) <= b(4);
if crossing
    maybe = find(~in & B(:, 1) <= b(3) & B(:, 3) >= b(1) & B(:, 2) <= b(4) & B(:, 4) >= b(2));
    edges = [b([1 2 3 2]); b([3 2 3 4]); b([3 4 1 4]); b([1 4 1 2])];
    edges(vecnorm(edges(:, 1:2) - edges(:, 3:4), 2, 2) <= 1e-9, :) = [];
    edges(:, 5:9) = 0;
    [P, own] = gbd.sketch.geom.scene(M, maybe);
    if ~isempty(P)
        C = gbd.sketch.geom.crossings(P, edges);
        start = P(:, 1) >= b(1) & P(:, 1) <= b(3) & P(:, 2) >= b(2) & P(:, 2) <= b(4);
        in(own(C(:, 1))) = true;
        in(own(start)) = true;
    end
    other = ~ismember({M.entities(maybe).type}, {'line', 'polyline', 'circle', 'arc', 'block'});
    in(maybe(other)) = true;                        % signs and texts: by their box
end
ids = [M.entities(in).id];
ids = reshape(ids, 1, []);
end
