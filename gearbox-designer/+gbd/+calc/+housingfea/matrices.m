function [K, M] = matrices(X, E, mat)
%MATRICES Stiffness and mass matrix of straight-edged quadratic tetrahedra.
%   [K, M] = gbd.calc.housingfea.matrices(X, E, mat) for the nodes X (3xN, mm) and the
%   elements E (10xM, gbd.calc.housingfea.solidMesh) of a linear elastic, isotropic
%   material mat with E [MPa], nu [-] and rho [t/mm³]. K [N/mm] and M [t] are sparse and
%   symmetric, 3N x 3N, the displacements ordered u_x of every node, then u_y, then u_z: the
%   order and, to rounding, the values of assembleFEMatrices of the Partial Differential
%   Equation Toolbox, which is not needed here (HousingFeaTest compares the two).
%
%   With straight edges the shape functions N_a are polynomials of the volume coordinates
%   L_i, whose gradients g_i are constant in an element, so every integral is exact:
%     S^pq_ab = ∫ N_a,p N_b,q dV = V sum_ij g_ip g_jq C_ai,bj
%     K^pq = lambda S^pq + mu S^qp + mu delta_pq (S^xx + S^yy + S^zz),   M_ab = rho V m_ab

[C, m] = reference();
[G, V] = gbd.calc.housingfea.gradients(X, E);
n = size(X, 2);
[b, a] = meshgrid(1:10);
I = double(E(a(:), :)).';
J = double(E(b(:), :)).';
swap = sub2ind([10 10], b(:), a(:));
block = @(v) sparse(I(:), J(:), v(:), n, n);

S = cell(3);
for p = 1:3
    for q = p:3
        W = zeros(numel(V), 16);
        for i = 1:4
            for j = 1:4
                W(:, i + 4 * (j - 1)) = V .* G(:, i, p) .* G(:, j, q);
            end
        end
        S{p, q} = W * C;
    end
end
lambda = mat.E * mat.nu / ((1 + mat.nu) * (1 - 2 * mat.nu));
mu = mat.E / (2 * (1 + mat.nu));
trace = mu * (S{1, 1} + S{2, 2} + S{3, 3});
B = cell(3);
for p = 1:3
    B{p, p} = block((lambda + mu) * S{p, p} + trace);
    S{p, p} = [];
    for q = p + 1:3
        B{p, q} = block(lambda * S{p, q} + mu * S{p, q}(:, swap));
        B{q, p} = B{p, q}.';
        S{p, q} = [];
    end
end
K = cell2mat(B);
K = (K + K.') / 2;
if nargout > 1
    M = block(mat.rho * V .* m(:).');
    M = blkdiag(M, M, M);
    M = (M + M.') / 2;
end
end

function [C, m] = reference()
% The integrals over the reference element, divided by its volume: C, 16x100, of the
% products of dN_a/dL_i and dN_b/dL_j, row i + 4(j - 1), column a + 10(b - 1), and m, 10x10,
% of N_a N_b. dN_a/dL_i = sum_k D(a,i,k) L_k and N_a = sum_kl Q(k,l,a) L_k L_l.
persistent kept
if isempty(kept)
    ends = [1 2; 2 3; 1 3; 1 4; 2 4; 3 4];
    D = zeros(10, 4, 4);
    Q = zeros(4, 4, 10);
    for a = 1:4
        D(a, a, :) = -1;
        D(a, a, a) = 3;                                  % 4 L_a - 1
        Q(a, :, a) = -1;
        Q(a, a, a) = 1;                                  % 2 L_a² - L_a
    end
    for e = 1:6
        i = ends(e, 1);
        j = ends(e, 2);
        D(4 + e, i, j) = 4;
        D(4 + e, j, i) = 4;
        Q(i, j, 4 + e) = 4;
    end
    two = (1 + eye(4)) / 20;                             % ∫ L_k L_l dV / V
    C = zeros(16, 100);
    for a = 1:10
        for b = 1:10
            c = reshape(D(a, :, :), 4, 4) * two * reshape(D(b, :, :), 4, 4).';
            C(:, a + 10 * (b - 1)) = c(:);
        end
    end
    m = zeros(10);
    [k, l, r, s] = ndgrid(1:4);
    count = arrayfun(@(q) prod(factorial(histcounts([k(q) l(q) r(q) s(q)], 0.5:4.5))), 1:256);
    four = 6 * reshape(count, 4, 4, 4, 4) / factorial(7);
    for a = 1:10
        for b = 1:10
            m(a, b) = sum(reshape(Q(:, :, a), [], 1) .* reshape(four, 16, 16) .* reshape(Q(:, :, b), 1, []), 'all');
        end
    end
    kept = {C, m};
end
[C, m] = kept{:};
end
