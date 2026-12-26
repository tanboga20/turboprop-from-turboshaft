function X = space(S)
%SPACE The tooth sets of M4 with the stages they need, for a search over modules and widths.
%   X = gbd.arch.m4.space(S) is the handle space of the architecture (gbd.arch.catalog); its
%   fields are those gbd.arch.m0.space lists. The sets are those of gbd.arch.m4.run.

in = gbd.size.hotPlanets(gbd.arch.baseInputs(S), S, 'M4');
r = gbd.arch.m4.ranges();
t = gbd.arch.stage.planetarySets(r, in.i_target * [1 - in.i_tol, 1 + in.i_tol], in.N_list, r.c_min);
of = @(f) reshape([t.(f)], [], 1);
K = numel(t);
one = ones(K, 1);
st = struct('kind', 'planetary', 'zs', of('zs'), 'zp', of('zp'), 'zr', of('zr'), 'N', of('N'), 'gap', of('gap'), ...
    'T', in.T_PT * one, 'n', in.n_PT * one, 'last', true, 'v_max', vMax());
X = struct('in', in, 'stages', {{st}}, 'P', (1:K).', 'teeth', @(k) t(k), 'N', of('N'), 'u', one, ...
    'ratio', of('i'), 'hunt', of('hunt_sp') & of('hunt_pr'));
end
