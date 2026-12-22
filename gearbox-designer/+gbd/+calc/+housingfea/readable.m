function on = readable(m, held, seats, reach)
%READABLE The corner nodes of the surface at which a stress of the model has a meaning.
%   on = gbd.calc.housingfea.readable(m, held, seats, reach): 1xK logical for the corner nodes
%   of the mesh m (gbd.calc.housingfea.solidMesh). Left out is what lies closer than reach
%   [mm] to an inner corner (two faces of the surface that meet at less than 150° of open
%   space: the casting has a fillet there, the model none, and its stress grows with
%   every finer mesh), to the held nodes held (1xN logical) and to the bores of the
%   seats (struct array with x, y, D, z0, B), where the load enters.

X = m.X(:, 1:m.n_corner);
F = double(m.F(1:3, :));
on = false(1, m.n_corner);
on(F(:)) = true;

normal = cross(X(:, F(2, :)) - X(:, F(1, :)), X(:, F(3, :)) - X(:, F(1, :)));
normal = normal ./ vecnorm(normal);
E = [F([1 2], :), F([2 3], :), F([3 1], :)];
of = repmat(1:size(F, 2), 1, 3);
opposite = [F(3, :), F(1, :), F(2, :)];
[e, order] = sortrows(sort(E).');
of = of(order);
opposite = opposite(order);
k = find(all(diff(e) == 0, 2)).';
% how far the third point of the one face stands in front of the other
v = X(:, opposite(k + 1)) - X(:, e(k, 1));
along = X(:, e(k, 2)) - X(:, e(k, 1));
out = v - along .* (sum(v .* along) ./ sum(along.^2));
lift = asind(min(max(sum(out .* normal(:, of(k))) ./ vecnorm(out), -1), 1));
sharp = e(k(lift > 30), :);
bad = [X(:, unique(sharp(:))), (X(:, sharp(:, 1)) + X(:, sharp(:, 2))) / 2, m.X(:, held)];
at = find(on);
for i = at
    d2 = min(sum((bad - X(:, i)).^2));
    on(i) = isempty(d2) || d2 > reach^2;
end
for s = reshape(seats, 1, [])
    r = hypot(X(1, :) - s.x, X(2, :) - s.y);
    on(r < s.D / 2 + reach & X(3, :) > s.z0 - reach & X(3, :) < s.z0 + s.B + reach) = false;
end
end
