function q = quill(k, pad, mat)
%QUILL The splined quill between an accessory gear and its accessory, with its shear neck.
%   q = gbd.agb.quill(k, pad)
%   q = gbd.agb.quill(k, pad, mat)
%
%   k is the neck of gbd.agb.neck. pad is a struct with the spline of the drive pad,
%   spline_z [-] and spline_m_mm [mm] (30 deg involute spline, flat root); [] or NaN where
%   its size is not known. mat is gbd.agb.quillSteel() when left out.
%
%   The quill is one solid bar. Its neck breaks before the shaft under its spline when
%     (D_ie/(d + tol))^3 >= k_spline,  D_ie the minor diameter of the external spline,
%   both in the same steel. A thicker neck is made again (gbd.agb.neck) with the static
%   torque this bound leaves. The spline is as long as its flank pressure at T_max asks for,
%   in whole mm and within L_D pitch diameters.
%
%   q has the fields
%     neck       the neck of the quill: k, or the thinner one the spline asks for
%     d_body     diameter of the bar between neck and spline [mm]: 1.4 times the neck (the
%                earlier T700 study), at most D_ie
%     spline     z, m, D, D_ee, D_ie [mm] (gbd.calc.shafthub.spline) and L, its length
%                [mm]; [] where the pad has none
%     p, p_all   flank pressure at T_max and its limit [MPa]
%     p_hi       flank pressure at the highest breaking torque T_hi [MPa]
%     tau_hi     shear of the spline teeth at T_hi [MPa]
%     k_spline   (D_ie/(d + tol))^3 [-]
%     d_hub      least outer diameter of a hollow shaft of the same steel that carries the
%                internal spline [mm]: no yield at T_hi, and a wall of one module. The hub is
%                another part, from another heat lot: its yield strength is taken at the
%                lower end of the scatter, as T_hi holds the upper end of the neck's
%     findings   gbd.calc.warn list: those of the neck, and
%       spline_sets_neck  the spline asked for a thinner neck
%       spline_weaker     even the smallest neck is stronger than the spline
%       spline_pressure   p is above p_all at the longest spline, or p_hi or tau_hi above
%                         the yield of the steel at the lower end of its scatter
%       spline_unknown    the pad gives no spline: nothing of it is checked
%   The numbers of a spline that is not known are NaN.
%   Relations: gbd.calc.shafthub (p = 2000 T/(D z h_w L K_phi), tau = 2000 T/(D z L S
%   K_phi)).

if nargin < 3 || isempty(mat)
    mat = gbd.agb.quillSteel();
end
q = struct('neck', k, 'd_body', 1.4 * k.d, 'spline', [], 'p', NaN, 'p_all', mat.p_all, 'p_hi', NaN, ...
    'tau_hi', NaN, 'k_spline', NaN, 'd_hub', NaN, 'findings', k.findings);
if isempty(pad) || ~all(isfinite([pad.spline_z, pad.spline_m_mm]))
    q.findings(end + 1) = gbd.agb.finding('spline_unknown', 'pad', 'info', {}, {});
    return
end
g = gbd.calc.shafthub.spline(pad.spline_m_mm, pad.spline_z, 'flat', 0);

% the thickest neck that breaks before the shaft under the spline
d_max = g.D_ie / mat.k_spline^(1 / 3) - mat.tol;
if k.d > d_max
    T_cap = pi * (d_max + mat.tol)^3 * mat.tau_u_ratio * mat.su * (1 + mat.scatter) / 16e3;
    n = gbd.agb.neck(k.T_max, T_cap, mat, k.T);
    own = n.findings(~strcmp({n.findings.code}, 'neck_smallest'));
    n.T_static = k.T_static;
    n.T_train = max(k.T_static, n.T_hi);
    if n.d > d_max + 1e-9
        own(end + 1) = gbd.agb.finding('spline_weaker', 'pad', 'warning', {g.D_ie, n.d}, ...
            {(n.d + mat.tol) * mat.k_spline^(1 / 3)});
    else
        own(end + 1) = gbd.agb.finding('spline_sets_neck', 'pad', 'info', {k.d, n.d}, {});
    end
    n.findings = own;
    q.neck = n;
    q.findings = own;
end

% the spline: pressure at the largest torque, then everything at the breaking torque
load = 2000 / (g.D * pad.spline_z * mat.K_phi);              % N/mm² per N·m on 1 mm x 1 mm
L = ceil(max(load * k.T_max / (g.h_w * mat.p_all), mat.L_D(1) * g.D) - 1e-9);
L = min(L, floor(mat.L_D(2) * g.D));
T_hi = q.neck.T_hi;
q.d_body = min(1.4 * q.neck.d, g.D_ie);
q.spline = struct('z', pad.spline_z, 'm', pad.spline_m_mm, 'D', g.D, 'D_ee', g.D_ee, 'D_ie', g.D_ie, 'L', L);
q.p = load * k.T_max / (g.h_w * L);
q.p_hi = load * T_hi / (g.h_w * L);
q.tau_hi = load * T_hi / (g.S * L);
q.k_spline = (g.D_ie / (q.neck.d + mat.tol))^3;
sy = (1 - mat.scatter) * mat.sy;            % of the mating hub, the lower end
q.d_hub = hub(g, pad.spline_m_mm, pad.spline_z, T_hi, sy / sqrt(3));
if q.p > mat.p_all
    q.findings(end + 1) = gbd.agb.finding('spline_pressure', 'pad', 'warning', {q.p, mat.p_all}, {});
elseif q.p_hi > sy
    q.findings(end + 1) = gbd.agb.finding('spline_pressure', 'pad', 'warning', {q.p_hi, sy}, {});
elseif q.tau_hi > sy / sqrt(3)
    q.findings(end + 1) = gbd.agb.finding('spline_pressure', 'pad', 'warning', {q.tau_hi, sy / sqrt(3)}, {});
end
end

function d = hub(g, m, z, T, tau)
% The outer diameter of a hollow shaft over the major diameter D_ei = m (z + 1.5) of the
% internal spline (flat root, the mirror of D_ie) that carries T [N·m] at the shear tau [MPa]:
% 16e3 T d/(pi (d^4 - D_ei^4)) = tau, solved from above, where the left side falls with d.
D_ei = m * (z + 1.5);
d = max(D_ei + 2 * m, g.D_ee);
f = @(x) 16e3 * T * x / (pi * (x^4 - D_ei^4)) - tau;
if f(d) > 0
    hi = 2 * d;
    while f(hi) > 0
        hi = 2 * hi;
    end
    d = fzero(f, [d, hi]);
end
end
