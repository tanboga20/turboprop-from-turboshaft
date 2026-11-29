function T = dy_teeth_inertia(g, rho)
%DY_TEETH_INERTIA  Mass and polar inertia of the teeth of gear 1 of a pair (involute flanks, root to tip circle).
%   T = dy_teeth_inertia(g, rho)
%
%   g = gd_pair geometry of the pair (gear 1: z1, x1, d1, db1, da1, df1;
%   mn, mt, alpha_n, alpha_t, b [mm, rad]); rho [kg/m^3].
%   Transverse tooth thickness at radius r: the involute arc thickness
%   2 r (s_t / d1 + inv alpha_t - inv alpha_r), cos alpha_r = db1 / (2 r),
%   s_t = mt (pi / 2 + 2 x1 tan alpha_n); below the base circle (the root
%   fillet zone) held at its base-circle value. Teeth area per section
%   A = z1 int s dr and polar moment J2 = z1 int s r^2 dr from the root to
%   the tip circle.
%   Output T: m [kg], J [kg m^2] about the gear axis, A [mm^2], r_g [mm]
%   (radius of gyration of the teeth).
%   Source: Phase 3 report, Section 3.6 ("Planet").

inv = @(a) tan(a) - a;
st = g.mt * (pi / 2 + 2 * g.x1 * tan(g.alpha_n));
rb = g.db1 / 2;
r = linspace(g.df1 / 2, g.da1 / 2, 20001);
ar = acos(min(rb ./ max(r, rb), 1));
s = 2 * max(r, rb) .* (st / g.d1 + inv(g.alpha_t) - inv(ar));
T.A = g.z1 * trapz(r, s);
J2 = g.z1 * trapz(r, s .* r.^2);
T.m = rho * T.A * g.b * 1e-9;
T.J = rho * J2 * g.b * 1e-15;
T.r_g = sqrt(J2 / T.A);
end
