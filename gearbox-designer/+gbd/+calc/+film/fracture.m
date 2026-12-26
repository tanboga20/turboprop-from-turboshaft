function r = fracture(m, h, c)
%FRACTURE The risk that a tooth breaks from below its hardened layer (tooth flank fracture).
%   r = gbd.calc.film.fracture(m, h)
%   r = gbd.calc.film.fracture(m, h, c)
%     m    the mesh, as gbd.calc.film.isoPath takes it
%     h    the hardened layer: process ('carburized' or another), CHD [mm], the depth at which
%          the hardness is 550 HV, HV_surface and HV_core
%     c    gbd.calc.film.path(m), to save the time
%   r has the fields
%     ok       false when the document does not cover the pair; why then names the cause: that
%              of gbd.calc.film.isoPath, or 'process', 'hardness' (the three values make no
%              hardened layer), 'depth' (outside 0.3 to 4.5 mm), 'radius' (the radius at the
%              decisive point outside 5 to 150 mm) or 'stress' (there above 3000 N/mm²)
%     A        the greatest material exposure A_FF,max; limit is 0.8
%     y, k     its depth [mm] and its point of P.name; P is gbd.calc.film.isoPath
%     p, rho   Hertzian stress and radius there
%     tau, per local equivalent and permissible shear stress there [N/mm²]
%     points   the greatest exposure at each of the seven points
%     outside  the points whose radius lies outside the range of the document
%     curve    at the decisive point, over the depth: y, HV, tau, per and A
%   Relations (ISO/TS 6336-4:2019, method B; stresses in N/mm², lengths in mm):
%     A = tau_eff/tau_per + 0.04, below the half width b_H = 4 rho p/E_r          (3), (4)
%     tau_eff = tau_L - tau_L,RS - tau_RS, not below 0                           (6)
%     tau_L   from the load (7), tau_RS = sqrt(2/15)|sigma_RS| (61), tau_L,RS the effect of
%             the residual stresses on the load's part (65) to (70)
%     sigma_RS = -1.25 (HV - HV_core), from 300 HV above the core 0.2857 (HV - HV_core) - 460
%                                                                               (63), (64)
%     tau_per = 0.4 K_material HV                                             (71) to (74)
%   The hardness over the depth is that of method C2 (80) to (93), which has 550 HV at CHD; the
%   place of the greatest hardness is taken as the surface. The strength of the core R_m is
%   800 N/mm² at 250 HV and 900 at 280 HV (ISO 18265:2013, Table A.1).
%   Limit: teeth broke in tests at a constant torque from 0.8 on. The document has no
%   permissible value and does not take the calculation as a proof for a certificate (5.2 and
%   clause 1).

if nargin < 3
    c = gbd.calc.film.path(m);
end
P = gbd.calc.film.isoPath(m, c);
r = struct('ok', false, 'why', P.why, 'A', NaN, 'limit', gbd.audit.limit('flank_fracture', 'N'), 'y', NaN, 'k', NaN, 'p', NaN, 'rho', NaN, 'tau', NaN, ...
    'per', NaN, 'points', nan(1, 7), 'outside', false(1, 7), 'curve', [], 'P', P);
[s, core, CHD] = deal(h.HV_surface, h.HV_core, h.CHD);
if ~P.ok
    return
elseif ~strcmp(h.process, 'carburized')
    r.why = 'process';
elseif isempty(CHD) || ~(s > 550 && core < 550 && core > 0 && CHD > 0)
    r.why = 'hardness';
elseif CHD < 0.3 || CHD > 4.5
    r.why = 'depth';
end
if ~isempty(r.why)
    return
end
r.outside = P.rho(1:7) < 5 | P.rho(1:7) > 150;

% ---------------------------------------------------------------- the material over the depth
p = P.p(1:7).';
rho = P.rho(1:7).';
bH = 4 * rho .* p / P.Er;
deepest = min(max(4 * CHD, 3 * max(bH)), toothDepth(c.G, P));
y = unique([linspace(0, deepest, 401), bH(bH < deepest).']);     % the stress is often greatest at the half width
HV = hardness(y, s, core, CHD);
over = HV - core;
sigma = -1.25 * over;
high = over > 300;
sigma(high) = 0.2857 * over(high) - 460;
top = max(abs(sigma));
per = 0.4 * material(c.G, P, core) * HV;

% ---------------------------------------------------------------- the load at every point
x = y ./ max(bH, eps);
tL = p .* (0.149 + x - x.^2 ./ sqrt(1 + x.^2)) ./ (0.4 * x + 1.54);
Kp = -1.98 * tanh(-0.07 * (p / top).^2.385) - 0.98;
Kc = 11.25 * exp(-5.151 * CHD) + 0.115 * exp(-1.834 * CHD);
K1 = (1 - Kp) .* tanh(Kc * y.^4.58) + Kp;
K2 = (1 - tanh(0.1 * (rho - 10))) * CHD^2 / 16 .* y .* (top / 10 * tanh(-2 * (p / 100 - 200) / 100) + top / 10);
tau = tL - (K1 .* abs(sigma) / 100 * 32 .* tanh(9 * y.^1.1) - K2) - sqrt(2 / 15) * abs(sigma);
tau = max(0, tau);
A = tau ./ per + 0.04;
A(y < bH | p == 0) = NaN;
r.points = max(A, [], 2).';
[r.A, r.k] = max(r.points);
if ~isfinite(r.A)
    r.why = 'path';
    return
end
[~, j] = max(A(r.k, :));
[r.y, r.p, r.rho, r.tau, r.per] = deal(y(j), p(r.k), rho(r.k), tau(r.k, j), per(j));
r.curve = struct('y', y, 'HV', HV, 'tau', tau(r.k, :), 'per', per, 'A', A(r.k, :));
if r.outside(r.k)
    r.why = 'radius';
elseif r.p > 3000
    r.why = 'stress';
end
r.ok = isempty(r.why);
end

function HV = hardness(y, s, core, CHD)
% The hardness over the depth: a parabola from the surface to 550 HV at CHD, another from
% there to the core.
a = (550 - s) / CHD^2;
slope = 2 * a * CHD;
deep = CHD + 2 * (core - 550) / slope;      % where the core begins, the solution of (90)
HV = s + a * y.^2;
in = y >= CHD;
HV(in) = 550 + slope * (y(in) - CHD) - slope * (y(in) - CHD).^2 / (2 * (deep - CHD));
HV(y >= deep) = core;
end

function K = material(G, P, core)
% The material factor for the thicker of the two teeth between B and D.
st = min(40, max(10, max(thickness(G, P))));
Rm = 800 + (min(max(core, 250), 280) - 250) / 30 * 100;
K = 0.70 + (40 - st) * 0.01;
high = 0.90 + (40 - st) * 0.0077;
K = K + (high - K) * (Rm - 800) / 100;
end

function t = thickness(G, P)
% The transverse tooth thickness of both gears where the middle between B and D meets them [mm].
s = (P.s(3) + P.s(5)) / 2;
N = G.aw * sin(G.alpha_wt);
r1 = sqrt(G.da1^2 - G.db1^2) / 2 - (1 - s) * G.eps_alpha * pi * G.mt * cos(G.alpha_t);
d = 2 * sqrt([r1, N - r1].^2 + [G.db1, G.db2].^2 / 4);
inv = @(a) tan(a) - a;
at = G.alpha_t;
x = [G.x1, G.x2];
s0 = G.mt * (pi / 2 + 2 * x * tan(G.alpha_t) * cos(G.beta));
t = d .* (s0 ./ [G.d1, G.d2] + inv(at) - inv(acos([G.db1, G.db2] ./ d)));
t = d .* sin(t ./ d);                       % the chord
end

function y = toothDepth(G, P)
% Half the thickness of the thinner tooth: deeper there is none.
y = min(thickness(G, P)) / 2;
end
