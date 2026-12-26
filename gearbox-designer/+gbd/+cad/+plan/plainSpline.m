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
persistent base known                       % asked for every diameter a shaft may get
if isempty(base)
    [base, known] = deal(gbd.calc.defaults(gbd.calc.shafthub.spec()), zeros(0, 7));
end
q = find(known(:, 1) == d_o & known(:, 2) == sy, 1);
if isempty(q)                               % the stresses at 1 N·m and 1 mm go with the torque
    in = base;
    [in.joint, in.m_mm, in.z, in.dis_mm, in.T_Nm, in.Re_MPa, in.Ls_mm] = deal('spline', S.m, S.z, 0, 1, sy, 1);
    R = gbd.calc.shafthub.compute(in);
    C = R.checks;
    known(end + 1, :) = [d_o, sy, C(1).value, C(1).limit, max([C(1:2).value] ./ [C(1:2).limit]), ...
        R.rows(strcmp({R.rows.id}, 'D_ie')).value, C(3).limit];
    q = size(known, 1);
end
S.L = max(1, ceil(T_lim * known(q, 5) - 1e-9));
if nargin > 4
    S.L = L;
end
[S.p, S.p_all] = deal(T_lim * known(q, 3) / S.L, known(q, 4));
[S.D_i, S.tau_all] = deal(known(q, 6), known(q, 7));
end
