function r = shaftLoads(L, F)
%SHAFTLOADS Bearing loads and bending moments of a shaft with gear forces at any angle.
%   r = gbd.agb.shaftLoads(L, F)
%
%   The shaft turns about x, in bearings at x = 0 and x = L [mm]; y and z are the two
%   directions across it. F is a struct array with one element per gear mesh, each between
%   the bearings:
%     x        place of the mesh [mm]
%     Fy, Fz   force of the mate on the gear across the shaft [N]
%     Fa       axial force on the gear, positive towards x = L [N]
%     r        [y z] of the contact point from the shaft's axis [mm]: there the axial force
%              acts, so it bends the shaft by -Fa r
%   In each direction the moments about the bearing at 0 give the load on the bearing at L,
%   R_L = sum(F x - Fa r)/L, and R_0 = sum(F) - R_L; the bending moment at x is R_0 x less
%   the moments of the meshes before it.
%
%   r has the fields
%     R        2x2: load on the bearing at 0 (row 1) and at L (row 2) in y and z [N]
%     Fr       1x2: their resultants [N]
%     Fa       the axial load that is left for a bearing, sum of Fa [N]
%     M        2xn: bending moment at each mesh in y and z [N·m]. The axial force makes a
%              step in it: the side with the larger resultant is given
%     M_res    1xn: its resultant [N·m]
%     M_max    the largest of them [N·m]
%     slope    1x2: the slope of the shaft in the bearings at 0 and at L times E I [N·mm²],
%              for a shaft of one section. With y'' = M/(E I) and y = 0 in both bearings it is
%              the integral of M (L - x) and of M x over the shaft, divided by L; the two
%              directions are added as a resultant
%   Error gbd:agb:span for a mesh that is not between the bearings (a programming error).

F = reshape(F, 1, []);
x = [F.x];
if any(x <= 0 | x >= L)
    error('gbd:agb:span', 'shaftLoads: a gear mesh must lie between the bearings.');
end
Q = [F.Fy; F.Fz];
C = -[F.Fa] .* reshape([F.r], 2, []);       % N·mm
RL = sum(Q .* x + C, 2) / L;
R0 = sum(Q, 2) - RL;
n = numel(x);
M = zeros(2, n);
for k = 1:n
    before = moment(x < x(k));
    after = moment(x <= x(k));
    M(:, k) = before;
    if norm(after) > norm(before)
        M(:, k) = after;
    end
end
M_res = sqrt(sum(M.^2, 1));
after = L - x;                              % the part of the shaft beyond each mesh
A = sum(Q .* x .* after .* (L + after) + C .* (3 * after.^2 - L^2), 2) / (6 * L);
B = sum(Q .* x .* after .* (L + x) + C .* (L^2 - 3 * x.^2), 2) / (6 * L);
r = struct('R', [R0, RL].', 'Fr', [norm(R0), norm(RL)], 'Fa', sum([F.Fa]), 'M', M, 'M_res', M_res, ...
    'M_max', max(M_res), 'slope', [norm(A), norm(B)]);

    function m = moment(on)
        % The bending moment at x(k) with the meshes on counted as passed [N·m].
        m = (R0 * x(k) - sum(Q(:, on) .* (x(k) - x(1, on)) - C(:, on), 2)) / 1e3;
    end
end
