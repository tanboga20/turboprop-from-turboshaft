function K = crownedSpline(d, d_i, T, K_over)
%CROWNEDSPLINE A crowned involute spline on a shaft: its length for the torque and its crown.
%   K = gbd.cad.plan.crownedSpline(d, d_i, T, K_over): d the outer diameter of the shaft and
%   d_i its bore [mm], T the rated torque [N m], K_over the short-time torque over it.
%
%   The teeth are those of the shaft-hub calculator (gbd.calc.shafthub.compute) with its
%   defaults: 30° involute teeth of the module rule('coupling_module') whose major diameter
%   is at most d, the allowed pressure 120 MPa of a steel hub under a one-way torque with
%   light shocks, three quarters of the teeth in contact, the yield margin 1.5 of the shaft
%   steel. Their length is the least whole millimetre at which the flank pressure and the shear
%   of the teeth pass at the short-time torque, as the shaft-hub page takes it from the design;
%   the shear of the shaft has to pass there too, whatever the length.
%   Crown: at the allowed tilt i = rule('coupling_angle_max') the teeth touch the share s =
%   rule('coupling_crown_shift') of the length away from the middle, R = s L/sin i. The
%   coupling then jams at asin(L/(2R)) = i/(2 s) (NREL/TP-5000-60637, (27)).
%   K has the fields d, d_i, m, z, D (pitch diameter), L, T, T_over [N m]; at the short-time
%   torque p and p_all, tau_shaft and tau_all [MPa]; crown_R and crown_drop (how much
%   lower the ends of a tooth are) [mm], angle_max and angle_jam [rad], ok (every check
%   passes).
%   A search asks for the same few shafts thousands of times: what was calculated is kept.

K = gbd.calc.shared.known('crowned_spline', {d, d_i, T, K_over}, @() sized(d, d_i, T, K_over));
end

function K = sized(d, d_i, T, K_over)
in = gbd.calc.shared.standard('shafthub');
in.joint = 'spline';
in.m_mm = gbd.cad.rule('coupling_module');
in.z = floor(d / in.m_mm + 1e-9) - 1;
in.dis_mm = d_i;
[in.T_Nm, in.Ls_mm] = deal(K_over * T, 1);
C = gbd.calc.shafthub.compute(in).checks;          % pressure and tooth shear go with 1/L
L = ceil(max([C(1:2).value] ./ [C(1:2).limit]) - 1e-9);
in.Ls_mm = L;
C = gbd.calc.shafthub.compute(in).checks;
i = gbd.cad.rule('coupling_angle_max');
s = gbd.cad.rule('coupling_crown_shift');
K = struct('d', d, 'd_i', d_i, 'm', in.m_mm, 'z', in.z, 'D', in.m_mm * in.z, 'L', L, 'T', T, ...
    'T_over', K_over * T, 'p', C(1).value, 'p_all', C(1).limit, 'tau_shaft', C(3).value, ...
    'tau_all', C(3).limit, 'crown_R', NaN, 'crown_drop', NaN, 'angle_max', i, 'angle_jam', i / (2 * s), ...
    'ok', all(strcmp({C.state}, 'pass')));
K = gbd.cad.plan.crowned(K, L);
end
