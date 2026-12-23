function p = points(in, t)
%POINTS The sizing point of the stage of M0.
%   p = gbd.arch.m0.points(in, t) is a struct with t, the tooth set of the stage as
%   gbd.arch.stage.variant takes it, T [N·m] and n [rpm], the torque and speed of its
%   pinion, and n_lo, its lowest speed; in are the legacy-form inputs and t the tooth set of
%   the design (z1, z2). The handle points of the architecture (gbd.arch.catalog).

p = struct('t', struct('z1', t.z1, 'z2', t.z2, 'tooth', 'helical'), 'T', in.T_PT, 'n', in.n_PT, 'n_lo', in.n_PT);
end
