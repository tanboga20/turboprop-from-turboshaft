function q = pointsOf(seg)
%POINTSOF The points of a path of lines and arcs, an arc in steps of at most 3 degrees.

q = zeros(0, 2);
for e = reshape(seg, 1, [])
    q(end + 1, :) = e.p(1, :); %#ok<AGROW>
    if strcmp(e.type, 'arc')
        v = e.p - e.c;
        t = atan2(v(:, 2), v(:, 1));
        turn = mod(t(2) - t(1), 2 * pi);
        if turn < 1e-9
            turn = 2 * pi;
        end
        if ~e.ccw
            turn = turn - 2 * pi * (turn < 2 * pi);
        end
        n = max(2, ceil(abs(turn) / (pi / 60)));
        t = t(1) + turn * (1:n - 1).' / n;
        q = [q; e.c + hypot(v(1, 1), v(1, 2)) * [cos(t), sin(t)]]; %#ok<AGROW>
    end
end
end
