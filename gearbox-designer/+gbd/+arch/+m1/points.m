function p = points(in, t)
%POINTS The sizing points of the two stages of M1.
%   p = gbd.arch.m1.points(in, t) is a 1x2 struct array, one element per stage, with the
%   fields t, the tooth set of the stage as gbd.arch.stage.variant takes it, T [N·m] and n
%   [rpm], the torque and speed of its pinion or sun, and n_lo, its lowest speed; in are the
%   legacy-form inputs (gbd.arch.m1.toLegacyInputs: beta1 0 means a spur first stage) and t
%   the tooth set of the design. The planetary stage takes the torque T_design u_1 and the
%   speed n_out/u_1. The handle points of the architecture (gbd.arch.catalog).

tooth = 'helical';
if in.beta1 == 0
    tooth = 'spur';
end
p = struct('t', {struct('z1', t.z1, 'z2', t.z2, 'tooth', tooth), t}, 'T', {in.T_PT, in.T_PT * t.u1}, ...
    'n', {in.n_PT, in.n_PT / t.u1}, 'n_lo', {in.n_PT, in.n_PT / t.u1});
end
