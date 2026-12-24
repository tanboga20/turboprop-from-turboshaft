function X = space(S)
%SPACE The tooth sets of M2 with the stages they need, for a search over modules and widths.
%   X = gbd.arch.m2.space(S) is the handle space of the architecture (gbd.arch.catalog); its
%   fields are those gbd.arch.m0.space lists. The sets are the pairs of gbd.arch.m2.pairs,
%   the second stage sized at the largest torque and speed of its pairs
%   (gbd.arch.stage.sizingPoint), as in gbd.arch.m2.run.

in = gbd.size.hotPlanets(gbd.arch.baseInputs(S), S, 'M2');
r = gbd.arch.m2.ranges();
t = gbd.arch.stage.planetarySets(r, r.win, in.N_list, r.c_min);
P = gbd.arch.m2.pairs(t, t, in.i_target, in.i_tol);
of = @(f) reshape([t.(f)], [], 1);
[T, n] = gbd.arch.stage.sizingPoint(in, 1);         % at i_2 = 1: T/i_2 and n i_2
i = of('i');
one = ones(numel(t), 1);
st = struct('kind', 'planetary', 'zs', of('zs'), 'zp', of('zp'), 'zr', of('zr'), 'N', of('N'), 'gap', of('gap'), ...
    'T', in.T_PT * one, 'n', in.n_PT * one, 'v_max', vMax());
s2 = st;
[s2.T, s2.n, s2.last] = deal(T ./ i, n * i, true);
s2.T_least = s2.T * (1 - in.i_tol) / (1 + in.i_tol);     % T is the largest within the tolerance
N = of('N');
hunt = of('hunt_sp') & of('hunt_pr');
X = struct('in', in, 'stages', {{st, s2}}, 'P', P, 'teeth', @(k) struct('t1', t(P(k, 1)), 't2', t(P(k, 2))), ...
    'N', [N(P(:, 1)), N(P(:, 2))], 'u', i(P(:, 1)), 'ratio', i(P(:, 1)) .* i(P(:, 2)), ...
    'hunt', hunt(P(:, 1)) & hunt(P(:, 2)));
end
