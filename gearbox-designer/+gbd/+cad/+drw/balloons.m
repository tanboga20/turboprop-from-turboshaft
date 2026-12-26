function [at, least] = balloons(targets, box, d, gap, keep)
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
%   half a step aside. A flat line may still run through the balloon beside its own. Then a line
%   costs more the more places it runs through, until none does. Where that is not enough, just the
%   lines at fault cost more at the places they had, one round after the other, and at last the rows
%   stand further from the view, which makes the lines steeper. least: how many faults are left.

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
spots = zeros(0, 2);                       % the places of placed(), which matched() reads
[at, least] = deal([], Inf);
for up = (0:3) * pitch
    [these, bad_] = placed(up);
    if bad_ < least
        [at, least] = deal(these, bad_);
    end
    if least == 0
        break
    end
end

    function [to, left] = placed(lift)
        % the places with the rows lift mm further from the view, and the faults left
        spots = zeros(0, 2);
        row = 0;
        while size(spots, 1) < n
            far = gap + d / 2 + lift + row * pitch;
            xs = free(x + mod(row, 2) * pitch / 2);
            spots = [spots; [xs; repmat(box(4) + far, 1, numel(xs))].'; [xs; repmat(box(2) - far, 1, numel(xs))].']; %#ok<AGROW>
            row = row + 1;
        end
        len = hypot(targets(:, 1) - spots(:, 1).', targets(:, 2) - spots(:, 2).');
        to = matched(len);
        left = faults(to);
        if left > 0
            size_ = d / 2 * [-1 -1 1 1];
            m = size(spots, 1);
            [i, j] = ndgrid(1:n, 1:m);
            through = segHit([spots(j(:), :), targets(i(:), :)], spots(:, [1 2 1 2]) + size_);
            through(sub2ind(size(through), 1:n * m, j(:).')) = false;      % its own balloon
            through = reshape(sum(through, 2), n, m);
            for more = [5 10 20 40 80 160]
                now = matched(len + more * through);
                if faults(now) < left
                    [to, left] = deal(now, faults(now));
                end
                if left == 0
                    break
                end
            end
            price = zeros(n, m);
            for round_ = 1:60 * (left > 0)
                [now, had] = matched(len + price);
                [c, bad] = faults(now);
                if c < left
                    [to, left] = deal(now, c);
                end
                if left == 0
                    break
                end
                price(sub2ind([n, m], bad, had(bad))) = price(sub2ind([n, m], bad, had(bad))) + pitch;
            end
        end
    end

    function [to, had] = matched(cost)
        pair = matchpairs(cost, 10 * max([cost(:); 1]));
        to = zeros(n, 2);
        to(pair(:, 1), :) = spots(pair(:, 2), :);
        had = zeros(n, 1);
        had(pair(:, 1)) = pair(:, 2);
    end

    function [c, bad] = faults(at)
        % the lines that run through a balloon of another and those that cross, bad which they are
        q = [at, targets];
        hit = segHit(q, at(:, [1 2 1 2]) + d / 2 * [-1 -1 1 1]);
        hit(1:n + 1:end) = false;
        cross = segCross(q, q);
        c = nnz(hit) + nnz(triu(cross, 1));
        bad = find(any(hit, 2) | any(cross, 2));
    end

    function x = free(x)
        x = x(min([abs(x(:) - keep(:).'), inf(numel(x), 1)], [], 2) > d / 2 + 1);
    end
end
