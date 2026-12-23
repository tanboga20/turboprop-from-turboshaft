function H = heatBalance(p)
%HEATBALANCE The operating state of a full journal bearing by the heat balance of
%   ISO 7902-1:2026.
%   H = gbd.calc.plainbearing.heatBalance(p) for the bearing p, a struct in SI units:
%     D, B        bore and width [m]
%     psi         mean relative clearance at 20 °C [–]
%     alphaB, alphaJ   coefficients of linear expansion of bearing and shaft [1/K]
%     F           bearing force [N]
%     omegaJ, omegaB, omegaF   angular velocities of shaft, bearing and load [rad/s]
%     feed        'force_feed' (the heat leaves with the oil) or 'convection' (the heat
%                 leaves through the housing)
%     T, eta      the viscosity table: temperatures [°C] (ascending, distinct) and
%                 dynamic viscosities [Pa·s] (positive), column vectors of two rows or more
%     rho         density of the oil [kg/m³] (the Reynolds number only)
%     rhoc        volume-specific heat of the oil [J/(m³ K)] (force feed)
%     Ten, pen, dL   inlet temperature [°C], feed pressure [Pa] and diameter of the feed
%                 hole opposite the load [m] (force feed)
%     A, kA, Tamb    heat-emitting area of the housing [m²], heat transfer coefficient
%                 [W/(m² K)] and ambient temperature [°C] (convection)
%
%   H has the fields T_eff T_ex T_B eta_eff psi_eff So eps beta_deg hmin fpsi f Pf Q3 Qp
%   Q Re Re_cr iterations converged extrapolated, in SI units and °C:
%     force feed  T_eff = (T_en + T_ex)/2, T_ex = T_en + P_f/(rho c_p Q) (ISO 7902-1:2026,
%                 (14), 7.4.3), T_B NaN
%     convection  T_eff = T_B, P_f = k_A A (T_B - T_amb) ((13)), T_ex, Qp and Q NaN
%     eta_eff     log-linear in the table at T_eff (ln eta linear in T, as ISO 7902-1:2026,
%                 Annex A, Example 1 reads its table); outside the table from its two end
%                 rows, and extrapolated is true
%     psi_eff     psi + (alphaB - alphaJ)(T_eff - 20) ((21), (23))
%     So          F psi_eff²/(D B eta_eff omega_h), omega_h = |omegaJ + omegaB - 2 omegaF|
%                 ((4), (17))
%     eps         from So by pchip on log(So) in gbd.calc.plainbearing.characteristics(B/D);
%                 below its first row So is taken proportional to eps (the light-load
%                 limit); above its last row (eps 0.98) eps is NaN
%     beta_deg, Q3* by pchip in eps in the same table
%     fpsi        f'/psi = pi/(So sqrt(1 - eps²)) + (eps/2) sin(beta), the whole gap filled
%     f, Pf       f = fpsi psi_eff, P_f = f F D omega_h/2 ((6), (8))
%     hmin        D psi_eff (1 - eps)/2 ((15))
%     Q3          D³ psi_eff omega_h Q3* ((9))
%     Qp          D³ psi_eff³ p_en/eta_eff Qp*, Qp* = pi (1 + eps)³/(48 ln(B/d_L) q_L),
%                 q_L = 1.204 + 0.368 (d_L/B) - 1.046 (d_L/B)² + 1.942 (d_L/B)³ ((10);
%                 ISO 7902-2:2020, (6): one hole opposite the load)
%     Q           Q3 + Qp ((12))
%     Re, Re_cr   rho U (D psi_eff/2)/eta_eff and 41.3 sqrt(1/psi_eff) ((3), evaluated as
%                 Example 1 of Annex A does), U = |omegaJ - omegaB| D/2 the sliding speed
%   The iteration (7.4.3) starts from a temperature rise of 20 K (T_ex = T_en + 20 K or
%   T_B = T_amb + 20 K) and moves the temperature half the way to the one the balance
%   gives (relaxation 0.5) until the two differ by less than 0.01 K, at most 200 steps;
%   iterations counts them and converged says whether it ended so. A step that leads to a
%   state without a film here (eps above the table or psi_eff not positive) is halved
%   until it does not. H is the state at the last temperature: when no film exists even
%   at the coolest state (the oil at T_en, the housing at T_amb) or no step finds one, it
%   is that state, with eps NaN (So beyond the table) or psi_eff <= 0, and converged
%   false.

RELAX = 0.5;       % relaxation of the temperature step (the app's assumption)
TOL = 0.01;        % K, end of the iteration (the app's assumption)
STEPS = 200;       % at most (the app's assumption)
RISE = 20;         % K, the starting temperature rise of ISO 7902-1:2026, 7.4.3
HALVINGS = 40;     % halvings of a step that leaves the film

force = strcmp(p.feed, 'force_feed');
K = gbd.calc.plainbearing.characteristics(p.B / p.D);
% the interpolants of the table, built once for every state of the film: the advice on the
% Reynolds number asks for about a hundred balances
K.epsOf = pchip(log(K.So), K.eps);
K.betaOf = pchip(K.eps, K.beta_deg);
K.Q3of = pchip(K.eps, K.Q3);
if force
    cool = p.Ten;
else
    cool = p.Tamb;
end
T = cool + RISE;
s = film(p, K, T, force);
iterations = 0;
converged = false;
if ~s.ok
    % the starting state has no film: the coolest state, then halfway back to it
    c = film(p, K, cool, force);
    if ~c.ok
        H = result(c, 0, false);
        return
    end
    for k = 1:HALVINGS
        T = (T + cool) / 2;
        s = film(p, K, T, force);
        if s.ok
            break
        end
    end
    if ~s.ok
        T = cool;
        s = c;
    end
end
while iterations < STEPS
    if abs(s.Tnext - T) < TOL
        converged = true;
        break
    end
    iterations = iterations + 1;
    step = RELAX * (s.Tnext - T);
    first = [];
    for k = 1:HALVINGS
        n = film(p, K, T + step, force);
        if isempty(first)
            first = n;
        end
        if n.ok
            break
        end
        step = step / 2;
    end
    if ~n.ok
        % the balance lies where the film leaves the table
        H = result(first, iterations, false);
        return
    end
    T = T + step;
    s = n;
end
H = result(s, iterations, converged);
end

function s = film(p, K, T, force)
% The state of the film at the iterated temperature T (T_ex for force feed, T_B for
% convection): its fields, ok (a film exists) and Tnext (the temperature the heat
% balance gives).
if force
    Teff = (p.Ten + T) / 2;
else
    Teff = T;
end
lnEta = interp1(p.T, log(p.eta), Teff, 'linear', 'extrap');
eta = exp(lnEta);
psi = p.psi + (p.alphaB - p.alphaJ) * (Teff - 20);
wh = abs(p.omegaJ + p.omegaB - 2 * p.omegaF);
So = p.F * psi^2 / (p.D * p.B * eta * wh);
s = struct('T_eff', Teff, 'T_ex', NaN, 'T_B', NaN, 'eta_eff', eta, 'psi_eff', psi, 'So', So, ...
    'eps', NaN, 'beta_deg', NaN, 'hmin', NaN, 'fpsi', NaN, 'f', NaN, 'Pf', NaN, 'Q3', NaN, ...
    'Qp', NaN, 'Q', NaN, 'Re', NaN, 'Re_cr', NaN, ...
    'extrapolated', Teff < p.T(1) || Teff > p.T(end), 'ok', false, 'Tnext', NaN);
if force
    s.T_ex = T;
else
    s.T_B = T;
end
if ~(psi > 0) || ~(So <= K.So(end)) || ~isfinite(So)
    return
end
if So >= K.So(1)
    e = ppval(K.epsOf, log(So));
else
    e = K.eps(1) * So / K.So(1);
end
beta = ppval(K.betaOf, e);
Q3s = ppval(K.Q3of, e);
s.eps = e;
s.beta_deg = beta;
s.hmin = p.D * psi * (1 - e) / 2;
s.fpsi = pi / (So * sqrt(1 - e^2)) + e / 2 * sind(beta);
s.f = s.fpsi * psi;
s.Pf = s.f * p.F * p.D * wh / 2;
s.Q3 = p.D^3 * psi * wh * Q3s;
U = abs(p.omegaJ - p.omegaB) * p.D / 2;
s.Re = p.rho * U * (p.D * psi / 2) / eta;
s.Re_cr = 41.3 * sqrt(1 / psi);
if force
    r = p.dL / p.B;
    qL = 1.204 + 0.368 * r - 1.046 * r^2 + 1.942 * r^3;
    s.Qp = p.D^3 * psi^3 * p.pen / eta * pi * (1 + e)^3 / (48 * log(p.B / p.dL) * qL);
    s.Q = s.Q3 + s.Qp;
    s.Tnext = p.Ten + s.Pf / (p.rhoc * s.Q);
else
    s.Tnext = p.Tamb + s.Pf / (p.kA * p.A);
end
s.ok = true;
end

function H = result(s, iterations, converged)
% The state s as the output of heatBalance.
H = struct('T_eff', s.T_eff, 'T_ex', s.T_ex, 'T_B', s.T_B, 'eta_eff', s.eta_eff, ...
    'psi_eff', s.psi_eff, 'So', s.So, 'eps', s.eps, 'beta_deg', s.beta_deg, 'hmin', s.hmin, ...
    'fpsi', s.fpsi, 'f', s.f, 'Pf', s.Pf, 'Q3', s.Q3, 'Qp', s.Qp, 'Q', s.Q, 'Re', s.Re, ...
    'Re_cr', s.Re_cr, 'iterations', iterations, 'converged', converged, ...
    'extrapolated', s.extrapolated);
end
