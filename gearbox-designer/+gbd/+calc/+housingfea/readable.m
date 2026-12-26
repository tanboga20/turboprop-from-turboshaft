function on = readable(m, held, seats, reach, H)
%READABLE The corner nodes of the surface at which a stress of the model has a meaning.
%   on = gbd.calc.housingfea.readable(m, held, seats, reach): 1xK logical for the corner nodes
%   of the mesh m (gbd.calc.housingfea.solidMesh). Left out is what lies closer than reach
%   [mm], a number or one for each corner node (Inf: never read), to an inner corner (two faces of
%   the surface that meet at less than 150° of open space: the casting has a fillet there, the model
%   none, and its stress grows with every finer mesh), to the held nodes held (1xN logical) and to the bores of the
%   seats (struct array with x, y, D, z0, B), where the load enters. The sloping edge of a rib is no such corner,
%   however the mesh bends it. The outer face of the metal round a seat
%   counts, also where that metal is just as thick as reach. So does the node opposite an inner corner,
%   on the other face of the wall: it lies exactly one wall away.
%   on = gbd.calc.housingfea.readable(m, held, seats, reach, H): the housing H
%   (gbd.calc.housingfea.readHousing) has ribs. Where they stand close together no node may lie that far
%   from their corners. In each such gap (gbd.calc.housingfea.gaps) the nodes furthest from the corners
%   count, within a tenth. Their stress is rather too high than too low, and no gap stays without one.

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
k = k(lift > 30);
sharp = e(k, :);
% the sloping edge of a rib is drawn straight. Where the mesh has moved a node of it by a millimetre, a short element stands
% at a large angle, but there is no corner: both faces lie on the edge. At a foot one of them belongs to other metal
if isfield(m, 'edge')
    line = reshape(m.edge([sharp, opposite(k).', opposite(k + 1).']), [], 4);
    sharp = sharp(line(:, 1) == 0 | any(abs(line) ~= abs(line(:, 1)), 2) | max(line(:, 1:2), [], 2) < 0, :);
end
bad = [X(:, unique(sharp(:))), (X(:, sharp(:, 1)) + X(:, sharp(:, 2))) / 2, m.X(:, held)];
at = find(on);
reach = (1 - 1e-6) * reach .* ones(1, m.n_corner);   % a node at just this distance counts, whatever the rounding
far = inf(1, m.n_corner);                            % the distance to the next corner
for i = at
    far(i) = sqrt(min([Inf, sum((bad - X(:, i)).^2)]));
end
free = on;
free(held(1:m.n_corner) | isinf(reach)) = false;
for s = reshape(seats, 1, [])
    r = hypot(X(1, :) - s.x, X(2, :) - s.y);
    free(r < s.D / 2 + 0.9 * reach & X(3, :) > s.z0 - reach & X(3, :) < s.z0 + s.B + reach) = false;
end
on = free & far > reach;
if nargin > 4
    [place, ~, ~, ~] = gbd.calc.housingfea.gaps(H, X);
    for k = 1:size(place, 1)
        in = place(k, :) & free;
        if any(in) && ~any(on & in)
            on(in & far >= 0.9 * max(far(in))) = true;
        end
    end
end
end
