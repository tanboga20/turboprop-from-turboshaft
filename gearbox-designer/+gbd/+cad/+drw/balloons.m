function at = balloons(targets, box, d, gap, keep)
%BALLOONS The places of the balloons round a view, so that no two of their lines cross.
%   at = gbd.cad.drw.balloons(targets, box, d, gap)
%   at = gbd.cad.drw.balloons(targets, box, d, gap, keep): targets rows [x y], the points the lines
%   go to; box [x0 y0 x1 y1] of the view, d the diameter of a balloon and gap the room round
%   it [mm]; keep the places x at which other lines leave the box, which no balloon covers.
%   at has the centre of a balloon for each target, in rows above and below the box.
%
%   The places stand d + gap apart. Each target gets one so that all lines together are as short
%   as they can be (matchpairs). Of two lines that cross, the ends could be changed over and
%   both would be shorter, so none cross. The rows are as wide as the box; where that is not
%   enough they stand out of it by up to 60 mm on each side, and only then are there more rows,
%   half a step aside.

WIDER = 60;                                % mm by which a row may stand out of the box on each side
if nargin < 5
    keep = zeros(1, 0);
end
n = size(targets, 1);
pitch = d + gap;
most = floor((box(3) - box(1) + 2 * WIDER) / pitch);
for wide = max(1, floor((box(3) - box(1)) / pitch)):max(1, most)
    x = mean(box([1 3])) + ((1:wide) - (wide + 1) / 2) * pitch;
    if 2 * numel(free(x)) >= n
        break
    end
end
spots = zeros(0, 2);
row = 0;
while size(spots, 1) < n
    far = gap + d / 2 + row * pitch;
    xs = free(x + mod(row, 2) * pitch / 2);
    spots = [spots; [xs; repmat(box(4) + far, 1, numel(xs))].'; [xs; repmat(box(2) - far, 1, numel(xs))].']; %#ok<AGROW>
    row = row + 1;
end
len = hypot(targets(:, 1) - spots(:, 1).', targets(:, 2) - spots(:, 2).');
pair = matchpairs(len, 10 * max([len(:); 1]));
at = zeros(n, 2);
at(pair(:, 1), :) = spots(pair(:, 2), :);

    function x = free(x)
        x = x(min([abs(x(:) - keep(:).'), inf(numel(x), 1)], [], 2) > d / 2 + 1);
    end
end
