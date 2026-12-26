function p = toothOutline(G, k)
%TOOTHOUTLINE Half the profile of the virtual spur tooth of an external gear.
%   p = gbd.calc.toothfea.toothOutline(G, k) for the gear k (1 or 2) of the pair of geometry
%   G (gbd.calc.gearpair.geometry) with the basic rack of the cutting tool added as the
%   fields G.hfP and G.rhofP (modules, as in gbd.calc.gearpair.rootFormB). The tooth is
%   that of the virtual spur gear of the normal section, z_n teeth of module m_n, on which
%   ISO 6336-3:2019, 6.2 rates the root: the involute, and below it the trochoid that the
%   rounded tip of a hob or rack type cutter leaves. p has the fields
%     why       '' or what stops the tooth from being drawn:
%                 'tool'  the rack's tip rounding does not fit into its tooth space
%                 'cut'   no involute is left below the tip, or the tooth is cut through
%                 'tip'   the tip is thinner than 0.05 m_n
%     P         2xN points [mm] of the right half, the tooth's centre line on +y and the
%               gear's centre at 0: from the middle of the root land to the middle of the
%               tip; empty unless why is ''
%     kind      1xN: 1 root land, 2 trochoid, 3 involute, 4 tip
%     tangent   1xN: angle of the profile's tangent to the centre line [deg] on the
%               trochoid (ISO's critical section is at 30), NaN elsewhere
%     z_n, m_n  virtual tooth number and normal module [mm]
%     r_root, r_form, r_tip   radii of the root circle, the start of the involute and the
%               tip [mm]
%     r_b, s0   base radius [mm] and half the angle of the tooth on it [rad], so that half
%               the angle at the radius r is s0 - inv(acos(r_b/r))
%     r_thin    the tip radius at which the tooth is 0.05 m_n thick [mm]
%     rho_max   the largest tip rounding of the tool that fits, in modules (below 0: not
%               even a sharp corner does)
%   Trochoid: the tool rolls on the pitch circle r = m_n z_n/2. The point of its rounding
%   at the angle psi (pi/2 at its tip, alpha_n where it meets the flank) touches the gear
%   when its normal passes through the pitch point: the roll angle is the distance of that
%   normal's foot over r. An undercut tooth (x below x_min) has its trochoid and involute
%   trimmed at their crossing. Error gbd:calc:toothfea:internal for the ring of an internal
%   pair (a programming error; the page offers external gears only).

if G.internal && k == 2
    error('gbd:calc:toothfea:internal', 'The ring of an internal pair has no outline here.');
end
mn = G.mn;
x = G.(sprintf('x%d', k));
al = atan(tan(G.alpha_t) * cos(G.beta));
beta_b = asin(sin(G.beta) * cos(al));
z_n = G.(sprintf('z%d', k)) / (cos(beta_b)^2 * cos(G.beta));
inv = @(a) tan(a) - a;

% in modules from here
r = z_n / 2;
r_b = r * cos(al);
r_a = r + (G.(sprintf('da%d', k)) - G.(sprintf('d%d', k))) / (2 * mn);
r_f = r - G.hfP + x;
s0 = (pi / 2 + 2 * x * tan(al)) / z_n + inv(al);
half = @(R) s0 - inv(acos(min(r_b ./ R, 1)));
rho_max = (pi / 4 - G.hfP * tan(al)) * cos(al) / (1 - sin(al));
THIN = 0.05;                        % the thinnest tip that is drawn

p = struct('why', '', 'P', zeros(2, 0), 'kind', zeros(1, 0), 'tangent', zeros(1, 0), 'z_n', z_n, ...
    'm_n', mn, 'r_root', mn * r_f, 'r_form', NaN, 'r_tip', mn * r_a, 'r_b', mn * r_b, 's0', s0, ...
    'r_thin', mn * thinRadius(half, r_b, THIN), 'rho_max', rho_max);
if G.rhofP > rho_max
    p.why = 'tool';
    return
end

% the trochoid from the root land (psi = pi/2) to its end on the involute (psi = alpha_n)
N = 400;
psi = linspace(pi / 2, al, N);
F = trochoid(psi, r, x, al, G.hfP, G.rhofP);
Rf = vecnorm(F);
r_form = max(Rf(end), r_b);
if x < G.hfP - G.rhofP * (1 - sin(al)) - r * sin(al)^2
    % undercut: the trochoid crosses the involute above the base circle
    out = @(a) crossing(trochoid(a, r, x, al, G.hfP, G.rhofP), half);
    above = find(Rf >= r_b);
    gap = arrayfun(out, psi(above));
    j = find(gap(1:end - 1) < 0 & gap(2:end) >= 0, 1);
    if ~isempty(j)
        psiEnd = fzero(out, psi(above([j, j + 1])));
        psi = linspace(pi / 2, psiEnd, N);
        F = trochoid(psi, r, x, al, G.hfP, G.rhofP);
        Rf = vecnorm(F);
        r_form = Rf(end);
    end
end
p.r_form = mn * r_form;
if r_form >= r_a || any(F(1, :) <= 0) || any(diff(Rf) <= 0)
    p.why = 'cut';
    return
end
if 2 * r_a * half(r_a) < THIN
    p.why = 'tip';
    return
end

% the involute, evenly in its roll angle, and the two arcs of the root land and the tip
roll = linspace(tan(acos(min(r_b / r_form, 1))), tan(acos(r_b / r_a)), 80);
R = r_b * hypot(1, roll);
h = s0 - (roll - atan(roll));
I = [R .* sin(h); R .* cos(h)];
land = arc(r_f, pi / z_n, atan2(F(1, 1), F(2, 1)));
tip = arc(r_a, h(end), 0);
p.P = mn * [land(:, 1:end - 1), F, I(:, 2:end), tip(:, 2:end)];
p.kind = [ones(1, size(land, 2) - 1), 2 * ones(1, N), 3 * ones(1, 79), 4 * ones(1, size(tip, 2) - 1)];
p.tangent = nan(1, numel(p.kind));
p.tangent(p.kind == 2) = atan2d(-gradient(F(1, :)), gradient(F(2, :)));
end

function Q = trochoid(psi, r, x, al, hfP, rhofP)
% The points of the root fillet cut by the points of the tool's rounding at the angles psi,
% in modules, seen from the tooth's centre line.
xc = pi / 4 + hfP * tan(al) + rhofP * (1 - sin(al)) / cos(al);
yc = -(hfP - rhofP - x);
u = xc - rhofP * cos(psi);
v = yc - rhofP * sin(psi);
foot = u - v .* cot(psi);
phi = foot / r;
a = u - foot;
b = r + v;
Q = [cos(phi) .* a + sin(phi) .* b; -sin(phi) .* a + cos(phi) .* b];
end

function g = crossing(Q, half)
% How far the point Q of the trochoid lies outside the involute, as an angle.
g = atan2(Q(1), Q(2)) - half(norm(Q));
end

function r = thinRadius(half, r_b, thin)
% The radius at which the tooth is thin (modules) thick; NaN when it is thinner everywhere.
r = NaN;
f = @(R) 2 * R * half(R) - thin;
if f(r_b) > 0
    hi = r_b + 1;
    while f(hi) > 0
        hi = hi + 1;
    end
    r = fzero(f, [r_b, hi]);
end
end

function A = arc(R, from, to)
% The arc of radius R between two angles from the tooth's centre line.
t = linspace(from, to, 40);
A = R * [sin(t); cos(t)];
end
