function d = lengthInside(q, box)
%LENGTHINSIDE The length of the lines q, rows [x1 y1 x2 y2], inside each box [x0 y0 x1 y1].
%   d = lengthInside(q, box): a row for each line, a column for each box.

[t0, t1] = deal(0, 1);
for k = 1:2
    v = q(:, k + 2) - q(:, k);
    v(abs(v) < 1e-9) = 1e-9;
    a = (box(:, k).' - q(:, k)) ./ v;
    b = (box(:, k + 2).' - q(:, k)) ./ v;
    t0 = max(t0, min(a, b));
    t1 = min(t1, max(a, b));
end
d = max(0, t1 - t0) .* hypot(q(:, 3) - q(:, 1), q(:, 4) - q(:, 2));
end
