function u = expand(m, K, T, mat, T0)
%EXPAND How a cast part deforms when it warms up unevenly, free of any support.
%   u = gbd.calc.housingtherm.expand(m, K, T, mat, T0)
%     m     the mesh of the half x >= 0 (gbd.calc.housingfea.solidMesh)
%     K     its stiffness matrix [N/mm] (gbd.calc.housingfea.matrices), 3N x 3N
%     T     temperature of every node [°C]
%     mat   E [MPa], nu and alpha [1/K]
%     T0    the temperature at which the part has its size [°C]
%   u are the displacements [mm], all u_x, then u_y, then u_z. The part is held only as far as
%   it could move as a whole: u_x = 0 on the plane x = 0, by symmetry, and on this plane u_y and
%   u_z of one node and u_y of another. An even temperature so leaves it without stress.
%   The load is that of the initial strain alpha (T - T0), T quadratic in each element, with
%   exact integrals: f_ap = E alpha/(1 - 2 nu) ∫ dN_a/dx_p (T - T0) dV.

[G, V] = gbd.calc.housingfea.gradients(m.X, m.E);
n = size(m.X, 2);
R = reference();
E = double(m.E);
theta = reshape(T(E(:)) - T0, 10, []).';            % elements x 10
f = zeros(3 * n, 1);
for i = 1:4
    load_i = theta * reshape(R(i, :, :), 10, 10).';  % ∫ dN_a/dL_i (T - T0) dV / V
    for p = 1:3
        f((p - 1) * n + (1:n)) = f((p - 1) * n + (1:n)) + accumarray(reshape(E, [], 1), ...
            reshape((V .* G(:, i, p) .* load_i).', [], 1), [n, 1]);
    end
end
f = f * mat.E * mat.alpha / (1 - 2 * mat.nu);

plane = find(m.X(1, :) < 1e-9);
[~, a] = min(m.X(3, plane) + 1e-3 * abs(m.X(2, plane)));
[~, b] = max(m.X(3, plane) - 1e-3 * abs(m.X(2, plane)));
fixed = [plane, n + plane([a b]), 2 * n + plane(a)];
free = setdiff(1:3 * n, fixed);
u = zeros(3 * n, 1);
u(free) = decomposition(K(free, free), 'chol') \ f(free);
end

function R = reference()
% ∫ dN_a/dL_i N_b dV / V for the quadratic tetrahedron, indices i, a, b.
persistent kept
if isempty(kept)
    ends = [1 2; 2 3; 1 3; 1 4; 2 4; 3 4];
    D = zeros(10, 4, 4);                             % dN_a/dL_i = sum_k D(a,i,k) L_k
    Q = zeros(4, 4, 10);                             % N_b = sum_kl Q(k,l,b) L_k L_l
    for a = 1:4
        D(a, a, :) = -1;
        D(a, a, a) = 3;
        Q(a, :, a) = -1;
        Q(a, a, a) = 1;
    end
    for e = 1:6
        D(4 + e, ends(e, 1), ends(e, 2)) = 4;
        D(4 + e, ends(e, 2), ends(e, 1)) = 4;
        Q(ends(e, 1), ends(e, 2), 4 + e) = 4;
    end
    [k, l, j] = ndgrid(1:4);
    three = arrayfun(@(q) prod(factorial(histcounts([k(q) l(q) j(q)], 0.5:4.5))), 1:64) / 120;   % ∫ L_k L_l L_j dV / V
    three = reshape(three, 4, 4, 4);
    kept = zeros(4, 10, 10);
    for i = 1:4
        for a = 1:10
            for b = 1:10
                kept(i, a, b) = sum(reshape(D(a, i, :), 4, 1) .* reshape(three .* 1, 4, 16) .* reshape(Q(:, :, b), 1, 16), 'all');
            end
        end
    end
end
R = kept;
end
