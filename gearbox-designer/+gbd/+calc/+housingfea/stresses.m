function s = stresses(m, U, E, nu)
%STRESSES Stress of the mesh at its corner nodes, averaged over the elements there.
%   s = gbd.calc.housingfea.stresses(m, U, E, nu) for the displacements U (3N x 1, all u_x,
%   then u_y, then u_z [mm]) of the mesh m (gbd.calc.housingfea.solidMesh) gives s, K x 7 for
%   its K corner nodes: sxx, syy, szz, sxy, syz, sxz and the von Mises stress [MPa]. The
%   strain is linear in a straight-edged element; its corner values are averaged with the
%   volumes of the elements as weights.

[G, V] = gbd.calc.housingfea.gradients(m.X, m.E);
n = size(m.X, 2);
U = reshape(double(U), n, 3);
ends = [1 2; 2 3; 1 3; 1 4; 2 4; 3 4];
sum6 = zeros(m.n_corner, 6);
lambda = E * nu / ((1 + nu) * (1 - 2 * nu));
mu = E / (2 * (1 + nu));
for k = 1:4
    D = zeros(numel(V), 3, 3);                       % du_i/dx_j at corner k
    for a = 1:10
        if a <= 4
            g = (4 * (a == k) - 1) * squeeze3(G, a);
        else
            e = ends(a - 4, :);
            g = 4 * ((e(1) == k) * squeeze3(G, e(2)) + (e(2) == k) * squeeze3(G, e(1)));
        end
        for i = 1:3
            D(:, i, :) = D(:, i, :) + U(m.E(a, :), i) .* reshape(g, [], 1, 3);
        end
    end
    div = lambda * (D(:, 1, 1) + D(:, 2, 2) + D(:, 3, 3));
    s6 = [div + 2 * mu * D(:, 1, 1), div + 2 * mu * D(:, 2, 2), div + 2 * mu * D(:, 3, 3), ...
        mu * (D(:, 1, 2) + D(:, 2, 1)), mu * (D(:, 2, 3) + D(:, 3, 2)), mu * (D(:, 1, 3) + D(:, 3, 1))];
    for j = 1:6
        sum6(:, j) = sum6(:, j) + accumarray(m.E(k, :).', V .* s6(:, j), [m.n_corner, 1]);
    end
end
w = accumarray(reshape(m.E(1:4, :).', [], 1), repmat(V, 4, 1), [m.n_corner, 1]);
s = sum6 ./ w;
s(:, 7) = sqrt(((s(:, 1) - s(:, 2)).^2 + (s(:, 2) - s(:, 3)).^2 + (s(:, 3) - s(:, 1)).^2) / 2 ...
    + 3 * sum(s(:, 4:6).^2, 2));
end

function g = squeeze3(G, a)
g = reshape(G(:, a, :), [], 3);
end
