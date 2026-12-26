function c = path(m)
%PATH The contact of a gear pair along its path of contact: radii, speeds and load.
%   c = gbd.calc.film.path(m) for the mesh m, a struct with the fields
%     z1, z2, mn [mm], alpha_n, beta [deg], b [mm], x1, x2, internal   the pair, as
%              gbd.calc.gearpair.geometry takes it; gear 1 is the pinion, of a planetary stage
%              the smaller of the two gears
%     da1, da2 tip diameters [mm], [] for the standard tooth
%     T1       torque on gear 1 of one mesh [N·m]
%     n1       its speed [rpm], in a planetary stage relative to the carrier
%     K        factor on the load: the uneven sharing between planets; 1 for one mesh
%     relief   true for teeth with tip relief
%     driver   1 or 2, the gear that drives
%   c has the fields
%     ok       false for a pair without a path of contact; the others are then NaN or empty
%     G        the geometry
%     s        201 places from 0, where the contact begins, to 1, where it ends
%     r1, r2   radii of curvature of the two flanks in the transverse plane [mm]
%     rho      the equivalent radius r1 r2/(r2 ± r1) [mm], minus with a ring
%     v1, v2   speeds the two flanks roll at [m/s]; their difference is the sliding speed
%     X        the share of the load one pair of teeth carries
%     w        tangential load on a millimetre of the contact [N/mm], X F_t/b_e
%     wn       load on a millimetre of the contact line, normal to the flank [N/mm]
%     Ft       tangential load at the working pitch circle [N], K included
%     v        speed of that circle [m/s]
%     be       the width that carries the load [mm]
%   The share X (D. Dudley, as P. Lynwander gives it): 1 where one pair is alone. Where two
%   pairs share the load it goes from 1/3 to 2/3 and back. With tip relief and gear 1 driving
%   it grows from 0 to 6/7 and falls from 1 to 1/7; with gear 2 driving the other way round.
%   Relief means a long one: at the tips of both gears, as deep as the teeth bend at this torque
%   and reaching down to where one pair is alone. With a short or shallow relief the tips, which
%   slide most, still carry load, and the true rise lies between the two cases.
%   Helical teeth without relief and with an overlap ratio of at least 1 carry the load evenly
%   along all contact lines: X = 1 and b_e is the least sum of their lengths ('use minimum
%   contact length for helical gears'). In every other case b_e = b; between an overlap ratio of 0
%   and 1 the two shares are mixed (assumption of the app). So helical teeth with relief are taken
%   as spur teeth, as Allison did for the gears of the AGBT gearbox: with this rule the index comes
%   out as they published it (NASA CR-179625, Table 5.1-II).
%   Source: P. Lynwander, Gear Tooth Scoring Design Considerations for Spur and Helical
%   Gearing, Gear Technology, May/June 1985.

q = struct('z1', m.z1, 'z2', m.z2, 'mn', m.mn, 'alpha_n', m.alpha_n, 'beta', m.beta, 'b', m.b, 'x1', m.x1, ...
    'x2', m.x2, 'internal', logical(m.internal), 'haP', 1, 'hfP', 1.25, 'rhofP', 0.38, 'aw', [], 'da1', m.da1, ...
    'da2', m.da2);
G = gbd.calc.gearpair.geometry(q);
c = struct('ok', false, 'G', G, 's', linspace(0, 1, 201), 'r1', [], 'r2', [], 'rho', [], 'v1', [], 'v2', [], ...
    'X', [], 'w', [], 'wn', [], 'Ft', NaN, 'v', NaN, 'be', NaN);
sgn = 1 - 2 * q.internal;
N = G.aw * sin(G.alpha_wt);
reach = @(da, db) sqrt(max(da^2 - db^2, 0)) / 2;
first = sgn * (N - reach(G.da2, G.db2));    % where the tip of gear 2 comes into contact
last = reach(G.da1, G.db1);
if ~(isfinite(N) && isfinite(first) && last > first && first > 0 && G.eps_alpha >= 1)
    return
end
s = c.s;
r1 = first + s * (last - first);
r2 = N - sgn * r1;
if any(r2 <= 0)
    return
end
c.ok = true;
[c.r1, c.r2] = deal(r1, r2);
c.rho = r1 .* r2 ./ (r2 + sgn * r1);
w1 = abs(m.n1) * pi / 30;
c.v1 = w1 * r1 / 1000;
c.v2 = w1 * m.z1 / m.z2 * r2 / 1000;
dw1 = G.db1 / cos(G.alpha_wt);
c.v = w1 * dw1 / 2000;
c.Ft = 2000 * abs(m.T1) / dw1 * m.K;

pb = 1 / G.eps_alpha;                       % base pitch as a share of the path
X = ones(size(s));
c.be = m.b;
slant = 1;                                  % cos(beta_b) where b_e follows the slanted lines
nr = mod(G.eps_alpha, 1);
na = mod(G.eps_beta, 1);
lost = nr * na;
if na > 1 - nr
    lost = (1 - nr) * (1 - na);
end
lines = G.eps_alpha - lost / G.eps_beta;    % the shortest length of all contact lines, in face widths
if ~m.relief && G.eps_beta >= 1
    c.be = m.b * lines / cos(G.beta_b);
    slant = cos(G.beta_b);
else
    ends = [1 / 3, 2 / 3, 2 / 3, 1 / 3];
    if m.relief
        ends = [0, 6 / 7, 1, 1 / 7];
        if m.driver == 2
            ends = fliplr(ends);
        end
    end
    in = s < 1 - pb;                        % another pair is still in contact
    X(in) = ends(1) + s(in) / (1 - pb) * (ends(2) - ends(1));
    out = s > pb;                           % the next pair has joined
    X(out) = min(X(out), ends(3) + (s(out) - pb) / (1 - pb) * (ends(4) - ends(3)));
end
c.X = X;
if ~m.relief && G.eps_beta > 0 && G.eps_beta < 1    % part of the load along the slanted lines
    c.X = (1 - G.eps_beta) * X + G.eps_beta * cos(G.beta_b) / lines;
    X = (1 - G.eps_beta) * X + G.eps_beta / lines;
end
c.w = c.X * c.Ft / c.be;
c.wn = X * c.Ft / c.be / (cos(G.alpha_wt) * slant);
end
