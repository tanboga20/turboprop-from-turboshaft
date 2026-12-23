function S = plainSpline(T_lim, d_o, d_i, sy, L)
%PLAINSPLINE The teeth of a plain involute spline on a shaft and the length its torque needs.
%   S = gbd.cad.plan.plainSpline(T_lim, d_o, d_i, sy) for a shaft of the diameters d_o and d_i
%   [mm] and the yield strength sy [MPa] under the torque T_lim [N m] at limit load. S has the
%   module m [mm] and the number of teeth z, and L, the least whole number of millimetres at
%   which the shaft-hub page passes: the pressure on the flanks and the shear of the teeth both
%   go with 1/L, p = K_s T/(2 D z k m h L) and tau = K_s T/(D z k t L) (gbd.calc.shafthub).
%   S = gbd.cad.plan.plainSpline(..., L) keeps the length L. p [MPa] is the pressure on the
%   flanks at that length and p_all the allowed one. D_i [mm] is the diameter of the shaft below
%   the teeth and tau_all [MPa] the shear stress allowed there: tau = 16 T D_i/(pi (D_i^4 - d_i^4))
%   does not depend on L, only a larger shaft helps (gbd.size.shafts).
%
%   Assumption of the app: the largest module of the ISO 4156-1 series up to 2 mm that gives at
%   least 25 teeth, and the most teeth whose tips stay within the diameter d_o.

m = [0.5 0.75 1 1.25 1.5 1.75 2];
S.m = m(max([1, find(d_o >= 26 * m, 1, 'last')]));
S.z = floor(d_o / S.m + 1e-9) - 1;
persistent base                             % asked for every diameter a shaft may get
if isempty(base)
    base = gbd.calc.defaults(gbd.calc.shafthub.spec());
end
in = base;
[in.joint, in.m_mm, in.z, in.dis_mm, in.T_Nm, in.Re_MPa, in.Ls_mm] = deal('spline', S.m, S.z, d_i, T_lim, sy, 1);
R = gbd.calc.shafthub.compute(in);
C = R.checks;
S.L = max(1, ceil(max([C(1:2).value] ./ [C(1:2).limit]) - 1e-9));
if nargin > 4
    S.L = L;
end
[S.p, S.p_all] = deal(C(1).value / S.L, C(1).limit);
[S.D_i, S.tau_all] = deal(R.rows(strcmp({R.rows.id}, 'D_ie')).value, C(3).limit);
end
