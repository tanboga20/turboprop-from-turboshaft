function X = oilLine(path, r, step)
%OILLINE Points on the middle line of a bent tube, step [mm] apart or closer, rows [x y z].
%   path: its corners, r: the radius of each inner corner (0 for a mitre). An elbow is drawn
%   from its centre, which lies on the bisector of the corner at r/cos(a/2).
%
%   Shared helper of the tests (not a test itself).

X = path(1, :);
for k = 2:size(path, 1) - 1
    a = path(k - 1, :) - path(k, :);
    b = path(k + 1, :) - path(k, :);
    a = a / norm(a);
    b = b / norm(b);
    turn = pi - acos(max(min(a * b.', 1), -1));
    if r(k - 1) == 0 || turn < 1e-6
        X = [X; between(X(end, :), path(k, :), step)]; %#ok<AGROW>
        continue
    end
    take = r(k - 1) * tan(turn / 2);
    c = path(k, :) + r(k - 1) / cos(turn / 2) * (a + b) / norm(a + b);
    from = path(k, :) + take * a - c;
    to = path(k, :) + take * b - c;
    X = [X; between(X(end, :), c + from, step)]; %#ok<AGROW>
    n = ceil(turn * r(k - 1) / step) + 1;
    s = (1:n).' / n;
    X = [X; c + (sin((1 - s) * turn) * from + sin(s * turn) * to) / sin(turn)]; %#ok<AGROW>
end
X = [X; between(X(end, :), path(end, :), step)];
end

function q = between(a, b, step)
n = max(1, ceil(norm(b - a) / step));
q = a + (1:n).' / n * (b - a);
end
