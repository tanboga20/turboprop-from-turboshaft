function [b, B] = extent(M, k)
%EXTENT The box around a drawing or some of its entities [mm].
%   [b, B] = gbd.sketch.geom.extent(M) is [xmin ymin xmax ymax] around every entity on a
%   visible layer, [] for none; B has the box of each entity, one per row of M.entities
%   (NaN for the others). gbd.sketch.geom.extent(M, k) takes the entities k of M.entities.
%   Dimensions, texts and signs count as they are drawn (gbd.sketch.prims).

if nargin < 2
    k = gbd.sketch.geom.shown(M);
end
N = numel(M.entities);
B = NaN(N, 4);
k = reshape(k, 1, []);
[P, own] = gbd.sketch.geom.scene(M, k);
if ~isempty(P)
    c = gbd.sketch.geom.boxes(P);
    for j = 1:4
        if j < 3
            B(:, j) = accumarray(own, c(:, j), [N 1], @min, NaN);
        else
            B(:, j) = accumarray(own, c(:, j), [N 1], @max, NaN);
        end
    end
end
drawn = ~ismember({M.entities(k).type}, {'line', 'polyline', 'circle', 'arc'});
for i = k(drawn)
    one = gbd.sketch.geom.bounds(gbd.sketch.prims(M, M.entities(i), 'tr'));
    if ~isempty(one)
        B(i, :) = [min(B(i, 1:2), one(1:2)), max(B(i, 3:4), one(3:4))];
    end
end
b = [min(B(:, 1:2), [], 1), max(B(:, 3:4), [], 1)];
if isempty(b) || any(isnan(b))
    b = [];
end
end
