function C = crossings(A, B)
%CROSSINGS Where the pieces of two paths cross or touch, their ends included.
%   C = gbd.sketch.geom.crossings(A, B) has one row [ia ib sa sb x y] per point: the rows
%   of A and B (gbd.sketch.geom.pieces), the places on the two pieces [mm] and the point.
%   Only pieces whose boxes meet are looked at, so some thousand pieces take a fraction of
%   a second. Pieces that run along the same line or circle have no crossing.

SAME = 1e-9;
CELLS = 4e6;                                        % box pairs compared at once
C = zeros(0, 6);
if isempty(A) || isempty(B)
    return
end
a = gbd.sketch.geom.boxes(A);
b = gbd.sketch.geom.boxes(B).';
step = max(1, floor(CELLS / size(B, 1)));
found = cell(1, ceil(size(A, 1) / step));
for n = 1:numel(found)
    rows = (n - 1) * step + 1:min(n * step, size(A, 1));
    hit = a(rows, 1) <= b(3, :) + SAME & a(rows, 3) >= b(1, :) - SAME ...
        & a(rows, 2) <= b(4, :) + SAME & a(rows, 4) >= b(2, :) - SAME;
    [ia, ib] = find(hit);
    ia = reshape(rows(ia), [], 1);
    ib = ib(:);
    [x, y, sa, sb] = gbd.sketch.geom.meet(A(ia, :), B(ib, :));
    La = gbd.sketch.geom.lengths(A(ia, :));
    Lb = gbd.sketch.geom.lengths(B(ib, :));
    on = sa >= -SAME & sa <= La + SAME & sb >= -SAME & sb <= Lb + SAME;
    all6 = [[ia; ia], [ib; ib], sa(:), sb(:), x(:), y(:)];
    found{n} = all6(on(:), :);
end
C = vertcat(found{:});
end
