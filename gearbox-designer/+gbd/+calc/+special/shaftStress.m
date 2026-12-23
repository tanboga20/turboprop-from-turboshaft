function s = shaftStress(q, k, fixed)
%SHAFTSTRESS The von Mises stress of a hollow shaft at a multiple of its torque.
%   s = gbd.calc.special.shaftStress(q, k, fixed) [MPa] for the shaft q with d_o, d_i [mm], T
%   [N·m], M_T [N·m] and F_T [N], the bending moment and axial force that follow the torque, and
%   M_0, F_0, those that do not (weight, 1P moment and thrust of the propeller); k the torque as a
%   multiple of T, fixed the multiple of M_0 and F_0.
%     s = sqrt((M/W_b + F/A)^2 + 3 (T/W_t)^2),  W_b = pi (d_o^4 - d_i^4)/(32 d_o),  W_t = 2 W_b
%   as the sizing of the shafts at the limit load (legacy shaft_check). The directions of the loads
%   are not known, so all of them add up.

A = pi / 4 * (q.d_o^2 - q.d_i^2);
W = pi / 32 * (q.d_o^4 - q.d_i^4) / q.d_o;
M = k * abs(q.M_T) + fixed * abs(q.M_0);
F = k * abs(q.F_T) + fixed * abs(q.F_0);
s = sqrt((1000 * M / W + F / A)^2 + 3 * (1000 * k * q.T / (2 * W))^2);
end
