function X = space(S)
%SPACE The tooth sets of M3 with the stages they need, for a search over modules and widths.
%   X = gbd.arch.m3.space(S) is the handle space of the architecture (gbd.arch.catalog); its
%   fields are those gbd.arch.m0.space lists. The sets are the pairs of gbd.arch.m2.pairs,
%   each stage sized at the torque of one of its two paths, the second at the largest torque
%   and speed of its pairs (gbd.arch.stage.sizingPoint), as in gbd.arch.m3.run. phase (Kx2)
%   holds the two factors of the sum H of gbd.arch.m3.offset, that of the angle at the output
%   gear first, by which gbd.goal.bound knows the axis offset.

in = gbd.arch.baseInputs(S);
r = gbd.arch.m3.ranges();
t = toothSets(r.z1, r.u);
P = gbd.arch.m2.pairs(t, t, in.i_target, in.i_tol);
of = @(f) reshape([t.(f)], [], 1);
[T, n] = gbd.arch.stage.sizingPoint(in, 1, 2);      % at u_2 = 1: T/u_2 and n u_2
u = of('i');
one = ones(numel(t), 1);
s1 = struct('kind', 'parallel', 'z1', of('zp'), 'z2', of('zg'), 'beta', gbd.arch.stage.helixAngle('spur'), ...
    'T', in.T_PT / 2 * one, 'n', in.n_PT * one, 'paths', 2, 'pinions', 1, 'gears', 2, 'v_max', vMax());
s2 = s1;
[s2.T, s2.n, s2.pinions, s2.gears, s2.last] = deal(T ./ u, n * u, 2, 1, true);
s2.T_least = s2.T * (1 - in.i_tol) / (1 + in.i_tol);     % T is the largest within the tolerance
[zp, zg] = deal(of('zp'), of('zg'));
teeth = @(k) struct('z1', zp(P(k, 1)), 'z2', zg(P(k, 1)), 'z3', zp(P(k, 2)), 'z4', zg(P(k, 2)));
K = size(P, 1);
z = [zp(P(:, 1)), zg(P(:, 1)), zp(P(:, 2)), zg(P(:, 2))];
phase = [z(:, 2) .* (z(:, 3) + z(:, 4)), z(:, 3) .* (z(:, 1) + z(:, 2))] ./ gcd(z(:, 2), z(:, 3)) / pi;
X = struct('in', in, 'stages', {{s1, s2}}, 'P', P, 'teeth', teeth, 'N', zeros(K, 0), 'u', u(P(:, 1)), ...
    'ratio', u(P(:, 1)) .* u(P(:, 2)), 'hunt', true(K, 1), 'phase', phase);
end
