function p = points(in, t)
%POINTS The sizing points of the two stages of M3.
%   p = gbd.arch.m3.points(in, t) is a 1x2 struct array, one element per stage, with the
%   fields t, the tooth set of the stage as gbd.arch.stage.variant takes it, T [N·m] and n
%   [rpm], the torque of one of its two paths and the speed of its pinion, and n_lo, its
%   lowest speed; in are the legacy-form inputs and t the tooth counts of the design (z1 to
%   z4). The second stage is sized at the largest torque and speed of the pairs its set is in
%   (gbd.arch.stage.sizingPoint, two paths). The handle points of the architecture
%   (gbd.arch.catalog).

[T, n, n_lo] = gbd.arch.stage.sizingPoint(in, t.z4 / t.z3, 2);
c = gbd.arch.m3.contacts();
p = struct('t', {struct('z1', t.z1, 'z2', t.z2, 'tooth', 'spur', 'contacts', c{1}), ...
    struct('z1', t.z3, 'z2', t.z4, 'tooth', 'spur', 'contacts', c{2})}, ...
    'T', {in.T_PT / 2, T}, 'n', {in.n_PT, n}, 'n_lo', {in.n_PT, n_lo});
end
