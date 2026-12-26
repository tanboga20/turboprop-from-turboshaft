function hit = segHit(P, Q)
%SEGHIT Which lines run into which boxes: hit(i, j) for the lines [x1 y1 x2 y2] i of P and the
%   boxes [x0 y0 x1 y1] j of Q. A line along an edge of a box does not (0.05 mm).
E = 0.05;
[t0, t1] = deal(zeros(size(P, 1), size(Q, 1)), ones(size(P, 1), size(Q, 1)));
for k = 1:2
    v = P(:, k + 2) - P(:, k);
    a = (Q(:, k).' + E - P(:, k)) ./ v;
    b = (Q(:, k + 2).' - E - P(:, k)) ./ v;
    still = abs(v) < 1e-9;
    if any(still)
        out = P(still, k) <= Q(:, k).' + E | P(still, k) >= Q(:, k + 2).' - E;
        c = -Inf(size(out));
        c(out) = Inf;
        a(still, :) = c;
        b(still, :) = Inf;
    end
    t0 = max(t0, min(a, b));
    t1 = min(t1, max(a, b));
end
hit = t0 < t1;
end
