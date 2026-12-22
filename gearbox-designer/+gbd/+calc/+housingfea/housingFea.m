function r = housingFea(parts, seats, opt)
%HOUSINGFEA A cast housing under unit loads on its bearing seats, and its vibrations.
%   r = gbd.calc.housingfea.housingFea(parts, seats, opt) solves the parts of the housing
%   (gbd.calc.housingfea.castParts) as one linear elastic solid. Lengths in mm, forces in N, masses in t.
%     seats   struct array with x, y, D, z0, B: the bores the loads enter
%     opt     h         element size, also along the thin walls
%             E, nu, rho   [MPa], [-], [t/mm³]
%             z, outline, wall   the engine side: the plane z, the rows [x y D] of the
%                       outline there and the wall whose edge is held
%             supports  cellstr: 'rim', all of this edge held, 'pads', four parts of it of 30°,
%                       at 45° to the plane of the axes; each is solved
%             rigid     struct array with m and g: a mass m [t] that moves by g.' q, q the
%                       motions of all seats in a column (a moment of inertia [t mm²] when
%                       g gives a rotation)
%             modes     the number of natural frequencies
%             asked     6xS logical: the forces and moments on the seats that are solved
%             pressed   1xS logical: the seats a roller bearing presses on
%   The housing is symmetric to the plane x = 0 through its axes; the half x >= 0 is solved
%   twice, for the symmetric and for the antisymmetric part of any load. Error
%   gbd:calc:housingfea:symmetry when a seat has no mirror image,
%   gbd:calc:housingfea:support when nothing is held.
%   r has the fields mesh (gbd.calc.housingfea.solidMesh), E, nu, seats, nodes, seconds,
%   and case, one per support, with
%     C        compliance, 6S x 6S: motion of seat i, its displacement [mm] and rotation [rad]
%              at the middle of its bore, for a unit force [N] or moment [N mm] on seat j; NaN
%              columns were not solved
%     f        natural frequencies [Hz], share, 3 x modes: the part of the moving mass that
%              takes part in x, y and z, side: 1 symmetric, 2 antisymmetric, shape, 3N x modes
%     U, map   the displacements of the half x >= 0: U{1} map{1} Q + U{2} map{2} Q for the
%              loads Q (6S x 1, NaN columns excepted); its mirror image has the difference
%     Cp, Up, mapp   the same for the nine pressures of each pressed seat (9S x 1,
%              gbd.calc.housingfea.bearingPressure): the motions of the seats are Cp a
%     balance  the largest of |reaction + load|/load over the solved forces
%     held     1xN logical, the held nodes
%   Forces and moments enter as even tractions over the bore and motions are read as its mean
%   ones (gbd.calc.housingfea.coupling), so that C is symmetric.

t0 = tic;
% a seat that ends short of a face of its wall has a longer hole: the mesh gets planes where
% the bearing begins and ends
place = arrayfun(@(s) struct('name', 'Seat', 'type', 'Pocket', 'args', struct('outline', [], ...
    'circles', [s.x, s.y, s.D], 'z0', s.z0, 'z1', s.z0 + s.B)), seats);
% the inside of a nose lies running_clearance outside its bearings: the two stay apart in a
% housing with thick walls too
thin = min(opt.wall, 3 * gbd.cad.rule('running_clearance'));
m = gbd.calc.housingfea.solidMesh(struct('features', [{parts.features}, {place}]), opt.h, thin, ...
    optional(opt, 'n_wall', 1));
[X, n] = deal(m.X, size(m.X, 2));
seconds = toc(t0);
t0 = tic;
[K, M] = gbd.calc.housingfea.matrices(X, m.E, opt);
seconds(2) = toc(t0);

% ---- the seats: their load vectors on the half, and what a load on the whole is there
S = numel(seats);
mirror = [-1 1 1 1 -1 -1];                       % how the six motions look in the mirror
own = {[2 3 4], [1 5 6]};                        % those the symmetric and the antisymmetric half has
b = {sparse(3 * n, 6 * S), sparse(3 * n, 6 * S)};
map = {zeros(6 * S), zeros(6 * S)};
flip9 = [1 -1 1 1 -1 1 -1 1 -1];                 % the nine pressures in the mirror
bp = {sparse(3 * n, 9 * S), sparse(3 * n, 9 * S)};
mapp = {zeros(9 * S), zeros(9 * S)};
for i = 1:S
    s = seats(i);
    k = 6 * (i - 1) + (1:6);
    if s.x < -1e-6
        continue                                 % stands behind its mirror image
    end
    F = m.F(:, bore(m, s));
    if isempty(F)
        error('gbd:calc:housingfea:seat', 'Seat %d has no surface.', i);
    end
    [W, A, P] = gbd.calc.housingfea.coupling(X, F, [s.x; s.y; s.z0 + s.B / 2]);
    on9 = 9 * (i - 1) + (1:9);
    P = P * (2 / full(sum(P(1:n, 2))) / (1 + (abs(s.x) <= 1e-6)));    % cos θ/2 has the resultant 1
    if abs(s.x) <= 1e-6
        W = W / (A + diag(mirror) * A * diag(mirror));
        for c = 1:2
            b{c}(:, k(own{c})) = W(:, own{c});
            map{c}(k(own{c}), k(own{c})) = eye(3);
            mine = flip9 == 3 - 2 * c;
            bp{c}(:, on9(mine)) = P(:, mine);
            mapp{c}(on9(mine), on9(mine)) = eye(nnz(mine));
        end
    else
        j = find(abs([seats.x] + s.x) < 1e-6 & abs([seats.y] - s.y) < 1e-6 & abs([seats.D] - s.D) < 1e-6 ...
            & abs([seats.z0] - s.z0) < 1e-6 & abs([seats.B] - s.B) < 1e-6);
        if ~isscalar(j)
            error('gbd:calc:housingfea:symmetry', 'Seat %d has no mirror image.', i);
        end
        for c = 1:2
            b{c}(:, k) = W / A;
            map{c}(k, k) = eye(6) / 2;
            map{c}(k, 6 * (j - 1) + (1:6)) = (3 - 2 * c) * diag(mirror) / 2;
            bp{c}(:, on9) = P;
            mapp{c}(on9, on9) = eye(9) / 2;
            mapp{c}(on9, 9 * (j - 1) + (1:9)) = (3 - 2 * c) * diag(flip9) / 2;
        end
    end
end
asked = reshape(logical(opt.asked), 1, []);
pressed = repelem(reshape(logical(opt.pressed), 1, []), 9);

plane = X(1, :) < 1e-9;
edge = rim(X, opt);
total = zeros(3 * n, 3);
for d = 1:3
    total((d - 1) * n + (1:n), d) = 1;
end
r = struct('mesh', m, 'E', opt.E, 'nu', opt.nu, 'seats', seats, 'nodes', n, 'seconds', seconds, 'case', []);
for u = 1:numel(opt.supports)
    t0 = tic;
    held = edge;
    if strcmp(opt.supports{u}, 'pads')
        mid = (min(X(2, edge)) + max(X(2, edge))) / 2;
        a = atan2d(X(2, :) - mid, X(1, :));
        held = edge & abs(abs(a) - 45) <= 15;
    end
    if ~any(held)
        error('gbd:calc:housingfea:support', 'No node is held.');
    end
    q = struct('C', NaN(6 * S), 'f', [], 'share', [], 'side', [], 'shape', [], 'U', {cell(1, 2)}, ...
        'map', {cell(1, 2)}, 'Cp', zeros(6 * S, 9 * S), 'Up', {cell(1, 2)}, 'mapp', {cell(1, 2)}, ...
        'balance', 0, 'held', held);
    q.C(:, asked) = 0;
    for c = 1:2
        fixed = repmat(held, 1, 3);
        on = {[true false false], [false true true]};
        for d = find(on{c})
            fixed((d - 1) * n + find(plane)) = true;
        end
        free = find(~fixed);
        Kf = K(free, free);
        D = decomposition(Kf, 'chol');
        g = find(any(map{c}(:, asked), 2) & any(b{c}, 1).');   % the unit loads this half needs
        gp = find(any(mapp{c}(:, pressed), 2) & any(bp{c}, 1).');
        B = full([b{c}(:, g), bp{c}(:, gp)]);
        V = zeros(3 * n, size(B, 2));
        V(free, :) = D \ B(free, :);
        for d = find(~on{c})                                  % the plane reacts in the others
            F = sum(B((d - 1) * n + (1:n), :));
            at = (d - 1) * n + find(held);
            left = sum(K(at, :) * V, 1) + F;
            big = abs(F) > 0.1;                               % the unit forces along d
            q.balance = max([q.balance, abs(left(big) ./ F(big))]);
        end
        moved = 2 * map{c}.' * full(b{c}.' * V);              % of all seats, per solution
        [one, two] = deal(1:numel(g), numel(g) + (1:numel(gp)));
        q.C(:, asked) = q.C(:, asked) + moved(:, one) * map{c}(g, asked);
        q.Cp = q.Cp + moved(:, two) * mapp{c}(gp, :);
        [q.U{c}, q.Up{c}] = deal(single(V(:, one)), single(V(:, two)));
        [q.map{c}, q.mapp{c}] = deal(map{c}(g, :), mapp{c}(gp, :));

        if opt.modes > 0
            v = cell(1, numel(opt.rigid));                    % a mass on the whole is twice that on a half
            for p = 1:numel(v)
                v{p} = sqrt(2 * opt.rigid(p).m) * (b{c} * sparse(map{c} * opt.rigid(p).g(:)));
            end
            v = [sparse(3 * n, 0), v{:}];
            Mc = M + v * v.';
            Mf = Mc(free, free);
            [phi, w2] = eigs(@(x) D \ x, numel(free), Mf, opt.modes, 'smallestabs', ...
                'IsFunctionSymmetric', true, 'Tolerance', 1e-7);
            phi = phi ./ sqrt(sum(phi .* (Mf * phi)));
            shape = zeros(3 * n, opt.modes);
            shape(free, :) = phi;
            part = (shape.' * (Mc * total)).^2 ./ sum(total .* (Mc * total));
            part(:, on{c}) = 0;
            q.f = [q.f, sqrt(abs(diag(w2))).' / (2 * pi)];
            q.share = [q.share, part.'];
            q.side = [q.side, repmat(c, 1, opt.modes)];
            q.shape = [q.shape, single(shape)];
        end
    end
    [q.f, order] = sort(q.f);
    order = order(1:min(end, opt.modes));
    q.f = q.f(1:numel(order));
    q.share = q.share(:, order);
    q.side = q.side(order);
    q.shape = q.shape(:, order);
    r.case = [r.case, q];
    r.seconds(end + 1) = toc(t0);
end
end

function on = bore(m, s)
% The faces of the mesh on the bore of the seat s: they face its axis, their corners on the
% polygon that stands for the circle, whose radius is up to 2.4 % larger.
x = @(k) m.X(:, m.F(k, :)) - [s.x; s.y; s.z0];
[a, b, c] = deal(x(1), x(2), x(3));
n = cross(b - a, c - a);
r = [hypot(a(1, :), a(2, :)); hypot(b(1, :), b(2, :)); hypot(c(1, :), c(2, :))] - s.D / 2;
z = [a(3, :); b(3, :); c(3, :)];
on = all(r > -0.1 & r < max(0.024 * s.D / 2, 0.1)) & abs(n(3, :)) < 1e-6 * vecnorm(n) ...
    & sum(n(1:2, :) .* (a(1:2, :) + b(1:2, :) + c(1:2, :))) < 0 ...
    & min(z) > -m.merged - 1e-3 & max(z) < s.B + m.merged + 1e-3;
end

function on = rim(X, opt)
% The nodes of the edge of the shell in the plane opt.z: within the wall of the outline.
on = false(1, size(X, 2));
at = find(abs(X(3, :) - opt.z) < 1e-6);
inner = opt.outline - [0 0 2 * opt.wall];
Q = gbd.calc.housingfea.outlinePoints(inner);
in = inpolygon(X(1, at), X(2, at), Q(:, 1), Q(:, 2));
d = zeros(1, numel(at));
for k = 1:numel(at)
    d(k) = min(hypot(Q(:, 1) - X(1, at(k)), Q(:, 2) - X(2, at(k))));
end
Q = gbd.calc.housingfea.outlinePoints(opt.outline + [0 0 1]);
out = ~inpolygon(X(1, at), X(2, at), Q(:, 1), Q(:, 2));
on(at) = (~in | d < 0.1 * opt.wall) & ~out;
end

function v = optional(s, name, v)
if isfield(s, name)
    v = s.(name);
end
end
