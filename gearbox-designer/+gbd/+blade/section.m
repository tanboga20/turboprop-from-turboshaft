function [cl, cd, out] = section(family, tc, cld, alpha, M, Re, cr)
%SECTION Lift and drag coefficient of a blade section.
%   [cl, cd, out] = gbd.blade.section(family, tc, cld, alpha, M, Re, cr) with the family 'clarky' or
%   'naca16', the thickness ratio tc, the design lift coefficient cld (NACA 16 only), the
%   angle of attack alpha [deg] (Clark Y: from the flat lower face; NACA 16: from the chord),
%   the Mach number M, the Reynolds number Re and the chord over the radius cr (0 when it is
%   left out: a section that does not turn); arrays that fit each other.
%   out is true beyond the greatest lift and outside the measured range (see below).
%
%   'clarky': zero-lift angle, slope, greatest lift and least drag over the thickness from
%     NACA TR 628, table II, PDF p. 55 (effective Re 8 million, t/c 0.06 to 0.22). A blade works
%     near Re 1 to 3 million: the greatest lift there from NACA TR 586, fig. 44, the least drag
%     with Re^-0.11 (p. 33 of the report, PDF p. 38) and the drag above it from fig. 45. The way
%     the lift curve bends to its top, and lift and drag up to 11 deg past it, from NACA TR 502,
%     tables II, III and V, PDF p. 15 (Clark Y, 11.7 %, Re 1.1 to 2.6 million); that the other
%     thicknesses do the same is an assumption. Compressibility: slope over sqrt(1 - M²)
%     (Prandtl and Glauert), and from the Mach number 0.95 - 1.9 t/c - 0.22 cl² a drag rise
%     10 dM², later 0.9 dM, read from NACA TR 463, fig. 20, PDF p. 20 (t/c 0.06 to 0.10).
%   'naca16': the tables of NASA TM-85696 (alpha -4 to 8 deg, M 0.3 to 1.0, t/c 0.04 to 0.21,
%     design lift 0.3 and 0.5; lift from 0.1 to 0.6 on a straight line through the two).
%     Beyond 8 deg the last slope dies out over 2 deg, drag above cl 0.8 rises twice as fast
%     as at its end: assumptions. Drag with Re^-0.11 here too, from Re 5 million.
%   Far beyond the greatest lift both turn into a flat plate with the normal force coefficient
%   2.1 sin(alpha), an assumption. A turning blade keeps more lift past its top: 3 cr² of what
%   is missing to the straight line comes back (Snel, as given in ECN-E--08-052, PDF p. 21
%   and 49). A section thicker than the tables gains 0.15 of drag per unit of t/c, an
%   assumption for the shank next to a spinner.

if nargin < 7
    cr = 0;
end
sz = size(alpha + tc + cld + M + Re + cr);
ex = @(v) v + zeros(sz);
cr = ex(cr);
back = min(3 * cr.^2, 1) .* (alpha > 0);
alpha = ex(alpha); tc = ex(tc); cld = ex(cld); M = min(max(ex(M), 0), 1); Re = max(ex(Re), 4e5);
D = gbd.blade.data();
sep = 1.05 * sind(2 * alpha);                       % a flat plate, broken away
sepD = 2.1 * sind(alpha).^2 + 0.01;
if strcmp(family, 'clarky')
    T = D.clarky;
    t = min(max(tc, T.tc(1)), T.tc(end));
    at = @(c) interp1(T.tc, T.(c), t);
    a0 = at('alpha0_deg');
    slope = at('slope_per_deg');
    top = at('cl_max') + D.scale(t, log(Re));
    best = at('cl_best');
    base = (at('cd_min') + 0.15 * max(tc - 0.22, 0)) .* (8e6 ./ Re).^0.11;
    fast = slope ./ sqrt(1 - min(M, 0.8).^2);
    lin = fast .* (alpha - a0);
    up = D.curve(D.curve.part == "before", :);
    past = D.curve(D.curve.part == "past", :);
    rise = D.curve(D.curve.part == "rise", :);
    share = lin ./ top;
    d = alpha - a0 - up.x(end) * top ./ fast;          % degrees past the top
    bend = interp1(up.x, up.lift, min(max(share, 0), up.x(end))) + min(share, 0);
    e = min(max(d, 0), past.x(end));
    cl = top .* (bend .* (d <= 0) + interp1(past.x, past.lift, e) .* (d > 0));
    cd = base + interp1(rise.x, rise.drag, min(abs(cl - best) ./ (top - best), rise.x(end))) .* (d <= 0) ...
        + (rise.drag(end) + interp1(past.x, past.drag, e)) .* (d > 0);
    low = a0 - 0.75 * top ./ slope;
    m = min(max(max((d - past.x(end)) / 14, (low + 3 - alpha) / 6), 0), 1);
    m = m.^2 .* (3 - 2 * m);                           % over into the flat plate, 14 deg wide
    cl = (1 - m) .* cl + m .* sep;
    cd = (1 - m) .* cd + m .* max(sepD, cd);
    pot = min(lin, 2 * pi * sind(min(alpha - a0, 90)));
    cl = cl + back .* max(pot - cl, 0);
    over = max(M - (0.95 - 1.9 * t - 0.22 * min(max(cl, 0), 1.2).^2), 0);
    cd = cd + min(10 * over.^2, 0.9 * over - 0.02025 * (over > 0.045));
    out = d > 0 | alpha < low | tc > 0.22 | (over > 0.045 & t > 0.12);
else
    t = min(max(tc, 0.04), 0.21);
    c = min(max(cld, 0.3), 0.5);
    m = max(M, 0.3);
    a = min(max(alpha, -4), 8);
    ext = (min(max(cld, 0.1), 0.6) - c) / 0.2;                 % outside 0.3 to 0.5: a straight line
    lift = @(x) D.naca16.cl(x, m, t, c) + ext .* (D.naca16.cl(x, m, t, 0.5 + 0 * c) ...
        - D.naca16.cl(x, m, t, 0.3 + 0 * c));
    cl = lift(a);
    last = max(cl - lift(a - 2), 0) / 2;                       % slope per degree at the end
    up = max(alpha - 8, 0);
    go = cl + 2 * last .* (1 - exp(-up / 2));
    q = min(max(go, 0), 0.8);
    more = max(D.naca16.cd(0.8 + 0 * q, m, t, c) - D.naca16.cd(0.6 + 0 * q, m, t, c), 0) / 0.2;
    cd = D.naca16.cd(q, m, t, c) + 2 * more .* max(go - 0.8, 0) + 0.03 * min(go, 0).^2;
    cd = cd .* (Re / 5e6).^-0.11 + 0.15 * max(tc - 0.21, 0);
    s = min(max((alpha - 8) / 10, (-4 - alpha) / 8), 1);
    s = max(s, 0).^2 .* (3 - 2 * max(s, 0));
    pot = 2 * pi * sind(min(max(alpha + 6 * c, 0), 90));   % zero lift near -6 deg times cld
    cl = (1 - s) .* go + s .* (sep + back .* max(pot - sep, 0));
    cd = (1 - s) .* cd + s .* max(sepD, cd);
    out = alpha > 8 | alpha < -4 | tc > 0.21 | cl > 0.8;
end
end
