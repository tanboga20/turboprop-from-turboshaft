function p = cutOut(p, B)
%CUTOUT Lines without the stretches that lie in some boxes.
%   p = gbd.sketch.geom.cutOut(p, B), p elements 'line' of gbd.cad.drw.prim, B rows
%   [x0 y0 x1 y1]. A line that a box divides becomes two.

if isempty(p) || isempty(B)
    return
end
X = reshape(permute(cat(3, p.p), [2 1 3]), 4, []).';
for b = B.'
    d = X(:, 3:4) - X(:, 1:2);
    a = ([b(1) b(2)] - X(:, 1:2)) ./ d;             % where the line passes the four sides
    c = ([b(3) b(4)] - X(:, 1:2)) ./ d;
    in = max(min(a, c), [], 2);
    out = min(max(a, c), [], 2);
    beside = any(d == 0 & (X(:, 1:2) < b(1:2).' | X(:, 1:2) > b(3:4).'), 2);
    hit = out > max(in, 0) & in < 1 & ~beside;
    first = X(hit & in > 0, :);
    second = X(hit & out < 1, :);
    first(:, 3:4) = first(:, 1:2) + in(hit & in > 0, 1) .* d(hit & in > 0, :);
    second(:, 1:2) = second(:, 1:2) + out(hit & out < 1, 1) .* d(hit & out < 1, :);
    X = [X(~hit, :); first; second];
end
p = repmat(p(1), 1, size(X, 1));
ends = arrayfun(@(k) [X(k, 1:2); X(k, 3:4)], 1:size(X, 1), 'UniformOutput', false);
[p.p] = ends{:};
end
