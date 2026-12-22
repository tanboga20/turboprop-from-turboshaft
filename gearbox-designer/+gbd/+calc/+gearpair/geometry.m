function G = geometry(p)
%GEOMETRY The geometry of a cylindrical involute gear pair with profile shift.
%   G = gbd.calc.gearpair.geometry(p) for the pair of the struct p, with the fields
%     z1, z2        tooth numbers (gear 1 the pinion; in an internal pair gear 2 is the
%                   ring and z2 its tooth number, positive)                        [-]
%     mn            normal module                                                 [mm]
%     alpha_n, beta normal pressure angle and helix angle                        [deg]
%     b             face width                                                    [mm]
%     x1, x2        profile shift coefficients; the ring's x2 with the sign of the KHK
%                   Gear Technical Reference (a positive x2 enlarges the ring's tip and
%                   root diameters), the opposite of ISO 21771's sign              [-]
%     internal      true for an internal pair
%     haP, hfP, rhofP   addendum, dedendum and root fillet radius of the basic rack,
%                   in modules (ISO 53:1998, Table 2: 1, 1.25, 0.38)              [-]
%     aw, da1, da2  the working centre distance and the tip diameters; [] when not
%                   given                                                         [mm]
%
%   G has every field of legacy gear_geometry, with the same unit and meaning (z1 z2 mn b
%   internal beta alpha_t beta_b mt d1 d2 db1 db2 da1 da2 a eps_alpha eps_beta; angles
%   in radians), then
%     x1, x2        the shifts as given
%     alpha_wt      working transverse pressure angle [rad]
%     aw            working centre distance [mm]
%     y             centre distance modification coefficient (aw - a)/mn [-]
%     xsum_aw       the shift sum aw asks for, x2 + x1 (internal: x2 - x1) [-]
%     dw1, dw2      working pitch diameters [mm]
%     df1, df2      root diameters [mm]
%     eps_gamma     total contact ratio [-]
%     x_min1, x_min2    least shift without undercut by a rack cutter [-]
%     g_f1, g_f2    distance on the line of action from the base circle's tangent point
%                   to the start of contact on the gear's flank; below zero the contact
%                   starts inside the base circle (involute interference) [mm]
%     dNf1, dNf2    start of active profile diameters [mm]
%     dFf1, dFf2    root form diameters the rack generates [mm]
%     s_an1, s_an2  normal tooth thickness at the tip circle, below 0 for a pointed tooth;
%                   NaN for a tip circle inside the base circle [mm]
%     d_pt1, d_pt2  the tip diameter at which the tooth is pointed (its flanks meet): the
%                   largest tip of an external gear, the smallest of the ring; NaN where
%                   there is none [mm]
%   The second gear's x_min2, g_f2, dNf2 and dFf2 are NaN in an internal pair (the
%   ring is cut by a pinion cutter, and its start of contact is its tip).
%
%   Relations (ISO 21771-1:2024, formula numbers in parentheses; diameters positive, the
%   internal pair's signs written out):
%     d = z mn/cos(beta) (1), tan(alpha_t) = tan(alpha_n)/cos(beta) (8),
%     db = d cos(alpha_t) (6), tan(beta_b) = tan(beta) cos(alpha_t) (13)
%     a = (d2 +- d1)/2, y = (aw - a)/mn (76)
%     without aw: inv(alpha_wt) = inv(alpha_t) + 2 tan(alpha_n) (x2 +- x1)/(z2 +- z1) (66),
%       aw = a cos(alpha_t)/cos(alpha_wt) (65); with aw: cos(alpha_wt) = a cos(alpha_t)/aw
%       (65), the shifts as given and xsum_aw = (z2 +- z1)(inv(alpha_wt) - inv(alpha_t))/
%       (2 tan(alpha_n)) (77)
%     dw = db/cos(alpha_wt) (67), (68)
%     da = d +- 2 mn (haP +- x) unless given (36, no tip alteration),
%     df = d -+ 2 mn (hfP -+ x) (37)
%     path of contact g_alpha = e1 +- e2 -+ aw sin(alpha_wt), e = sqrt(ra^2 - rb^2) (94);
%       eps_alpha = g_alpha/(pi mt cos(alpha_t)) (113), eps_beta = b sin(beta)/(pi mn)
%       (116), eps_gamma = eps_alpha + eps_beta (120). A tip circle inside its base
%       circle has no involute: its e is 0 there.
%     x_min = hfP - rhofP (1 - sin(alpha_n)) - z sin(alpha_t)^2/(2 cos(beta)) (263)
%     g_f1 = aw sin(alpha_wt) - e2 (internal e2 - aw sin(alpha_wt)), g_f2 = aw
%       sin(alpha_wt) - e1 (101), (104); dNf = sqrt(4 g_f^2 + db^2) (79), (86), NaN when
%       g_f < 0
%     dFf = sqrt((d sin(alpha_t) - 2 mn (hfP - x - rhofP (1 - sin(alpha_n)))/
%       sin(alpha_t))^2 + db^2) (256), NaN for an undercut gear (x < x_min), where it
%       does not hold
%     tip thickness s_at = da (psi + inv(alpha_t) - inv(alpha_at)), psi = (pi/2 + 2 x
%       tan(alpha_n))/z, cos(alpha_at) = db/da (43), (44); for the ring, whose tooth
%       thins towards its tip, s_at = da (psi - inv(alpha_t) + inv(alpha_at)), its psi
%       with the shift of the ISO 21771 sign, -x2; s_an = s_at cos(beta_a), tan(beta_a) =
%       da/d tan(beta) (16), (53)
%   alpha_wt is NaN where the pair has none: aw with a cos(alpha_t)/aw outside (0, 1),
%   or shifts whose involute is not above zero; the quantities that follow it are NaN
%   too. At zero shift without aw and tips the fields of gear_geometry agree with it to
%   rounding.

beta = deg2rad(p.beta);
alpha_n = deg2rad(p.alpha_n);
s = 1;
if p.internal
    s = -1;
end
mn = p.mn;

alpha_t = atan(tan(alpha_n) / cos(beta));
mt = mn / cos(beta);
d1 = p.z1 * mt;
d2 = p.z2 * mt;
db1 = d1 * cos(alpha_t);
db2 = d2 * cos(alpha_t);
beta_b = atan(tan(beta) * cos(alpha_t));
a = (d2 + s * d1) / 2;
zsum = p.z2 + s * p.z1;
inv_t = tan(alpha_t) - alpha_t;

% working pressure angle and centre distance
if isempty(p.aw)
    alpha_wt = inverseInvolute(inv_t + 2 * tan(alpha_n) * (p.x2 + s * p.x1) / zsum);
    aw = a * cos(alpha_t) / cos(alpha_wt);
else
    aw = p.aw;
    c = a * cos(alpha_t) / aw;
    alpha_wt = NaN;
    if c > 0 && c < 1
        alpha_wt = acos(c);
    end
end
xsum_aw = zsum * (tan(alpha_wt) - alpha_wt - inv_t) / (2 * tan(alpha_n));
y = (aw - a) / mn;
dw1 = db1 / cos(alpha_wt);
dw2 = db2 / cos(alpha_wt);

% tip and root diameters
da1 = given(p.da1, d1 + 2 * mn * (p.haP + p.x1));
da2 = given(p.da2, d2 + s * 2 * mn * (p.haP + s * p.x2));
df1 = d1 - 2 * mn * (p.hfP - p.x1);
df2 = d2 - s * 2 * mn * (p.hfP - s * p.x2);

% path of contact and contact ratios
e1 = rollLength(da1, db1);
e2 = rollLength(da2, db2);
T = aw * sin(alpha_wt);
g_alpha = e1 + s * e2 - s * T;
eps_alpha = g_alpha / (pi * mt * cos(alpha_t));
eps_beta = p.b * sin(beta) / (pi * mn);

% undercut by a rack cutter, start of contact and root form diameters
xmin = @(z) p.hfP - p.rhofP * (1 - sin(alpha_n)) - z * sin(alpha_t)^2 / (2 * cos(beta));
x_min1 = xmin(p.z1);
g_f1 = s * (T - e2);
dNf1 = activeRoot(g_f1, db1);
dFf1 = formDiameter(d1, db1, p.x1, p, alpha_t, alpha_n);
x_min2 = NaN;
g_f2 = NaN;
dNf2 = NaN;
dFf2 = NaN;
if ~p.internal
    x_min2 = xmin(p.z2);
    g_f2 = T - e1;
    dNf2 = activeRoot(g_f2, db2);
    dFf2 = formDiameter(d2, db2, p.x2, p, alpha_t, alpha_n);
end

% tooth thickness at the tip; s * x2 is the ring's shift with the sign of ISO 21771
psi1 = (pi / 2 + 2 * p.x1 * tan(alpha_n)) / p.z1;
psi2 = (pi / 2 + 2 * s * p.x2 * tan(alpha_n)) / p.z2;
[s_an1, d_pt1] = tipThickness(da1, db1, d1, psi1 + inv_t, beta, 1);
if p.internal
    [s_an2, d_pt2] = tipThickness(da2, db2, d2, inv_t - psi2, beta, -1);
else
    [s_an2, d_pt2] = tipThickness(da2, db2, d2, psi2 + inv_t, beta, 1);
end

G = struct('z1', p.z1, 'z2', p.z2, 'mn', mn, 'b', p.b, 'internal', p.internal, ...
    'beta', beta, 'alpha_t', alpha_t, 'beta_b', beta_b, 'mt', mt, ...
    'd1', d1, 'd2', d2, 'db1', db1, 'db2', db2, 'da1', da1, 'da2', da2, ...
    'a', a, 'eps_alpha', eps_alpha, 'eps_beta', eps_beta, ...
    'x1', p.x1, 'x2', p.x2, 'alpha_wt', alpha_wt, 'aw', aw, 'y', y, 'xsum_aw', xsum_aw, ...
    'dw1', dw1, 'dw2', dw2, 'df1', df1, 'df2', df2, 'eps_gamma', eps_alpha + eps_beta, ...
    'x_min1', x_min1, 'x_min2', x_min2, 'g_f1', g_f1, 'g_f2', g_f2, ...
    'dNf1', dNf1, 'dNf2', dNf2, 'dFf1', dFf1, 'dFf2', dFf2, ...
    's_an1', s_an1, 's_an2', s_an2, 'd_pt1', d_pt1, 'd_pt2', d_pt2);
end

function [s_an, d_pt] = tipThickness(da, db, d, c, beta, sense)
% Normal tooth thickness at the tip circle da and the tip diameter at which the flanks
% meet. External gear (sense 1): s_at = da (c - inv(alpha_at)) with c = psi +
% inv(alpha_t), pointed above d_pt; ring (sense -1): s_at = da (inv(alpha_at) - c) with c
% = inv(alpha_t) - psi, pointed below d_pt. NaN for a tip inside the base circle.
s_an = NaN;
if da >= db
    alpha_at = acos(db / da);
    s_at = da * sense * (c - (tan(alpha_at) - alpha_at));
    s_an = s_at * cos(atan(da / d * tan(beta)));
end
d_pt = db / cos(inverseInvolute(c));
end

function dFf = formDiameter(d, db, x, p, alpha_t, alpha_n)
% Root form diameter of an external gear generated by the basic rack of p, NaN when
% the gear is undercut (the bracket below zero), where the relation does not hold.
u = d * sin(alpha_t) - 2 * p.mn * (p.hfP - x - p.rhofP * (1 - sin(alpha_n))) / sin(alpha_t);
dFf = NaN;
if u >= 0
    dFf = sqrt(u^2 + db^2);
end
end

function x = given(value, standard)
% A given diameter, or the standard one when none is given.
x = standard;
if ~isempty(value)
    x = value;
end
end

function e = rollLength(da, db)
% Length on the line of action from the base circle's tangent point to the tip circle;
% 0 for a tip circle inside the base circle, which has no involute there.
e = sqrt(max((da / 2)^2 - (db / 2)^2, 0));
end

function d = activeRoot(g, db)
% Start of active profile diameter from the distance g past the tangent point; NaN when
% the contact starts before it (g < 0), where the relation does not hold.
d = NaN;
if g >= 0
    d = sqrt(4 * g^2 + db^2);
end
end

function alpha = inverseInvolute(v)
% The angle in (0, pi/2) whose involute tan(alpha) - alpha is v; NaN for v not above 0.
% Newton's method from the right of the root, where the involute is convex and rising,
% so that it falls monotonically onto the root.
alpha = NaN;
if ~(isfinite(v) && v > 0)
    return
end
alpha = min((3 * v)^(1 / 3), 1.5);   % inv(alpha) > alpha^3/3: right of the root
while tan(alpha) - alpha < v
    alpha = (alpha + pi / 2) / 2;
end
for k = 1:100
    step = (tan(alpha) - alpha - v) / tan(alpha)^2;
    alpha = alpha - step;
    if abs(step) <= 4 * eps(alpha)
        break
    end
end
end
