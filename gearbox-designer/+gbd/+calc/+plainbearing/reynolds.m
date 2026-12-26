function R = reynolds(eps, BD, grid)
%REYNOLDS The pressure film of a full (360°) journal bearing by finite differences.
%   R = gbd.calc.plainbearing.reynolds(eps, BD)
%   R = gbd.calc.plainbearing.reynolds(eps, BD, grid)
%
%   Solves the Reynolds equation of a rigid, aligned, circular cylindrical bearing of
%   relative eccentricity eps (0 < eps < 1) and relative width BD = B/D, with the
%   lubricant fed at the widest gap and the Reynolds cavitation condition (the
%   film ends where the pressure gradient vanishes, p >= 0), as ISO 7902-1:2026, 5.1
%   to 5.4 describes. In dimensionless form, with the pressure P = p psi²/(eta omega_h),
%   the film H = h/(D psi/2) = 1 + eps cos(phi), phi measured from the widest gap in
%   the direction of motion and Z = 2z/B:
%     d/dphi(H³ dP/dphi) + (D/B)² d/dZ(H³ dP/dZ) = 6 dH/dphi
%   on phi in [0, 2 pi] (grid(1) intervals) and Z in [0, 1] (grid(2) intervals over the
%   half width, symmetric about the mid-plane Z = 0), P = 0 at phi = 0 and 2 pi (the
%   feed line) and at Z = 1 (the rim). The equation is discretised conservatively, H³ at
%   the half nodes, and solved by red-black successive over-relaxation (factor 1.85)
%   with each update projected onto P >= 0, until the largest change of a sweep is
%   below 1e-9 of the largest pressure. grid is [Nphi M], by default [144 24].
%
%   R has the fields
%     So        Sommerfeld number, F psi²/(D B eta omega_h) = W/4 with W the film force
%               |(Wx, Wy)|, Wx and Wy the trapezoidal integrals of P cos(phi) and
%               P sin(phi) over the whole width (twice the half width)
%     beta_deg  attitude angle [°], atan2(|Wy|, |Wx|): from the line of centres to the
%               load line
%     fpsi      specific coefficient of friction f'/psi with the whole gap filled,
%               pi/(So sqrt(1 - eps²)) + (eps/2) sin(beta)
%     Q3        flow coefficient Q3* = (D/B) J/48 of the flow out of both rims from the
%               pressure build-up, J the integral round the rim of H³ (-dP/dZ) at Z = 1
%               (second-order one-sided difference); Q3 = D³ psi omega_h Q3*
%     P         the dimensionless pressure, (Nphi+1) x (M+1), rows phi, columns Z
%     phi       the nodes in phi [rad], 1 x (Nphi+1)
%     Z         the nodes in Z, 1 x (M+1)
%     iterations  the number of sweeps
%   The sources and the relations are those of ISO 7902-1:2026, 7.1 to 7.3 and
%   ISO 7902-2:2020, 4 (their characteristics, which the tests compare to).
%   Errors: gbd:plainbearing:reynolds for eps outside (0, 1), BD not positive or a grid
%   of fewer than 8 x 4 intervals (programming errors: the calculator never passes them).

if nargin < 3 || isempty(grid)
    grid = [144 24];
end
if ~(isscalar(eps) && isreal(eps) && eps > 0 && eps < 1) || ~(isscalar(BD) && isreal(BD) && BD > 0) ...
        || ~(numel(grid) == 2 && all(grid == round(grid)) && grid(1) >= 8 && grid(2) >= 4)
    error('gbd:plainbearing:reynolds', ...
        'reynolds: eps in (0, 1), BD > 0 and a grid [Nphi M] of at least [8 4] intervals.');
end
OMEGA = 1.85;      % over-relaxation factor (the app's numerics)
TOL = 1e-9;        % stop: largest change of a sweep below TOL times the largest pressure
MAXSWEEPS = 200000;

N = grid(1);
M = grid(2);
dphi = 2 * pi / N;
dZ = 1 / M;
phi = (0:N) * dphi;
Z = (0:M) * dZ;
H = @(x) 1 + eps * cos(x);

% coefficients of the interior nodes i = 2..N (phi), j = 1..M (Z): the equation
% aE (P_E - P) + aW (P_W - P) + aZ (P_N - 2 P + P_S) = rhs, P_S = P_N at Z = 0
i = (2:N).';
He = H(phi(i) + dphi / 2).';
Hw = H(phi(i) - dphi / 2).';
aE = He.^3 / dphi^2;
aW = Hw.^3 / dphi^2;
aZ = (1 / BD)^2 * H(phi(i)).'.^3 / dZ^2;
rhs = 6 * (He - Hw) / dphi;
aP = aE + aW + 2 * aZ;

% the interior nodes in the two colours, with their neighbours, as linear indices
rows = N + 1;
[I, J] = ndgrid(i, 1:M);
K = repmat((1:numel(i)).', 1, M);          % the row of the coefficients of each node
sweep = cell(1, 2);
for colour = 0:1
    on = mod(I + J, 2) == colour;
    ii = I(on);
    jj = J(on);
    k = K(on);
    south = jj - 1;
    south(jj == 1) = 2;                     % the mirror at the mid-plane
    sweep{colour + 1} = struct('at', sub2ind([rows, M + 1], ii, jj), ...
        'east', sub2ind([rows, M + 1], ii + 1, jj), 'west', sub2ind([rows, M + 1], ii - 1, jj), ...
        'north', sub2ind([rows, M + 1], ii, jj + 1), 'south', sub2ind([rows, M + 1], ii, south), ...
        'aE', aE(k), 'aW', aW(k), 'aZ', aZ(k), 'aP', aP(k), 'rhs', rhs(k));
end

% start from the short-bearing pressure, positive part
P = max(0, 3 * BD^2 * eps * sin(phi).' ./ H(phi).'.^3 * (1 - Z.^2));
P([1 end], :) = 0;
P(:, end) = 0;

iterations = 0;
while iterations < MAXSWEEPS
    iterations = iterations + 1;
    change = 0;
    for s = sweep
        c = s{1};
        old = P(c.at);
        gs = (c.aE .* P(c.east) + c.aW .* P(c.west) + c.aZ .* (P(c.north) + P(c.south)) - c.rhs) ./ c.aP;
        new = max(0, old + OMEGA * (gs - old));
        P(c.at) = new;
        change = max(change, max(abs(new - old)));
    end
    if change < TOL * max(P(:))
        break
    end
end

% the film force over the whole width: twice the integral over the half width
Wx = 2 * trapz(Z, trapz(phi, P .* cos(phi).', 1));
Wy = 2 * trapz(Z, trapz(phi, P .* sin(phi).', 1));
So = hypot(Wx, Wy) / 4;
beta = atan2(abs(Wy), abs(Wx));
fpsi = pi / (So * sqrt(1 - eps^2)) + eps / 2 * sin(beta);

% the flow out of the rims: -dP/dZ at Z = 1 by the second-order one-sided difference
dPdZ = -(3 * P(:, M + 1) - 4 * P(:, M) + P(:, M - 1)) / (2 * dZ);
J = trapz(phi, H(phi).'.^3 .* dPdZ);
Q3 = J / (48 * BD);

R = struct('So', So, 'beta_deg', beta * 180 / pi, 'fpsi', fpsi, 'Q3', Q3, 'P', P, ...
    'phi', phi, 'Z', Z, 'iterations', iterations);
end
