function C = chain(P, tol, turn)
%CHAIN Pieces put together to paths, end to end.
%   C = gbd.sketch.geom.chain(P, tol) is a struct array with the fields P (the pieces of a
%   path in their order, as gbd.sketch.geom.pieces gives them) and closed. Ends within tol
%   [mm] of each other are joined, the later piece moved onto the earlier; where more than
%   two meet, the nearest goes on. A piece may be run the other way round, with turn false
%   only the way it is.

if nargin < 3
    turn = true;
end
C = struct('P', {}, 'closed', {});
free = true(size(P, 1), 1);
while any(free)
    k = find(free, 1);
    free(k) = false;
    path = P(k, :);
    closed = false;
    for side = 1:2                                  % on from its end, then back from its start
        while true
            if side == 1
                tip = path(end, 3:4);
                ends = {P(:, 1:2), P(:, 3:4)};
            else
                tip = path(1, 1:2);
                ends = {P(:, 3:4), P(:, 1:2)};
            end
            closed = (size(path, 1) > 1 || path(1, 7) > 0) && norm(path(end, 3:4) - path(1, 1:2)) <= tol;
            if closed
                break
            end
            d = [vecnorm(ends{1} - tip, 2, 2), vecnorm(ends{2} - tip, 2, 2)];
            d(~free, :) = Inf;
            if ~turn
                d(:, 2) = Inf;
            end
            [least, j] = min(d(:));
            if isempty(least) || least > tol
                break
            end
            back = j > size(P, 1);
            j = j - back * size(P, 1);
            next = P(j, :);
            if back
                next = gbd.sketch.geom.reversed(next);
            end
            free(j) = false;
            if side == 1
                next(1:2) = tip;
                path = [path; next]; %#ok<AGROW>
            else
                next(3:4) = tip;
                path = [next; path]; %#ok<AGROW>
            end
        end
        if closed
            path(end, 3:4) = path(1, 1:2);
            break
        end
    end
    C(end + 1) = struct('P', path, 'closed', closed); %#ok<AGROW>
end
end
