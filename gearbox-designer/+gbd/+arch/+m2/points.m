function p = points(in, t)
%POINTS The sizing points of the two stages of M2.
%   p = gbd.arch.m2.points(in, t) is a 1x2 struct array, one element per stage, with the
%   fields t, the tooth set of the stage, T [N·m] and n [rpm], the torque and speed of its
%   sun, and n_lo, its lowest speed; in are the legacy-form inputs and t a struct with the
%   tooth sets t1 and t2. The second stage is sized at the largest torque and speed of the
%   pairs its set is in (gbd.arch.stage.sizingPoint). The handle points of the architecture
%   (gbd.arch.catalog).

[T, n, n_lo] = gbd.arch.stage.sizingPoint(in, t.t2.i);
p = struct('t', {t.t1, t.t2}, 'T', {in.T_PT, T}, 'n', {in.n_PT, n}, 'n_lo', {in.n_PT, n_lo});
end
