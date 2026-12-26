function r = micropitting(m, q, c)
%MICROPITTING The oil film between the teeth against the one below which micropitting begins.
%   r = gbd.calc.film.micropitting(m, q)
%   r = gbd.calc.film.micropitting(m, q, c)
%     m    the mesh, as gbd.calc.film.isoPath takes it, and Ra, the mean arithmetic roughness of
%          its flanks [µm]
%     q    a struct with oil, its id (gbd.calc.shared.oil) or a struct with nu40, nu100 [mm²/s],
%          rho15 [kg/m³], alpha_rho, cp and alpha38, its pressure-viscosity coefficient at 38 °C
%          [1/GPa]; T_oil, the temperature of the oil [°C]; class, what the oil reached in the
%          micropitting test: 'low', 'medium' or 'high'; and, optional, T_M, the temperature
%          of the teeth before they meet [°C], when it is known
%     c    gbd.calc.film.path(m), to save the time
%   r has the fields
%     ok       false when the document does not cover the pair; why then names the cause: that
%              of gbd.calc.film.isoPath, 'speed' (it does not turn) or 'angle' (a pressure or
%              helix angle above 25°)
%     lam, h   the smallest specific film thickness and its film [µm]; k its point of P.name, P
%              is gbd.calc.film.isoPath
%     limit    the permissible one, NaN with whyLimit 'cold' for an oil below 60 °C
%     path     the specific film at every place of P.s, NaN where no load acts
%     mu, T_M  mean friction coefficient; temperature of the teeth [°C]
%     flash    the rise in the contact there [K]
%     nu       viscosity grade the limit is taken for
%   Relations (ISO/TS 6336-22:2018, method B; rho in mm, Er and p in N/mm²):
%     h = 1600 rho G^0.6 U^0.7 W^-0.13 S^0.22, lambda = h/Ra                     (2), (4)
%     G = 1e6 alpha_M Er, U = eta_M (v1 + v2)/(2000 Er rho), W = 2 pi p²/Er²  (5), (12), (22)
%     S = alpha_B eta_B/(alpha_M eta_M), at T_M and at T_M + T_fl                    (27), (78)
%     T_fl from the load, the sliding and mu (79); T_M = T_oil + 7400 (P mu H_v/(a b))^0.72
%     X_S/(1.2 X_Ca) (83), X_S = 1.2 for oil jets, X_Ca from (99) with tip relief, else 1
%     mu = 0.045 (K F_bt K_Bgamma/(b v_C rho_C))^0.2 (1000 eta_oil)^-0.05 X_R X_L      (85)
%     alpha(T) = alpha38 (1 + 516 (1/(T + 273) - 1/311))                                 (8)
%   Limit: Annex B, straight lines between its curves at 60, 90 and 120 °C. Above 120 °C that
%   of 120 °C holds, and an oil thinner than ISO VG 32, the thinnest of the document, gets the
%   limit of VG 32: both are on the safe side. The class 'low' is the document's own
%   choice for an oil without a test. The curves were found with mineral oils.
%   Assumptions of the app: X_L = 1, the value for mineral oil, as the document has none for the
%   esters of the aircraft oils; all load factors act on mu and p.

if nargin < 3
    c = gbd.calc.film.path(m);
end
P = gbd.calc.film.isoPath(m, c);
r = struct('ok', false, 'why', P.why, 'whyLimit', '', 'lam', NaN, 'h', NaN, 'k', NaN, 'limit', NaN, 'path', [], ...
    'mu', NaN, 'T_M', NaN, 'flash', NaN, 'p', NaN, 'nu', NaN, 'P', P);
if ~P.ok
    return
elseif m.n1 == 0 || m.T1 == 0
    r.why = 'speed';
    return
elseif m.alpha_n > 25 || abs(m.beta) > 25
    r.why = 'angle';
    return
end
G = c.G;
eta = @(T) gbd.calc.shared.oil(q.oil, T).eta / 1000;    % N·s/m²
if isstruct(q.oil)
    [a38, nu40] = deal(q.oil.alpha38, q.oil.nu40);
else
    L = gbd.calc.shared.oil();
    nu40 = L.nu40(strcmp(L.id, q.oil));
    a38 = gbd.calc.film.pressureViscosity(38);
end
alpha = @(T) a38 * 1e-3 * (1 + 516 * (1 ./ (T + 273) - 1 / 311)); % mm²/N, as 1e6 alpha [m²/N]

% ---------------------------------------------------------------- friction and temperature
vC = P.v1(4) + P.v2(4);
eg = min(3.5, max(2, G.eps_alpha + G.eps_beta));
KB = 1 + 0.2 * sqrt((eg - 2) * (5 - eg));
r.mu = 0.045 * (P.K * P.Fbt * KB / (m.b * vC * P.rho(4)))^0.2 * (1000 * eta(q.T_oil))^-0.05 ...
    * 2.2 * (m.Ra / P.rho(4))^0.25;
e2 = P.s(4) * G.eps_alpha;                  % the shares before and after the pitch point
e1 = G.eps_alpha - e2;
Hv = (e1^2 + e2^2 + 1 - G.eps_alpha) * (1 / m.z1 + 1 / m.z2) * pi / cos(G.beta_b);
kW = 2 * pi * abs(m.n1) / 60 * abs(m.T1) / 1000;
XCa = 1;
if m.relief
    e = max(e1, e2);
    XCa = 1 + 0.24 * e + 0.71 * e^2;
end
r.T_M = q.T_oil + 7400 * (kW * r.mu * Hv / (G.aw * m.b))^0.72 * 1.2 / (1.2 * XCa);
if isfield(q, 'T_M') && ~isempty(q.T_M)
    r.T_M = q.T_M;
end
BM = sqrt(45 * 440 * 7800);                 % steel, Table 3
flash = sqrt(pi) / 2 * r.mu * P.p * 1e6 .* abs(P.v1 - P.v2) ./ (BM * (sqrt(P.v1) + sqrt(P.v2))) ...
    .* sqrt(8 * P.rho .* P.p / (1000 * P.Er));

% ---------------------------------------------------------------- the film
T = r.T_M + [0, flash];
visc = eta(T) .* alpha(T);
etaM = eta(r.T_M);
U = etaM * (P.v1 + P.v2) ./ (2000 * P.Er * P.rho);
W = 2 * pi * P.p.^2 / P.Er^2;
h = 1600 * P.rho .* (alpha(r.T_M) * P.Er)^0.6 .* U.^0.7 .* W.^-0.13 .* (visc(2:end) / visc(1)).^0.22;
h(P.p <= 0) = NaN;
r.path = h / m.Ra;
[r.lam, r.k] = min(r.path(1:7));
r.h = h(r.k);
r.flash = flash(r.k);
r.p = P.p(r.k);
r.ok = isfinite(r.lam);
if ~r.ok
    r.why = 'path';
end
[r.limit, r.nu, r.whyLimit] = limitOf(q, nu40);
end

function [lim, nu, why] = limitOf(q, nu40)
% The permissible film of Annex B for the class and the temperature of the oil.
why = '';
nu = max(32, nu40);
C = struct('low', [0.0279, 0.6303; 0.0215, 0.5393; 0.0174, 0.4695], ...
    'medium', [0.0185, 0.5747; 0.0149, 0.4929; 0.0123, 0.4348], ...
    'high', [0.0138, 0.5413; 0.0113, 0.4694; 0.0093, 0.4199]);
f = C.(q.class);
lim = interp1([60, 90, 120], (f(:, 1) .* nu.^f(:, 2)).', min(q.T_oil, 120));
if q.T_oil < 60
    [lim, why] = deal(NaN, 'cold');
end
end
