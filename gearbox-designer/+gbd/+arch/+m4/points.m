function p = points(in, t)
%POINTS The sizing point of the stage of M4.
%   p = gbd.arch.m4.points(in, t) is a struct with t, the tooth set of the stage, T [N·m]
%   and n [rpm], the torque and speed of its sun, and n_lo, its lowest speed; in are the
%   legacy-form inputs. The handle points of the architecture (gbd.arch.catalog).

p = struct('t', t, 'T', in.T_PT, 'n', in.n_PT, 'n_lo', in.n_PT);
end
