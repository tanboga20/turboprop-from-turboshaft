function m = measure(v)
%MEASURE What a set of triangles encloses.
%   m = gbd.cad.stl.measure(v), v of gbd.cad.stl.read:
%     volume      [unit³], by the divergence theorem: the sum of the tetrahedra between the
%                 origin and each triangle; above zero when the corners run anticlockwise
%                 seen from outside
%     area        [unit²]
%     box         [xmin ymin zmin xmax ymax zmax]
%     open_edges  edges that no other triangle runs back along; 0 for a closed surface
%     triangles   their number

p = @(k) reshape(v(:, k, :), 3, []);
[a, b, c] = deal(p(1), p(2), p(3));
m.volume = sum(dot(a, cross(b, c, 1), 1)) / 6;
m.area = sum(vecnorm(cross(b - a, c - a, 1))) / 2;
m.box = [min(v, [], [2 3]).', max(v, [], [2 3]).'];
n = size(v, 3);
m.triangles = n;
[~, ~, id] = unique([a, b, c].', 'rows');
id = reshape(id, n, 3);
from = [id(:, 1); id(:, 2); id(:, 3)];
to = [id(:, 2); id(:, 3); id(:, 1)];
there = from ~= to;                        % a triangle that rounding has made a line
key = (from(there) - 1) * max(id(:)) + to(there);
back = (to(there) - 1) * max(id(:)) + from(there);
[keys, ~, j] = unique([key; back]);
count = accumarray(j, [ones(numel(key), 1); -ones(numel(back), 1)], [numel(keys), 1]);
m.open_edges = nnz(count > 0);
end
