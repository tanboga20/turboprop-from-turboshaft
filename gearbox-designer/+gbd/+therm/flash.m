function f = flash(p, T1, n1, Ra, eta)
%FLASH The flash temperature of a gear mesh: how much the contact is hotter than the teeth.
%   f = gbd.therm.flash(p, T1, n1, Ra, eta)
%     p     the pair: z1, z2, mn, alpha_n, beta, b, x1, x2, internal, and da1, da2 ([] for
%           those of the standard tooth), as gbd.calc.gearpair.geometry takes them; K, the
%           factor on the load (application, sharing between the planets, dynamic and over the
%           width together); relief, true for teeth with tip relief;
%           driver, 1 or 2, the gear that drives, 1 when left out
%     T1    torque on gear 1 of one mesh [N·m]
%     n1    its speed [rpm], in a planetary stage relative to the carrier
%     Ra    mean arithmetic roughness of the flanks [µm]
%     eta   dynamic viscosity of the oil [mPa·s]
%   f has the fields
%     T     the highest flash temperature on the path of contact with a thin oil film [K]; 0
%           without load or speed, NaN where the pair has no path of contact
%     T_film   the same with a full oil film, whose friction is lower
%     at    its place on that path, 0 where the contact begins, 1 where it ends
%     s, path   places from 0 to 1 and the flash temperature at each
%     mu, mu_film   coefficients of friction of the two [-]
%     w     load on a millimetre of the contact line [N/mm]
%     v_slide   the largest sliding speed [m/s]
%   Relation (Blok, as AGMA 2001-B88, Appendix A, writes it):
%     T_f = 0.8 mu X w |sqrt(v1) - sqrt(v2)| / (B sqrt(b_H)),  b_H = sqrt(8 X w rho/(pi E_r))
%   with the rolling speeds v1 and v2 of the flanks, the radius of curvature rho, the half
%   width b_H of the contact band, E_r = E/(1 - nu²) and B = 13.6 N/(mm s^0.5 K) for steel.
%     mu = 0.06 * 50/(50 - S), S the rms roughness in microinches (1.11 Ra), the factor at most
%     3. It is meant for thin oil films and gives too much for a full one.
%     mu_film is that of the mesh losses, 0.048 ((F_bt/b)/(v_sum rho))^0.2 eta^-0.05 Ra^0.25 at
%     the pitch point (gbd.calc.efficiency.meshLoss), at most mu. T goes with mu.
%     X  the share of the load one pair of teeth carries: 1 where it is alone. With tip relief
%     it grows from 0 to 6/7 and falls from 1 to 1/7 where two pairs share the load, with gear
%     1 driving, and the other way round with gear 2; without, from 1/3 to 2/3 and back.
%   Helical teeth without relief and with an overlap ratio of 1 or more carry the load along
%   eps_alpha b on average, with X = 1; between spur and that the two loads are mixed by the
%   overlap ratio. With relief their load follows X as that of spur teeth does. Both are
%   assumptions of the app. E = 206 GPa and nu = 0.3.
%   Sources: R. Errichello, Lubrication of Gears, Part 1, Gear Technology, May/June 1991 (the
%   relation, mu, X in Fig. 4); C. H. Wink, Gear Technology, November/December 2012 (B in SI units).

f = struct('T', NaN, 'T_film', NaN, 'at', NaN, 's', [], 'path', [], 'mu', NaN, 'mu_film', NaN, 'w', NaN, 'v_slide', NaN);
q = struct('z1', p.z1, 'z2', p.z2, 'mn', p.mn, 'alpha_n', p.alpha_n, 'beta', p.beta, 'b', p.b, 'x1', p.x1, ...
    'x2', p.x2, 'internal', logical(p.internal), 'haP', 1, 'hfP', 1.25, 'rhofP', 0.38, 'aw', [], ...
    'da1', p.da1, 'da2', p.da2);
G = gbd.calc.gearpair.geometry(q);
N = G.aw * sin(G.alpha_wt);
reach = @(da, db) sqrt(max(da^2 - db^2, 0)) / 2;
sgn = 1 - 2 * q.internal;
first = sgn * (N - reach(G.da2, G.db2));    % radius of curvature of gear 1 where the contact begins
last = reach(G.da1, G.db1);
if ~(isfinite(N) && last > first && G.eps_alpha > 0)
    return
end
s = linspace(0, 1, 201);
r1 = first + s * (last - first);
r2 = N - r1;
if q.internal
    r2 = N + r1;
end
ok = r1 > 1e-6 & r2 > 1e-6;
r1(~ok) = NaN;
w1 = abs(n1) * pi / 30;
v1 = w1 * r1 / 1000;
v2 = w1 * p.z1 / p.z2 * r2 / 1000;

% the share of the load of one pair of spur teeth
pb = pi * G.mt * cos(G.alpha_t) / (last - first);   % base pitch as a share of the path
X = ones(size(s));
ends = [1 / 3, 2 / 3, 2 / 3, 1 / 3];
lap = min(abs(G.eps_beta), 1);
if p.relief
    ends = [0, 6 / 7, 1, 1 / 7];
    if isfield(p, 'driver') && p.driver == 2
        ends = fliplr(ends);
    end
    lap = 0;
end
in = s < 1 - pb;                            % another pair is still in contact
X(in) = ends(1) + s(in) / (1 - pb) * (ends(2) - ends(1));
out = s > pb;                               % the next pair has joined
X(out) = min(X(out), ends(3) + (s(out) - pb) / (1 - pb) * (ends(4) - ends(3)));
F_bt = 2000 * abs(T1) / G.db1 * p.K;
w = F_bt / p.b * ((1 - lap) * X + lap / max(G.eps_alpha, 1));

S = 1.11 * Ra / 0.0254;                     % rms in microinches
f.mu = 0.06 * min(3, 50 / max(50 - S, eps));
E_r = 206000 / (1 - 0.3^2);
rho = r1 .* r2 ./ (r2 + sgn * r1) / cos(G.beta_b);
b_H = sqrt(8 * w .* rho / (pi * E_r));
f.path = zeros(size(s));
if T1 ~= 0 && n1 ~= 0
    f.path = 0.8 * sqrt(1000) * f.mu * w .* abs(sqrt(v1) - sqrt(v2)) ./ (13.6 * sqrt(b_H));
end
f.s = s;
f.path(isnan(f.path)) = 0;
[f.T, k] = max(f.path);
r1 = G.db1 / 2 * tan(G.alpha_wt);           % at the pitch point, for the film
r2 = G.db2 / 2 * tan(G.alpha_wt);
v_sum = 2 * w1 * r1 / 1000;
f.mu_film = f.mu;
if T1 ~= 0 && n1 ~= 0
    mu = 0.048 * (2000 * abs(T1) / G.db1 / p.b / (v_sum * r1 * r2 / (r2 + sgn * r1) / cos(G.beta_b)))^0.2 ...
        * eta^-0.05 * Ra^0.25;
    f.mu_film = min(f.mu, mu);
end
f.T_film = f.T * f.mu_film / f.mu;
f.at = s(k);
f.w = max(w);
f.v_slide = max(abs(v1 - v2));
end
