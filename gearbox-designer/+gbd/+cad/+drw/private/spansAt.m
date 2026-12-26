function [lo, hi] = spansAt(s, y)
%SPANSAT Where a line y = const runs inside a step of a solid.
%   [lo, hi] = spansAt(s, y): s one step of solidOf, y a column of heights [mm]; lo and hi
%   have a row per height and a column per piece, the x at which the line enters and leaves
%   the piece; NaN where it misses it. The pieces of one step do not overlap.

y = y(:);
if ~isempty(s.rings)
    ro = half(s.rings(:, 2).', y);
    ri = half(s.rings(:, 1).', y);
    lo = [-ro, ri];
    hi = [-ri, ro];
    past = isnan(ri);                      % beside the hole: one piece from side to side
    hi([past, false(size(past))]) = ro(past);
    hi([false(size(past)), past]) = NaN;
elseif ~isempty(s.discs)
    w = half(s.discs(:, 3).' / 2, y - s.discs(:, 2).');
    lo = s.discs(:, 1).' - w;
    hi = s.discs(:, 1).' + w;
else
    [lo, hi] = deal(NaN(size(y)));
    for e = reshape(s.path, 1, [])
        if strcmp(e.type, 'line')
            q = e.p;
            x = q(1, 1) + (y - q(1, 2)) / (q(2, 2) - q(1, 2)) * (q(2, 1) - q(1, 1));
            x((y - q(1, 2)) .* (y - q(2, 2)) > 0 | q(1, 2) == q(2, 2)) = NaN;
        else
            v = e.p - e.c;
            w = half(hypot(v(1, 1), v(1, 2)), y - e.c(2));
            x = e.c(1) + [-w, w];
            a = atan2(v(:, 2), v(:, 1));
            if ~e.ccw
                a = flipud(a);
            end
            sweep = mod(a(2) - a(1), 2 * pi);
            if sweep > 1e-9
                x(mod(atan2(y - e.c(2), x - e.c(1)) - a(1), 2 * pi) > sweep + 1e-9) = NaN;
            end
        end
        lo = min([lo, x], [], 2);
        hi = max([hi, x], [], 2);
    end
end
end

function w = half(r, y)
% Half the chord of a circle at the height y above its centre, NaN outside it.
w = sqrt(max(r.^2 - y.^2, 0));
w(abs(y) >= r) = NaN;
end
