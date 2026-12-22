function p = hatchLines(e)
%HATCHLINES The lines of a hatch, cut off at its outlines.
%   p = gbd.sketch.geom.hatchLines(e), e an entity of the type 'hatch' whose gap is in mm of
%   the drawing (gbd.sketch.prims), is a row of elements 'line' of gbd.cad.drw.prim. The
%   lines run at e.geom.angle, with the pattern 'cross' at 90° to that as well. They lie at
%   whole multiples of the gap from the origin, so that two faces with the same hatch show
%   one. What an odd number of outlines surrounds is hatched, so a hole stays free.
%   With more than MOST lines the gap is doubled until there are fewer: assumption of the
%   app, such a hatch is a grey area on any paper.

MOST = 2000;
p = gbd.cad.drw.prim();
g = e.geom;
P = gbd.sketch.geom.hatchPieces(g);
turns = 0;
if strcmp(e.props.pattern, 'cross')
    turns = [0 90];
end
xy = cell(1, numel(turns));
for k = 1:numel(turns)
    a = g.angle + turns(k);
    R = [cosd(a), -sind(a); sind(a), cosd(a)];      % points go to the frame of the lines
    Q = P;
    Q(:, 1:2) = P(:, 1:2) * R;
    Q(:, 3:4) = P(:, 3:4) * R;
    Q(:, 5:6) = P(:, 5:6) * R;
    Q(:, 8) = P(:, 8) - a;
    B = gbd.sketch.geom.boxes(Q);
    [low, high] = deal(min(B(:, 2)), max(B(:, 4)));
    gap = g.gap;
    while (high - low) / gap > MOST
        gap = 2 * gap;
    end
    found = cell(1, 0);
    for n = ceil(low / gap):floor(high / gap)
        x = across(Q, B, n * gap + 1e-7);           % a hair beside the corners on that line
        for j = 1:2:numel(x) - 1
            if x(j + 1) - x(j) > 1e-6
                found{end + 1} = [x(j), n * gap, x(j + 1), n * gap]; %#ok<AGROW>
            end
        end
    end
    X = vertcat(found{:}, zeros(0, 4));
    xy{k} = [X(:, 1:2) * R.', X(:, 3:4) * R.'];
end
X = vertcat(xy{:});
if isempty(X)
    return
end
p = repmat(gbd.cad.drw.prim('line', [0 0; 1 0]), 1, size(X, 1));
ends = arrayfun(@(k) [X(k, 1:2); X(k, 3:4)], 1:size(X, 1), 'UniformOutput', false);
[p.p] = ends{:};
end

function x = across(Q, B, y)
% Where the horizontal line at the height y crosses the pieces, from left to right.
k = B(:, 2) <= y & B(:, 4) >= y;
S = Q(k & Q(:, 7) == 0, :);
S = S((S(:, 2) > y) ~= (S(:, 4) > y), :);
x = S(:, 1) + (y - S(:, 2)) ./ (S(:, 4) - S(:, 2)) .* (S(:, 3) - S(:, 1));
C = Q(k & Q(:, 7) > 0, :);
w = C(:, 7) .^ 2 - (y - C(:, 6)) .^ 2;
C = C(w > 0, :);
w = sqrt(w(w > 0));
for side = [-1 1]
    q = C(:, 5) + side * w;
    s = gbd.sketch.geom.place(C, q, y + zeros(size(q)));
    x = [x; q(s <= gbd.sketch.geom.lengths(C))]; %#ok<AGROW>
end
x = sort(x);
end
