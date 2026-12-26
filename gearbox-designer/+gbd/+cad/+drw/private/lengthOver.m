function d = lengthOver(q, box)
%LENGTHOVER The length of the lines q, rows [x1 y1 x2 y2], over the boxes [x0 y0 x1 y1] together.
%   d = lengthOver(q, box): a column; a stretch inside two boxes counts once (lengthInside
%   counts it for each box).

[t0, t1] = deal(zeros(size(q, 1), size(box, 1)), ones(size(q, 1), size(box, 1)));
for k = 1:2
    v = q(:, k + 2) - q(:, k);
    v(abs(v) < 1e-9) = 1e-9;
    a = (box(:, k).' - q(:, k)) ./ v;
    b = (box(:, k + 2).' - q(:, k)) ./ v;
    t0 = max(t0, min(a, b));
    t1 = min(t1, max(a, b));
end
t0 = min(t0, 1);
t1 = max(t0, t1);
[t0, order] = sort(t0, 2);
n = size(t0, 1);
t1 = reshape(t1((1:n).' + n * (order - 1)), size(t0));
done = [zeros(n, 1), cummax(t1(:, 1:end - 1), 2)];      % how far the boxes before it reach
d = sum(max(0, t1 - max(t0, done)), 2) .* hypot(q(:, 3) - q(:, 1), q(:, 4) - q(:, 2));
end
