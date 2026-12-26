function [n_fwd, n_bwd, w] = whirl(s, n)
%WHIRL The critical speeds of a hollow shaft with discs that tilt: forward and backward whirl.
%   [n_fwd, n_bwd] = gbd.calc.shaft.whirl(s) gives the lowest speeds [rpm] at which the shaft
%   whirls once per turn: n_fwd in the direction it turns in, n_bwd against it. NaN when there
%   is none.
%   [n_fwd, n_bwd, w] = gbd.calc.shaft.whirl(s, n) also gives the whirl speeds w [rpm] of the
%   shaft turning at n [rpm], in ascending order of their size: a forward one is positive, a
%   backward one negative.
%
%   s has the fields
%     x         the two ends of the shaft [mm]
%     d_o, d_i  its outer and inner diameter [mm], the same over the whole length
%     E, nu, rho  modulus [MPa], Poisson's ratio, density [kg/mm³]
%     discs     Mx4: place [mm], mass [kg], moment of inertia about a diameter and about the
%               axis [kg·m²]
%     supports  Nx2: place [mm], stiffness [N/m], the same in every direction; Inf is rigid.
%               At least two
%
%   The shaft is a chain of beam elements of at most 25 mm, with shear and with the mass and the
%   tilting inertia of the shaft itself (Timoshenko; shear coefficient of a hollow round section
%   after Cowper). With supports alike in every direction a whirl is a circle and one plane is
%   enough. With M the masses, K the stiffness and G the polar inertias on the tilts, a whirl
%   at w of a shaft that turns at W follows
%       (K + w W G - w² M) q = 0
%   The critical speeds are those with w = W, (M - G) q = 1/W² K q, and with w = -W,
%   (M + G) q = 1/W² K q. A forward whirl stiffens a shaft whose disc has a larger polar than
%   diametral inertia, a backward one softens it.
%   Checked against the published results of ROSS (Timbó et al., Journal of Open Source Software
%   5(48), 2020, 2120) and against the closed form of a massless shaft (tests/ShaftWhirlTest).

H = 25;                                              % mm, longest element
points = unique([s.x(:); s.discs(:, 1); s.supports(:, 1)]);
X = points(1);
for j = 2:numel(points)
    k = ceil((points(j) - points(j - 1)) / H);
    X = [X; points(j - 1) + (points(j) - points(j - 1)) * (1:k)' / k]; %#ok<AGROW>
end
N = numel(X);
[K, M, G] = deal(zeros(2 * N));                      % per node: deflection [m], tilt [rad]
D = s.d_o / 1e3;
d = s.d_i / 1e3;
A = pi / 4 * (D^2 - d^2);
EI = s.E * 1e6 * pi / 64 * (D^4 - d^4);
rho = s.rho * 1e9;
m = d / D;
kappa = 6 * (1 + s.nu) * (1 + m^2)^2 / ((7 + 6 * s.nu) * (1 + m^2)^2 + (20 + 12 * s.nu) * m^2);
GA = kappa * s.E * 1e6 / (2 * (1 + s.nu)) * A;
for j = 1:N - 1
    l = (X(j + 1) - X(j)) / 1e3;
    p = 12 * EI / (GA * l^2);                        % the share of the shear
    i = 2 * j - 1:2 * j + 2;
    K(i, i) = K(i, i) + EI / ((1 + p) * l^3) * [ ...
        12,     6 * l,            -12,    6 * l
        6 * l,  (4 + p) * l^2,    -6 * l, (2 - p) * l^2
        -12,    -6 * l,           12,     -6 * l
        6 * l,  (2 - p) * l^2,    -6 * l, (4 + p) * l^2];
    a1 = 13 / 35 + 7 * p / 10 + p^2 / 3;
    a2 = (11 / 210 + 11 * p / 120 + p^2 / 24) * l;
    a3 = 9 / 70 + 3 * p / 10 + p^2 / 6;
    a4 = (13 / 420 + 3 * p / 40 + p^2 / 24) * l;
    a5 = (1 / 105 + p / 60 + p^2 / 120) * l^2;
    a6 = (1 / 140 + p / 60 + p^2 / 120) * l^2;
    b1 = 6 / 5;
    b2 = (1 / 10 - p / 2) * l;
    b3 = (2 / 15 + p / 6 + p^2 / 3) * l^2;
    b4 = (1 / 30 + p / 6 - p^2 / 6) * l^2;
    tilt = rho * pi / 64 * (D^4 - d^4) / ((1 + p)^2 * l) * ...
        [b1, b2, -b1, b2; b2, b3, -b2, -b4; -b1, -b2, b1, -b2; b2, -b4, -b2, b3];
    M(i, i) = M(i, i) + tilt + rho * A * l / (1 + p)^2 * ...
        [a1, a2, a3, -a4; a2, a5, a4, -a6; a3, a4, a1, -a2; -a4, -a6, -a2, a5];
    G(i, i) = G(i, i) + 2 * tilt;                    % a round section: polar = 2 x diametral
end
for q = s.discs'
    j = 2 * node(X, q(1));
    M(j - 1, j - 1) = M(j - 1, j - 1) + q(2);
    M(j, j) = M(j, j) + q(3);
    G(j, j) = G(j, j) + q(4);
end
free = true(1, 2 * N);
for q = s.supports'
    j = 2 * node(X, q(1)) - 1;
    if isinf(q(2))
        free(j) = false;
    else
        K(j, j) = K(j, j) + q(2);
    end
end
[K, M, G] = deal(K(free, free), M(free, free), G(free, free));
n_fwd = lowest(M - G, K);
n_bwd = lowest(M + G, K);
if nargout > 2
    W = n * pi / 30;
    k = size(K, 1);
    e = eig([zeros(k), eye(k); M \ K, W * (M \ G)]);
    [~, i] = sort(abs(e));
    w = real(e(i)) * 30 / pi;
end
end

function n = lowest(B, K)
% The lowest speed [rpm] with B q = 1/W² K q.
mu = max(eig((B + B') / 2, (K + K') / 2));
n = NaN;
if mu > 0
    n = 30 / pi / sqrt(mu);
end
end

function j = node(X, x)
[~, j] = min(abs(X - x));
end
