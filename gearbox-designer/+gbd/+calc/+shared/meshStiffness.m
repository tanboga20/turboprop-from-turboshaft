function s = meshStiffness(g, w)
%MESHSTIFFNESS The tooth stiffnesses of a cylindrical steel gear pair, ISO 6336-1 Method B.
%   s = gbd.calc.shared.meshStiffness(g, w) for the pair g under the line load w =
%   F_t K_A K_γ/b [N/mm]. g has the fields of legacy gear_geometry (also those of
%   gbd.calc.gearpair.geometry), of which it reads z1, z2, beta, alpha_t [rad], internal
%   and eps_alpha, and may have
%     x1, x2   profile shift coefficients [-], default 0
%     hfP      dedendum of the basic rack [modules], default 1.25
%     C_R      gear blank factor [-], default 1 (solid blanks)
%   s has the fields, all in N/(mm µm),
%     c_th     theoretical single stiffness c'_th, 1/q'
%     c        single stiffness c', reduced by (w/100)^0.25 below w = 100 N/mm
%     c_ga     mesh stiffness c_γα, c' (0.75 ε_α + 0.25)
%     c_gb     mesh stiffness c_γβ for the load across the face, 0.85 c_γα
%   In an external pair the gear with fewer teeth takes the pinion's place in the formula,
%   whichever comes first in g. In an internal pair gear 2 is the ring: its virtual tooth
%   number is infinite and its shift does not enter.
%
%   Source: ISO 6336-1:2019, Formulae (82) to (94), as the earlier project
%   turboprop-from-turboshaft writes them (calc/gear_detail/gd_rate.m, stiffness).

z = [g.z1 g.z2];
x = [optional(g, 'x1', 0) optional(g, 'x2', 0)];
zn = z / cos(g.beta)^3;
if g.internal
    zn(2) = Inf;
    x(2) = 0;
elseif z(2) < z(1)
    zn = fliplr(zn);
    x = fliplr(x);
end
C = [0.04723 0.15551 0.25791 -0.00635 -0.11654 -0.00193 -0.24188 0.00529 0.00182];
q = C(1) + C(2) / zn(1) + C(3) / zn(2) + C(4) * x(1) + C(5) * x(1) / zn(1) + C(6) * x(2) ...
    + C(7) * x(2) / zn(2) + C(8) * x(1)^2 + C(9) * x(2)^2;
alpha_n = atand(tan(g.alpha_t) * cos(g.beta));
C_M = 0.8;                                  % correction of the theoretical value
C_B = (1 + 0.5 * (1.2 - optional(g, 'hfP', 1.25))) * (1 - 0.02 * (20 - alpha_n));
s.c_th = 1 / q;
s.c = s.c_th * C_M * optional(g, 'C_R', 1) * C_B * cos(g.beta) * min(w / 100, 1)^0.25;
s.c_ga = s.c * (0.75 * g.eps_alpha + 0.25);
s.c_gb = 0.85 * s.c_ga;
end

function v = optional(g, name, default)
% The field name of g, default when g has none.
v = default;
if isfield(g, name)
    v = g.(name);
end
end
