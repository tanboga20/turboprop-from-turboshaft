function K = crowned(K, L)
%CROWNED A crowned spline with teeth of the length L, longer than its torque needs.
%   K = gbd.cad.plan.crowned(K, L): K of gbd.cad.plan.crownedSpline, L [mm]. The pressure goes
%   down with the length, the crown follows it.

K.p = K.p * K.L / L;
K.L = L;
K.crown_R = gbd.cad.rule('coupling_crown_shift') * L / sin(K.angle_max);
K.crown_drop = K.crown_R - sqrt(K.crown_R^2 - L^2 / 4);
end
