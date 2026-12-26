function A = unionArea(C)
%UNIONAREA The area that circles cover together, in closed form.
%   A = unionArea(C): C rows [x y D]; they may overlap and lie in each other. The sum runs over
%   the arcs of each circle that no other one covers (theorem of Green).

A = 0;
C = unique(C, 'rows');
for i = 1:size(C, 1)
    r = C(i, 3) / 2;
    v = C(:, 1:2) - C(i, 1:2);
    [d, R] = deal(hypot(v(:, 1), v(:, 2)), C(:, 3) / 2);
    d(i) = Inf;
    if any(d <= R - r)                      % all of it lies in another one
        continue
    end
    k = d < R + r & d > r - R;              % those that cut it, and the arcs they cover
    half = acos((d(k).^2 + r^2 - R(k).^2) ./ (2 * d(k) * r));
    from = mod(atan2(v(k, 2), v(k, 1)) - half, 2 * pi);
    arc = sortrows([from, from + 2 * half; from - 2 * pi, from - 2 * pi + 2 * half]);
    a = 0;
    for q = [arc; 2 * pi, 2 * pi].'
        b = min(q(1), 2 * pi);
        if b > a
            A = A + r / 2 * (r * (b - a) + C(i, 1) * (sin(b) - sin(a)) - C(i, 2) * (cos(b) - cos(a)));
        end
        a = max(a, q(2));
    end
end
end
