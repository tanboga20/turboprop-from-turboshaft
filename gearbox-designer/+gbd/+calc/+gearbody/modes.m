function [M, K] = modes(body, waves, fmax)
%MODES The natural frequencies of the body of a gear, by the number of waves around it.
%   M = gbd.calc.gearbody.modes(body, waves, fmax)
%
%   body describes the section of a turned body that is symmetric about its middle plane:
%     seg     one row [r0 r1 h0 h1] per ring of the section, from the inside to the outside [mm]:
%             its radii and half its width at both (h0 = h1 but for a conical web)
%     teeth   the row of seg that holds the teeth, 0 for none
%     fill    the share of that row that is metal
%     slender height of a tooth over its thickness at the root [-]
%     E       [MPa], nu [-], rho [kg/m³]
%     web     [] for a gear without a web (gbd.calc.gearbody.section)
%     held    true: the innermost radius does not move (a hub on a stiff shaft); false: free
%   waves: the numbers of waves D (nodal diameters) to look at. D = 0 is the umbrella mode.
%   fmax: the highest frequency wanted [Hz].
%
%   M has a row per mode, sorted by frequency:
%     f       natural frequency at rest [Hz]
%     D       number of nodal diameters
%     axial   true: the points of the middle plane move along the axis, so the web bends;
%             false: they move in the plane of the gear
%     B       stiffening by rotation [-]: f² + B N², N in turns per second
%     g       share of the Coriolis force [-], see gbd.calc.gearbody.waveAt
%     push    movement where the teeth meet [1/sqrt(kg)], a row [radial, along the turning, along the axis]
%             on the middle plane and a row for its slope across the width [1/mm]
%     sa      stress amplitude (von Mises) at the points of K, for a movement of one unit of push
%     strain  how much the rim stretches along its inner edge for that movement, where a damping ring
%             would lie [-]; NaN without a web
%   The modal mass of a mode is 1 kg for the whole body, all around.
%
%   [M, K] = ...: K has the points where the stress is read, on the surface of the web, the rim and the
%   hub, the teeth left out: r, h [mm] their radius and half the width of the section there, and s0
%   [MPa·s²] the stresses (radial, hoop, axial, shear in the section) of a turning at one radian per second.
%
%   Method: finite elements for a solid of revolution. The section is meshed with elements of nine
%   nodes, the movement runs around the axis as cos and sin of D θ, so no thickness is too large for
%   it, unlike for a plate. The part above the middle plane stands for both. The teeth carry along
%   themselves only, not around the gear: a layer with the mass and the stiffness of its share of
%   metal. Their feet stiffen the rim by a thin layer on the root circle, its depth from the block of
%   one tooth (GearBodyTest). Rotation enters by the stress it causes and by the centrifugal force on the moved mass.
%   Tested by GearBodyTest against published plates and rings, and against the PDE Toolbox.

K = assembled(body);
n = size(K.X, 1);
M = struct('f', {}, 'D', {}, 'axial', {}, 'B', {}, 'g', {}, 'push', {}, 'sa', {}, 'strain', {});
[axis, r] = deal(K.X(:, 2) < 1e-9, K.X(:, 1));
hold0 = body.held & r < min(r) + 1e-9;
edge = find(abs(r - K.edge) < 1e-9);
[z, k] = sort(K.X(edge, 2));
edge = edge(k);
for D = reshape(waves, 1, [])
    Kd = K.K0 + D * K.K1 + D^2 * K.K2;
    Gd = K.G0 + D * K.G1 + D^2 * K.G2 - K.S;
    for axial = [true false]
        fixed = [hold0 | (axis & axial); hold0 | (axis & axial); hold0 | (axis & ~axial)];
        a = find(~fixed);
        [V, lam] = lowest(Kd(a, a), K.M(a, a), 8);
        for j = 1:numel(lam)
            f = sqrt(max(lam(j), 0)) / (2 * pi);
            if f < 1 || f > fmax                      % a free body moves as a whole at 0 Hz
                continue
            end
            v = zeros(3 * n, 1);
            v(a) = V(:, j) / sqrt(V(:, j)' * K.M(a, a) * V(:, j));
            turn = sqrt(2 * pi * (1 + (D == 0)));      % both halves, all around
            M(end + 1) = struct('f', f, 'D', D, 'axial', axial, 'B', v' * Gd * v, 'g', v' * K.C * v, ...
                'push', contact(v, edge, z, n) / turn, 'sa', stress(K, v, D) / turn, ...
                'strain', NaN); %#ok<AGROW>
            if K.groove > 0
                M(end).strain = abs(v(K.groove) + D * v(n + K.groove)) / (r(K.groove) * turn);
            end
        end
    end
end
[~, k] = sort([M.f]);
M = M(k);
K = struct('r', K.pr, 'h', K.ph, 's0', K.s0);
end

function p = contact(v, edge, z, n)
% The movement at the edge of the teeth: on the middle plane, and how it grows across the width.
V = [v(edge), v(n + edge), v(2 * n + edge)];
p = [V(1, :); (V(end, :) - V(1, :)) / (1000 * (z(end) - z(1)))];
end

function s = stress(K, v, D)
% The largest von Mises stress in one vibration at every point [MPa]. A wave that runs around brings the
% normal stresses and the shear along the turning a quarter of a vibration apart.
S = reshape((K.P0 + D * K.P1) * v, 6, []);
bend = sqrt(max(0, S(1, :).^2 + S(2, :).^2 + S(3, :).^2 - S(1, :) .* S(2, :) - S(2, :) .* S(3, :) - S(3, :) .* S(1, :) + 3 * S(4, :).^2));
s = 1e-6 * max(bend, sqrt(3) * hypot(S(5, :), S(6, :)));
end

function [V, lam] = lowest(K, M, count)
% The lowest modes. The shift keeps the matrix regular for a body that is free.
s = 1e-6 * sum(diag(K)) / sum(diag(M));
opts = struct('v0', ones(size(K, 1), 1), 'issym', true, 'isreal', true);
[V, L] = eigs((K + K') / 2 + s * M, (M + M') / 2, min(count, size(K, 1) - 2), 'smallestabs', ...
    'StartVector', opts.v0, 'SubspaceDimension', min(4 * count, size(K, 1)));
[lam, k] = sort(real(diag(L)) - s);
V = real(V(:, k));
end

function K = assembled(body)
% The matrices of the half section: stiffness and the effect of rotation as powers of the number of waves.
[X, T, seg] = meshed(body.seg / 1000);
n = size(X, 1);
[E, nu] = deal(body.E * 1e6, body.nu);
mu = E / (2 * (1 + nu));
la = E * nu / ((1 + nu) * (1 - 2 * nu));
solid = blkdiag(la + 2 * mu * eye(3), mu * eye(3));   % er, et, ez, grz, grt, gzt
bends = 1.2 * (1 + 0.577 * body.slender^2);           % a tooth leans like a short beam: shear and bending
tooth = diag([body.fill * E, 1e-4 * E, body.fill * E, body.fill * mu, body.fill * mu / bends, 1e-4 * E]);
z0 = zeros(3 * n);
[K.K0, K.K1, K.K2, K.G0, K.G1, K.G2, K.M, K.S, K.C] = deal(z0);
F = zeros(3 * n, 1);
p = sqrt(0.6) * [-1 0 1];
wp = [5 8 5] / 9;
[N1, d1] = line3(p);
O = zeros(1, 9);
P = struct('q', {}, 'w', {}, 'N', {}, 'r', {}, 'Nr', {}, 'Nz', {}, 'C', {});
for e = 1:size(T, 1)
    id = T(e, :);
    q = [id, n + id, 2 * n + id];
    [C, rho] = deal(solid, body.rho);
    if seg(e) == body.teeth
        [C, rho] = deal(tooth, body.rho * body.fill);
    end
    for i = 1:3
        for j = 1:3
            N = reshape(N1(:, i) * N1(:, j).', 1, 9);
            dN = [reshape(d1(:, i) * N1(:, j).', 1, 9); reshape(N1(:, i) * d1(:, j).', 1, 9)];
            J = dN * X(id, :);
            G = J \ dN;
            [Nr, Nz, r] = deal(G(1, :), G(2, :), N * X(id, 1));
            w = wp(i) * wp(j) * det(J) * r;
            Y = N / r;
            B0 = [Nr O O; Y O O; O O Nz; Nz O Nr; O Nr - Y O; O Nz O];
            B1 = [O O O; O Y O; O O O; O O O; -Y O O; O O -Y];
            K.K0(q, q) = K.K0(q, q) + w * (B0' * C * B0);
            K.K1(q, q) = K.K1(q, q) + w * (B0' * C * B1 + B1' * C * B0);
            K.K2(q, q) = K.K2(q, q) + w * (B1' * C * B1);
            m = rho * w * (N' * N);
            [ur, ut] = deal(id, n + id);
            K.M(q, q) = K.M(q, q) + blkdiag(m, m, m);
            K.S(ur, ur) = K.S(ur, ur) + m;
            K.S(ut, ut) = K.S(ut, ut) + m;
            K.C(ur, ut) = K.C(ur, ut) + m;
            K.C(ut, ur) = K.C(ut, ur) + m;
            F(ur) = F(ur) + rho * r * w * N';
            P(end + 1) = struct('q', q, 'w', w, 'N', N, 'r', r, 'Nr', Nr, 'Nz', Nz, 'C', C); %#ok<AGROW>
        end
    end
end
if body.teeth
    K = feet(K, body, X, T(seg == body.teeth, :), E, mu);
end
for name = {'K0', 'K1', 'K2', 'M', 'S', 'C'}
    K.(name{1}) = sparse(K.(name{1}));                % few of the numbers are not zero: a tenth of the time
end
K.X = X;
k = max(body.teeth, 1);
K.edge = body.seg(k, 1 + (body.teeth ~= 1)) / 1000;   % a ring has its teeth inside
K.groove = 0;
if ~isempty(body.web) && k > 2
    [~, K.groove] = min(abs(X(:, 1) - body.seg(k - 1, 1) / 1000) * 1e3 - X(:, 2));   % inner edge of the rim
end
hold0 = body.held & X(:, 1) < min(X(:, 1)) + 1e-9;
fixed = [hold0; true(n, 1); hold0 | X(:, 2) < 1e-9];
a = find(~fixed);
u = zeros(3 * n, 1);
u(a) = K.K0(a, a) \ F(a);                              % the static stretch of one radian per second
[K.P0, K.P1, K.pr, K.ph] = readings(X, T(seg ~= body.teeth, :), seg(seg ~= body.teeth), solid, body.seg);
s = reshape(K.P0 * u, 6, []);
K.s0 = 1e-6 * s(1:4, :);
for k = 1:numel(P)
    c = P(k);
    Y = c.N / c.r;
    B0 = [c.Nr O O; Y O O; O O c.Nz; c.Nz O c.Nr];
    s = c.C(1:4, 1:4) * (B0 * u(c.q));
    R = blkdiag(c.Nr, c.Nr, c.Nr);
    Z = blkdiag(c.Nz, c.Nz, c.Nz);
    A0 = [O -Y O; Y O O; O O O];
    A1 = [-Y O O; O Y O; O O -Y];
    K.G0(c.q, c.q) = K.G0(c.q, c.q) + c.w * (s(1) * (R' * R) + s(3) * (Z' * Z) + s(4) * (R' * Z + Z' * R) + s(2) * (A0' * A0));
    K.G1(c.q, c.q) = K.G1(c.q, c.q) + c.w * s(2) * (A0' * A1 + A1' * A0);
    K.G2(c.q, c.q) = K.G2(c.q, c.q) + c.w * s(2) * (A1' * A1);
end
[K.G0, K.G1, K.G2] = deal(sparse(K.G0), sparse(K.G1), sparse(K.G2));
end

function [P0, P1, pr, ph] = readings(X, T, seg, C, S)
% The stresses at points of every element as matrices on the movement: P0 + D P1, six rows per point.
% The points lie on the outer face and at both ends of an element, beside its corners: the stress of a
% sharp inner corner has no end, and the notch factor stands for the fillet that is there.
n = size(X, 1);
g = 1 / sqrt(3);
at = [-g 1; g 1; -1 -g; -1 g; 1 -g; 1 g];
O = zeros(1, 9);
m = size(T, 1) * size(at, 1);
[P0, P1] = deal(zeros(6 * m, 3 * n));
[pr, ph] = deal(zeros(1, m));
k = 0;
for e = 1:size(T, 1)
    id = T(e, :);
    q = [id, n + id, 2 * n + id];
    for i = 1:size(at, 1)
        [Na, da] = line3(at(i, 1));
        [Nb, db] = line3(at(i, 2));
        N = reshape(Na * Nb.', 1, 9);
        dN = [reshape(da * Nb.', 1, 9); reshape(Na * db.', 1, 9)];
        G = (dN * X(id, :)) \ dN;
        r = N * X(id, 1);
        Y = N / r;
        B0 = [G(1, :) O O; Y O O; O O G(2, :); G(2, :) O G(1, :); O G(1, :) - Y O; O G(2, :) O];
        B1 = [O O O; O Y O; O O O; O O O; -Y O O; O O -Y];
        k = k + 1;
        P0(6 * k - 5:6 * k, q) = C * B0;
        P1(6 * k - 5:6 * k, q) = C * B1;
        c = S(seg(e), :);
        pr(k) = 1000 * r;
        ph(k) = c(3) + (c(4) - c(3)) * (1000 * r - c(1)) / (c(2) - c(1));
    end
end
[P0, P1] = deal(sparse(P0), sparse(P1));
end

function K = feet(K, body, X, T, E, mu)
% The feet of the teeth stiffen the rim under them: a thin layer on the root circle. X, T: nodes and the
% elements of the row with the teeth. The depth that takes part is 0.071 of the thickness of a tooth
% squared over the pitch when the rim is stretched and 0.165 when it is sheared along the axis.
n = size(X, 1);
t = 1 + (body.teeth == 1);                            % a ring has its teeth inside
root = body.seg(body.teeth, t) / 1000;
foot = abs(diff(body.seg(body.teeth, 1:2))) / 1000 / body.slender * body.fill;
C = foot * diag([0.071 * E, 0.165 * mu]);
O = zeros(1, 3);
p = sqrt(0.6) * [-1 0 1];
[N1, d1] = line3(p);
wp = [5 8 5] / 9;
for e = 1:size(T, 1)
    id = T(e, [1 4 7] + 2 * (t - 1));                 % the side of the element nearer to the root
    if any(abs(X(id, 1) - root) > 1e-6)
        continue                                      % a further layer of the same teeth
    end
    q = [id, n + id, 2 * n + id];
    for i = 1:3
        half = d1(:, i).' * X(id, 2);
        [Y, Nz] = deal(N1(:, i).' / root, d1(:, i).' / half);
        B0 = [Y O O; O Nz O];
        B1 = [O Y O; O O -Y];
        w = wp(i) * half * root;
        K.K0(q, q) = K.K0(q, q) + w * (B0' * C * B0);
        K.K1(q, q) = K.K1(q, q) + w * (B0' * C * B1 + B1' * C * B0);
        K.K2(q, q) = K.K2(q, q) + w * (B1' * C * B1);
    end
end
end

function [N, d] = line3(s)
% The three functions of a line with nodes at -1, 0 and 1, and their slopes, a column per point.
N = [s .* (s - 1) / 2; 1 - s.^2; s .* (s + 1) / 2];
d = [s - 0.5; -2 * s; s + 0.5];
end

function [X, T, of] = meshed(S)
% Nodes [r z], elements (nine nodes, r first) and the row of S each belongs to. S in metres.
n = size(S, 1);
levels = cell(n, 1);
for i = 1:n
    levels{i} = min(S(i, 3:4));
end
for turn = 1:n                                        % a step beside a ring cuts it at the same height
    for i = 1:n
        for j = [i - 1, i + 1]
            if j >= 1 && j <= n && S(i, 3) == S(i, 4)
                at = S(j, 3 + (j < i));
                step = levels{j}(levels{j} < min(S(j, 3:4)) - 1e-9);
                if S(j, 3) ~= S(j, 4)
                    step = [];
                end
                add = [at, step];
                levels{i} = [levels{i}, add(add < S(i, 3) - 1e-9)];
            end
        end
        levels{i} = uniquetol(levels{i}, 1e-9, 'DataScale', 1);
    end
end
size0 = max(S(:, 2)) / 14;
X = zeros(0, 2);
T = zeros(0, 9);
of = zeros(0, 1);
for i = 1:n
    nr = max(1 + (S(i, 4) ~= S(i, 3)), min(8, round((S(i, 2) - S(i, 1)) / min(size0, 3 * min(S(i, 3:4))))));
    top = levels{i} / min(S(i, 3:4));                  % shares of the height of this ring
    low = [0, top(1:end - 1)];
    for k = 1:numel(top)
        nz = max(1, min(4, round((top(k) - low(k)) * S(i, 3) / size0)));
        for a = 1:nr
            for b = 1:nz
                [p, q] = ndgrid((a - 1 + [0 .5 1]) / nr, low(k) + (top(k) - low(k)) * (b - 1 + [0 .5 1]) / nz);
                h = S(i, 3) + (S(i, 4) - S(i, 3)) * p;
                Y = [S(i, 1) + (S(i, 2) - S(i, 1)) * p(:), h(:) .* q(:)];
                T(end + 1, :) = size(X, 1) + (1:9); %#ok<AGROW>
                X = [X; Y]; %#ok<AGROW>
                of(end + 1, 1) = i; %#ok<AGROW>
            end
        end
    end
end
[~, first, back] = uniquetol(X, 1e-8, 'ByRows', true, 'DataScale', 1);
X = X(first, :);
T = reshape(back(T), size(T));
end
