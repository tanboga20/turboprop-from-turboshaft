function D = down(outline, dir)
%DOWN The lowest and the highest point of an outline.
%   D = gbd.cad.oil.down(outline, dir): outline a closed convex path of lines and arcs, [x y]
%   in mm (gbd.cad.hullOutline), dir [x y] the direction in which the weight pulls, of any
%   length. Oil gathers at the lowest point, air at the highest. Fields:
%     dir          the direction as a unit vector
%     low, high    the points [x y]; where a straight side lies level, its middle
%     flat, flatHigh   half the length of that level side, 0 at a round end
%     R, Rhigh     radius of the outline there, Inf on a level side
%   Error gbd:cad:oil:down for a direction of no length.

if numel(dir) ~= 2 || ~all(isfinite(dir)) || norm(dir) == 0
    error('gbd:cad:oil:down', 'The direction of the weight needs two numbers that are not both zero.');
end
dir = reshape(dir, 1, 2) / norm(dir);
[low, flat, R] = support(outline, dir);
[high, flatHigh, Rhigh] = support(outline, -dir);
D = struct('dir', dir, 'low', low, 'high', high, 'flat', flat, 'flatHigh', flatHigh, 'R', R, 'Rhigh', Rhigh);
end

function [p, flat, R] = support(seg, dir)
% The point of a convex outline that lies farthest along dir.
xy = vertcat(seg.p);
size_ = max(max(xy) - min(xy));
if size_ == 0                               % one full circle
    size_ = 2 * norm(seg(1).p(1, :) - seg(1).c);
end
tol = 1e-9 * size_;
best = -Inf;
[p, flat, R] = deal([NaN NaN], 0, Inf);
for s = seg
    d = diff(s.p);
    if strcmp(s.type, 'line')
        h = s.p * dir.';
        level = abs(h(1) - h(2)) <= tol && norm(d) > tol;
        if max(h) > best + tol || (level && max(h) > best - tol)
            best = max(h);
            [~, k] = max(h);
            [p, flat, R] = deal(s.p(k, :), 0, Inf);
            if level
                [p, flat] = deal(mean(s.p, 1), norm(d) / 2);
            end
        end
    else
        r = norm(s.p(1, :) - s.c);
        a = atan2(s.p(:, 2) - s.c(2), s.p(:, 1) - s.c(1));
        turn = mod(a(2) - a(1), 2 * pi);
        turn = turn + 2 * pi * (turn < 1e-12 && numel(seg) == 1);
        u = mod(atan2(dir(2), dir(1)) - a(1), 2 * pi);
        q = s.c + r * dir;
        if (u <= turn + 1e-9 || 2 * pi - u < 1e-9) && turn > 1e-9 && q * dir.' > best + tol
            best = q * dir.';
            [p, flat, R] = deal(q, 0, r);
        end
    end
end
end
