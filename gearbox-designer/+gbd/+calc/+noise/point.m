function op = point(in, P_MC)
%POINT The torques at which the noise of a design is compared.
%   op = gbd.calc.noise.point(in, P_MC) for the legacy-form inputs in of a run (res.R.in)
%   and its maximum continuous power P_MC [W] (NaN or left out: the design power) has
%     mc       the maximum continuous torque over the design torque
%     cruise   the torque of the cruise over the design torque: that of the longest step of
%              the mission (an assumption of the app)
%   The speeds are the same at both: the propeller holds its speed.

op = struct('mc', 1, 'cruise', 1);
if nargin > 1 && isfinite(P_MC)
    op.mc = P_MC / in.P;
end
[~, k] = max(in.mission(:, 1));
op.cruise = in.mission(k, 2);
end
