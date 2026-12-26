function [W, A, P] = coupling(X, F, c)
%COUPLING The mean motion of a surface and the even load that works on it.
%   [W, A] = gbd.calc.housingfea.coupling(X, F, c) for the faces F (6xL, nodes as in
%   gbd.calc.housingfea.solidMesh) of the mesh with the nodes X (3xN) and the point c [mm].
%   R(x), 3x6, is the motion of a point x of a rigid body for a unit of its displacement at c
%   and of its rotation about c, (u_x, u_y, u_z, w_x, w_y, w_z). Then
%     W = ∫ N' R dA, 3N x 6, and A = ∫ R' R dA, 6 x 6,
%   so that q = A \ (W.' u) is the rigid motion nearest to the displacements u of the surface
%   (least squares over its area) and f = W (A \ Q) are the nodal forces of the traction
%   R (A \ Q), whose resultant at c is the force and moment Q: an even traction for a force,
%   one that grows with the distance from c for a moment. The two are conjugate: Q.' q =
%   f.' u. Quadrature of degree 4, exact for flat faces with straight edges.
%   [W, A, P] = gbd.calc.housingfea.coupling(X, F, c) also gives P, 3N x 9: the nodal forces of
%   nine pressures on a bore about the axis through c along z, which push away from the axis:
%   1, cos θ, sin θ, cos 2θ, sin 2θ, cos 4θ, sin 4θ, cos 6θ, sin 6θ, θ from x. Any pressure of
%   a roller bearing is a sum of them (gbd.calc.housingfea.bearingPressure).

a = [0.445948490915965, 0.091576213509771];
w = [0.223381589678011, 0.109951743655322];
L = zeros(3, 6);
for i = 1:2
    L(:, 3 * i - 2:3 * i) = a(i) + (1 - 3 * a(i)) * eye(3);
end
w = repelem(w, 3);
N = [L .* (2 * L - 1); 4 * L([1 2 3], :) .* L([2 3 1], :)];      % 6 nodes x 6 points
p = @(k) X(:, F(k, :));
area = vecnorm(cross(p(2) - p(1), p(3) - p(1))) / 2;
n = size(X, 2);
[I, J, V, Vp] = deal(cell(1, 6));
A = zeros(6);
for g = 1:6
    x = L(1, g) * p(1) + L(2, g) * p(2) + L(3, g) * p(3) - c(:);
    o = zeros(1, size(F, 2));
    R = cat(3, [o + 1; o; o], [o; o + 1; o], [o; o; o + 1], ...
        [o; -x(3, :); x(2, :)], [x(3, :); o; -x(1, :)], [-x(2, :); x(1, :); o]);
    R2 = reshape(R, [], 6);
    A = A + R2.' * (repelem(w(g) * area(:), 3) .* R2);
    for k = 1:6
        v = zeros(6, 3, size(F, 2));
        for d = 1:3
            v(:, d, :) = N(:, g) * (w(g) * area .* R(d, :, k));
        end
        [i, d] = ndgrid(1:6, 1:3);
        rows = reshape(F(i(:), :), 6, 3, []) + reshape((d - 1) * n, 6, 3);
        I{g} = [I{g}; rows(:)];
        J{g} = [J{g}; repmat(k, numel(rows), 1)];
        V{g} = [V{g}; v(:)];
    end
    if nargout > 2
        r = hypot(x(1, :), x(2, :));
        t = atan2(x(2, :), x(1, :));
        shape = [o + 1; cos(t); sin(t); cos(2 * t); sin(2 * t); cos(4 * t); sin(4 * t); cos(6 * t); sin(6 * t)];
        for k = 1:9
            v = zeros(6, 3, size(F, 2));
            for d = 1:2
                v(:, d, :) = N(:, g) * (w(g) * area .* shape(k, :) .* x(d, :) ./ r);
            end
            Vp{g} = [Vp{g}; v(:)];
        end
    end
end
W = sparse(vertcat(I{:}), vertcat(J{:}), vertcat(V{:}), 3 * n, 6);
if nargout > 2
    [i, d] = ndgrid(1:6, 1:3);
    rows = reshape(F(i(:), :), 6, 3, []) + reshape((d - 1) * n, 6, 3);
    column = repelem((1:9).', numel(rows));
    P = sparse(repmat(rows(:), 9 * 6, 1), repmat(column, 6, 1), vertcat(Vp{:}), 3 * n, 9);
end
end
