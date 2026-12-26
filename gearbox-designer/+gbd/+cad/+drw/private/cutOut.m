function list = cutOut(q, boxes)
%CUTOUT A polygon without the boxes that lie on it.
%   list = cutOut(q, boxes): q a closed polygon [h v], boxes rows [h0 v0 h1 v1]; list a cell of
%   the polygons that are left, {q} when no box touches it.

list = {q};
for b = boxes.'
    if min(q(:, 1)) >= b(3) - 1e-9 || max(q(:, 1)) <= b(1) + 1e-9 || min(q(:, 2)) >= b(4) - 1e-9 || max(q(:, 2)) <= b(2) + 1e-9
        continue
    end
    next = {};
    for k = 1:numel(list)
        left = subtract(polyshape(list{k}, 'Simplify', false), polyshape(b([1 3 3 1]), b([2 2 4 4])));
        for r = regions(left).'
            xy = r.Vertices;
            next{end + 1} = xy(~isnan(xy(:, 1)), :); %#ok<AGROW>
        end
    end
    list = next;
end
end
