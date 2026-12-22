function K = crownedSpline(d, d_i, T, K_over)
%CROWNEDSPLINE A crowned involute spline on a shaft: its length for the torque and its crown.
%   K = gbd.cad.plan.crownedSpline(d, d_i, T, K_over): d the outer diameter of the shaft and
%   d_i its bore [mm], T the rated torque [N m], K_over the short-time torque over it.
%
%   The teeth are those of the shaft-hub calculator (gbd.calc.shafthub.compute) with its
%   defaults: 30° involute teeth of the module rule('coupling_module') whose major diameter
%   is at most d, the allowed pressure 120 MPa of a steel hub under a one-way torque with
%   light shocks, three quarters of the teeth in contact, the yield margin 1.5 of the shaft
%   steel. Their length is the least whole millimetre at which the flank pressure and the
%   shear at the rated torque pass; at the short-time torque, which lasts seconds, only the
%   shear stresses have to stay below yield.
%   Crown: at the allowed tilt i = rule('coupling_angle_max') the teeth touch the share s =
%   rule('coupling_crown_shift') of the length away from the middle, R = s L/sin i. The
%   coupling then jams at asin(L/(2R)) = i/(2 s) (NREL/TP-5000-60637, (27)).
%   K has the fields d, d_i, m, z, D (pitch diameter), L, T, T_over [N m], p and p_all [MPa],
%   tau_shaft and tau_all [MPa] at the short-time torque, crown_R and crown_drop (how much
%   lower the ends of a tooth are) [mm], angle_max and angle_jam [rad], ok (every check
%   passes).

in = gbd.calc.defaults(gbd.calc.shafthub.spec());
in.joint = 'spline';
in.m_mm = gbd.cad.rule('coupling_module');
in.z = floor(d / in.m_mm + 1e-9) - 1;
in.dis_mm = d_i;
[in.T_Nm, in.Ls_mm] = deal(T, 1);
C = gbd.calc.shafthub.compute(in).checks;          % pressure and tooth shear go with 1/L
used = max([C(1:2).value] ./ [C(1:2).limit]);
in.T_Nm = K_over * T;
over = gbd.calc.shafthub.compute(in).checks;
L = ceil(max(used, over(2).value / over(2).limit) - 1e-9);
[in.T_Nm, in.Ls_mm] = deal(T, L);
rated = gbd.calc.shafthub.compute(in).checks;
i = gbd.cad.rule('coupling_angle_max');
s = gbd.cad.rule('coupling_crown_shift');
K = struct('d', d, 'd_i', d_i, 'm', in.m_mm, 'z', in.z, 'D', in.m_mm * in.z, 'L', L, 'T', T, ...
    'T_over', K_over * T, 'p', rated(1).value, 'p_all', rated(1).limit, 'tau_shaft', over(3).value, ...
    'tau_all', over(3).limit, 'crown_R', NaN, 'crown_drop', NaN, 'angle_max', i, 'angle_jam', i / (2 * s), ...
    'ok', all(strcmp({rated.state}, 'pass')) && strcmp(over(3).state, 'pass'));
K = gbd.cad.plan.crowned(K, L);
end
