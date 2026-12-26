function q = lineInBox(q, box)
%LINEINBOX The part of a line [x1 y1 x2 y2] inside a box [x0 y0 x1 y1], [] for none.

v = q(3:4) - q(1:2);
t = [0 1];
for k = 1:2
    if abs(v(k)) < 1e-12
        if q(k) < box(k) || q(k) > box(k + 2)
            q = [];
            return
        end
        continue
    end
    s = sort((box([k, k + 2]) - q(k)) / v(k));
    t = [max(t(1), s(1)), min(t(2), s(2))];
end
if t(2) - t(1) < 1e-9
    q = [];
else
    q = [q(1:2) + t(1) * v, q(1:2) + t(2) * v];
end
end
