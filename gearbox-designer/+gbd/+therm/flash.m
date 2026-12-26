function f = flash(p, T1, n1, Ra, eta, X_L)
%FLASH The flash temperature of a gear mesh: how much the contact is hotter than the teeth.
%   f = gbd.therm.flash(p, T1, n1, Ra, eta)
%   f = gbd.therm.flash(p, T1, n1, Ra, eta, X_L)
%     p     the pair: z1, z2, mn, alpha_n, beta, b, x1, x2, internal, and da1, da2 ([] for
%           those of the standard tooth), as gbd.calc.gearpair.geometry takes them; K, the
%           factor on the load (application, sharing between the planets, dynamic and over the
%           width together); relief, true for teeth with tip relief;
%           driver, 1 or 2, the gear that drives, 1 when left out
%     T1    torque on gear 1 of one mesh [N·m]
%     n1    its speed [rpm], in a planetary stage relative to the carrier
%     Ra    mean arithmetic roughness of the flanks [µm]
%     eta   dynamic viscosity of the oil at its own temperature [mPa·s]
%     X_L   lubricant factor: 0.8 for the ester oils of aircraft (left out), 1 for mineral oil
%           (ISO/TR 14179-2:2001)
%   f has the fields
%     T     the highest flash temperature on the path of contact [K]; 0 without load or speed,
%           NaN where the pair has no path of contact
%     at    its place on that path, 0 where the contact begins, 1 where it ends
%     s, path   places from 0 to 1 and the flash temperature at each
%     mu    coefficient of friction [-]
%     w     load on a millimetre of the contact line [N/mm]
%     v_slide   the largest sliding speed [m/s]
%   Relation (Blok, as AGMA 2001-B88, Appendix A, writes it):
%     T_f = 0.8 mu X w |sqrt(v1) - sqrt(v2)| / (B sqrt(b_H)),  b_H = sqrt(8 X w rho/(pi E_r))
%   with the rolling speeds v1 and v2 of the flanks, the radius of curvature rho, the half
%   width b_H of the contact band, E_r = E/(1 - nu²) and B = 13.6 N/(mm s^0.5 K) for steel.
%     mu = 0.060 (w_Bt/(v_sum rho_C))^0.2 X_L eta^-0.05 Ra^0.25, w_Bt = F_bt/b,
%     v_sum = 2 v_t sin(alpha_wt), rho_C the radius at the pitch point (ISO/TS 6336-20:2022,
%     (23) to (25)); v_t counts as at most 50 m/s. With X_L = 0.8 it is the friction of the
%     mesh losses, 0.048 (gbd.calc.efficiency.meshLoss).
%   Friction and scuffing temperature belong together (ISO/TS 6336-20:2022, 6.1). With this
%   friction the gears of gbd.therm.provenGears that scuffed come out at the published mean
%   scuffing temperature, and those that ran sound below it. The friction of AGMA 2001-B88 for
%   a thin oil film, 0.06 * 50/(50 - S) with S the rms roughness in microinches, puts the same
%   scuffed gears 100 K above that temperature and calls sound gears scuffed.
%     X  the share of the load one pair of teeth carries.
%     Spur teeth: 1 where the pair is alone. With tip relief X grows from 0 to 6/7 and falls
%     from 1 to 1/7 where two pairs share the load, with gear 1 driving, and the other way
%     round with gear 2; without relief from 1/3 to 2/3 and back.
%     Helical teeth with an overlap ratio of 1.2 or more: several pairs always share the load.
%     With relief X grows from 0 at the end of the path to
%         1/eps_alpha + (eps_alpha - 1)/(eps_alpha (eps_alpha + 1)),
%     which it reaches half way through the part with two pairs (transverse section), stays
%     there and falls to 0 again. Without relief X = X_but/eps_alpha.
%     Helical teeth with an overlap ratio of 0.8 or less count as spur teeth, without relief
%     times X_but, and between 0.8 and 1.2 the two values of X are mixed in a straight line.
%     X_but, the stiffer end of a helical tooth: 1.3 at both ends of the path (1 + 0.3
%     eps_beta below an overlap ratio of 1), falling to 1 within 0.2 mm sin(beta_b).
%   The relief is taken as right for the load. E = 206 GPa and nu = 0.3.
%   Sources: R. Errichello, Lubrication of Gears, Part 1, Gear Technology, May/June 1991 (the
%   relation, X of spur teeth in Fig. 4); ISO/TS 6336-20:2022, (54) to (64) and (71) (X of
%   helical teeth); C. H. Wink, Gear Technology, November/December 2012 (B in SI units).

if nargin < 6
    X_L = 0.8;
end
f = struct('T', NaN, 'at', NaN, 's', [], 'path', [], 'mu', NaN, 'w', NaN, 'v_slide', NaN);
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

% the share of the load of one pair of teeth
pb = pi * G.mt * cos(G.alpha_t) / (last - first);   % base pitch as a share of the path
X = ones(size(s));
ends = [1 / 3, 2 / 3, 2 / 3, 1 / 3];
if p.relief
    ends = [0, 6 / 7, 1, 1 / 7];
    if isfield(p, 'driver') && p.driver == 2
        ends = fliplr(ends);
    end
end
in = s < 1 - pb;                            % another pair is still in contact
X(in) = ends(1) + s(in) / (1 - pb) * (ends(2) - ends(1));
out = s > pb;                               % the next pair has joined
X(out) = min(X(out), ends(3) + (s(out) - pb) / (1 - pb) * (ends(4) - ends(3)));
F_bt = 2000 * abs(T1) / G.db1 * p.K;
lap = abs(G.eps_beta);
many = max(G.eps_alpha, 1);
if p.relief                                 % the load share with an overlap ratio of 1.2 and more
    half = (1 - 1 / many) / 2;
    wide = (1 / many + (many - 1) / (many * (many + 1))) * min(1, min(s, 1 - s) / max(half, eps));
else
    stiff = 0.3 * min(lap, 1) * max(0, 1 - min(s, 1 - s) * (last - first) / max(0.2 * sin(abs(G.beta_b)), eps));
    X = X .* (1 + stiff);
    wide = (1 + stiff) / many;
end
lap = min(max((lap - 0.8) / 0.4, 0), 1);
w = F_bt / p.b * ((1 - lap) * X + lap * wide);

rc = G.db1 * G.db2 / (G.db2 + sgn * G.db1) / 2 * tan(G.alpha_wt) / cos(G.beta_b);
v_t = min(w1 * G.db1 / cos(G.alpha_wt) / 2000, 50);
E_r = 206000 / (1 - 0.3^2);
rho = r1 .* r2 ./ (r2 + sgn * r1) / cos(G.beta_b);
b_H = sqrt(8 * w .* rho / (pi * E_r));
f.path = zeros(size(s));
if T1 ~= 0 && n1 ~= 0
    f.mu = 0.060 * (F_bt / p.b / (2 * v_t * sin(G.alpha_wt) * rc))^0.2 * X_L * eta^-0.05 * Ra^0.25;
    f.path = 0.8 * sqrt(1000) * f.mu * w .* abs(sqrt(v1) - sqrt(v2)) ./ (13.6 * sqrt(b_H));
end
f.s = s;
f.path(w == 0 & isfinite(f.mu)) = 0;         % no load, no contact band
if any(isnan(f.path) & ok)                  % an input is missing
    return
end
[f.T, k] = max(f.path);
f.at = s(k);
f.w = max(w);
f.v_slide = max(abs(v1 - v2));
end
