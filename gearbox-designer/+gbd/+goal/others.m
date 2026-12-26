function F = others(res)
%OTHERS The lightest design beside the lightest of other arrangements and planet counts.
%   F = gbd.goal.others(res) for the result res of an ordinary gbd.run: the designs its search
%   found, in the form of gbd.goal.search, for the goal 'mass': the lightest one first, then the
%   lightest of each other arrangement that suits the engine and of the other planet counts,
%   from light to heavy, at most five, each with its measures and what it gains and loses against
%   the lightest one (gbd.goal.explain). Nothing is searched: the run already found them. steps
%   and log are empty.

S = res.params;
q = gbd.goal.spec(S, 'goal', 'mass');
found = struct('role', 'lightest', 'arch', res.arch, 'L', res.R.best, 'in', res.R.in);
for c = reshape(res.candidates, 1, [])
    if ~strcmp(c.code, res.arch) && strcmp(c.status, 'ranked') && ~isempty(c.R)
        found(end + 1) = struct('role', 'other', 'arch', c.code, 'L', c.R.best, 'in', c.R.in); %#ok<AGROW>
    end
end
if isfield(res.R, 'best_N')
    for L = reshape(res.R.best_N, 1, [])
        if ~isempty(L{1}) && ~isequaln(L{1}, res.R.best)
            found(end + 1) = struct('role', 'group', 'arch', res.arch, 'L', L{1}, 'in', res.R.in); %#ok<AGROW>
        end
    end
end
[~, order] = sort(arrayfun(@(x) x.L.mass.total, found(2:end)));
found = found([1, 1 + order]);
D = [];
for f = found(1:min(end, 5))
    first = isempty(D);
    r = res;
    if ~first
        r = gbd.goal.asResult(S, f.arch, f.in, f.L, []);
    end
    from = struct('arch', f.arch, 'params', S, 'R', struct('in', f.in));
    d = struct('roles', {{f.role}}, 'is_reference', first, 'arch', f.arch, ...
        'choice', gbd.arch.choice(from, f.L, 'mass', 'Arch', f.arch), 'L', f.L, 'in', f.in, 'stage', [], ...
        'value', f.L.mass.total, 'mass', f.L.mass.total, 'M', gbd.goal.measures(r, [], struct('size', q.size)), ...
        'score', NaN, 'parts', [], 'proven', true);
    ref = d;
    if ~first
        ref = D(1);
    end
    d.X = gbd.goal.explain(d, ref, q);
    D = [D, d]; %#ok<AGROW>
end
F = struct('q', q, 'goal', gbd.goal.catalog('mass'), 'designs', D, 'reference', D(1), 'steps', [], ...
    'proven', true, 'bound_left', NaN, 'log', [], 'floor', [], 'counts', [], 'seconds', 0, 'stopped', false, ...
    'unchecked', {{}});
end
