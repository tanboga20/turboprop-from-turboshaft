function I = info(M, id)
%INFO What a properties panel shows of an entity.
%   I = gbd.sketch.geom.info(M, id) is a struct with length [mm], area [mm²] (of a closed
%   path or a hatch, else NaN), centre ([x y] of the area of a closed path, else [NaN NaN]), radius
%   (of a circle or an arc, else NaN) and box ([xmin ymin xmax ymax]); [] for an id that is
%   not in the drawing.

k = find([M.entities.id] == id, 1);
I = [];
if isempty(k)
    return
end
e = M.entities(k);
[P, closed] = gbd.sketch.geom.pieces(e.type, e.geom);
I = struct('length', NaN, 'area', NaN, 'centre', [NaN NaN], 'radius', NaN, 'box', gbd.sketch.geom.extent(M, k));
if strcmp(e.type, 'hatch')                          % the outer outline without its holes
    Q = gbd.sketch.geom.hatchPieces(e.geom);
    n = accumarray(e.geom.loop, (1:numel(e.geom.loop)).', [], @(r) abs(gbd.sketch.geom.area(Q(sort(r), :))));
    I.area = 2 * n(1) - sum(n);
end
if isempty(P)
    return
end
I.length = sum(gbd.sketch.geom.lengths(P));
if any(strcmp(e.type, {'circle', 'arc'}))
    I.radius = e.geom.r;
end
if closed
    A = gbd.sketch.geom.area(P);
    I.area = abs(A);
    o = P(1, 1:2);                                  % the moments about the first corner
    a = P(:, 1:2) - o;
    b = P(:, 3:4) - o;
    c = (a(:, 1) .* b(:, 2) - a(:, 2) .* b(:, 1)) / 2;
    S = sum(c .* (a + b) / 3, 1);
    k = find(P(:, 7) > 0);                          % and of the segment between arc and chord
    w = P(k, 9) * (pi / 180);
    middle = P(k, 8) + P(k, 9) / 2;
    r = P(k, 7);
    segment = r .^ 2 / 2 .* (w - sin(w));
    first = 2 / 3 * r .^ 3 .* sin(w / 2) .^ 3;      % its moment about the centre of the arc
    S = S + sum(segment .* (P(k, 5:6) - o) + first .* [cosd(middle), sind(middle)], 1);
    I.centre = o + S / A;
end
end
