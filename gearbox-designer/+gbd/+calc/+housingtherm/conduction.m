function K = conduction(m, k)
%CONDUCTION The heat conduction matrix of straight-edged quadratic tetrahedra.
%   K = gbd.calc.housingtherm.conduction(m, k) for the mesh m (gbd.calc.housingfea.solidMesh, mm)
%   and the conductivity k [W/(m·K)] is the sparse, symmetric N x N matrix [W/K] of
%   K_ab = k ∫ ∇N_a · ∇N_b dV. The shape functions are polynomials of the volume coordinates,
%   so every integral is exact.

[G, V] = gbd.calc.housingfea.gradients(m.X, m.E);
ends = [1 2; 2 3; 1 3; 1 4; 2 4; 3 4];
D = zeros(10, 4, 4);                                 % dN_a/dL_i = sum_k D(a,i,k) L_k
for a = 1:4
    D(a, a, :) = -1;
    D(a, a, a) = 3;
end
for e = 1:6
    D(4 + e, ends(e, 1), ends(e, 2)) = 4;
    D(4 + e, ends(e, 2), ends(e, 1)) = 4;
end
two = (1 + eye(4)) / 20;                             % ∫ L_k L_l dV / V
values = zeros(numel(V), 100);
for i = 1:4
    for j = 1:4
        g = V .* sum(G(:, i, :) .* G(:, j, :), 3);
        c = reshape(D(:, i, :), 10, 4) * two * reshape(D(:, j, :), 10, 4).';
        values = values + g * c(:).';
    end
end
[b, a] = meshgrid(1:10);
n = size(m.X, 2);
E = double(m.E);
K = sparse(reshape(E(a(:), :), [], 1), reshape(E(b(:), :), [], 1), 1e-3 * k * reshape(values.', [], 1), n, n);
K = (K + K.') / 2;
end
