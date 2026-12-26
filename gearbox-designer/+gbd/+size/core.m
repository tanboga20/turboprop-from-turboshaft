function t = core(T_lim, d_o, d_i, in)
%CORE The torsion of a shaft below the teeth of the spline at its end.
%   t = gbd.size.core(T_lim, d_o, d_i, in): T_lim the torque at the limit load [N·m], d_o the
%   diameter and d_i the bores [mm], in the sizing inputs. t has a row [stress allowed] [MPa] per
%   bore; the stress is Inf where the teeth cut through the wall.

S = gbd.cad.plan.plainSpline(T_lim, d_o, d_i(1), in.shaft_sy);
tau = 16e3 * T_lim * S.D_i ./ (pi * (S.D_i^4 - d_i(:).^4));
tau(d_i(:) >= S.D_i) = Inf;
t = [tau, repmat(S.tau_all, numel(tau), 1)];
end
