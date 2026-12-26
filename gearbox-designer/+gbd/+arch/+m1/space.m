function X = space(S)
%SPACE The tooth sets of M1 with the stages they need, for a search over modules and widths.
%   X = gbd.arch.m1.space(S) is the handle space of the architecture (gbd.arch.catalog); its
%   fields are those gbd.arch.m0.space lists. The sets are those of tooth_sets. The
%   first stage depends on its pair (z1, z2) alone; the planetary stage on its own teeth and,
%   through its torque and speed, on the ratio of the first stage.

in = gbd.size.hotPlanets(gbd.arch.m1.toLegacyInputs(S), S, 'M1');
t = setsOf(in);
if isempty(t)
    t = struct('z1', {}, 'z2', {}, 'zs', {}, 'zp', {}, 'zr', {}, 'N', {}, 'u1', {}, 'i', {}, 'gap', {}, ...
        'hunt_sp', {}, 'hunt_pr', {});
end
of = @(f) reshape([t.(f)], [], 1);
[pair, ~, first] = unique([of('z1'), of('z2')], 'rows', 'stable');
one = ones(size(pair, 1), 1);
fast = gbd.audit.limit('pitch_line_helical', 'N');
if in.beta1 == 0
    fast = gbd.audit.limit('pitch_line_spur', 'N');
end
s1 = struct('kind', 'parallel', 'z1', pair(:, 1), 'z2', pair(:, 2), 'beta', in.beta1, 'T', in.T_PT * one, ...
    'n', in.n_PT * one, 'paths', 1, 'pinions', 1, 'gears', 1, 'v_max', fast, ...
    'shafts', struct('name', {'d_in', 'd_mid'}, 'gear', {'d1', 'd2'}, 'T', {in.T_PT * one, in.T_PT * pair(:, 2) ./ pair(:, 1)}, ...
    'n', {in.n_PT * one, in.n_PT * pair(:, 1) ./ pair(:, 2)}));
u = of('u1');
s2 = struct('kind', 'planetary', 'zs', of('zs'), 'zp', of('zp'), 'zr', of('zr'), 'N', of('N'), 'gap', of('gap'), ...
    'T', in.T_PT * u, 'n', in.n_PT ./ u, 'last', true, 'v_max', gbd.audit.limit('pitch_line_spur', 'N'));
X = struct('in', in, 'stages', {{s1, s2}}, 'P', [first, (1:numel(t)).'], 'teeth', @(k) t(k), 'N', of('N'), ...
    'u', u, 'ratio', of('i'), 'hunt', of('hunt_sp') & of('hunt_pr'));
end
