function g = judge(g, range, need, safe)
%JUDGE The modes of one gear body and the verdict on them.
%   g = gbd.calc.gearbody.judge(g, range, need, safe): g holds the fields body and E of an element of
%   gbd.calc.gearbody.compute; M, X, lowest, top, worst, safety, damping and state are filled in. range, need and
%   safe are its fields of the same names. The modes are looked at up to the highest excited frequency plus need.

g.top = 0;
for e = g.E
    g.top = max(g.top, 2 * e.z * e.n / 60 * range(2));
end
first = 0;
if strcmp(g.body.mode, 'shaft')                        % its waves 0 and 1 move the shaft: other pages
    first = 2;
end
[M, K] = gbd.calc.gearbody.modes(g.body, first, max(1.3 * g.top, 1));
for D = first + 1:60
    if D > 3 && ~any([M.D] == D - 1)
        break                                          % more waves are only higher
    end
    slack = 1.02 + need / 100 + 2 * D / g.E(1).z;      % the wave adds to the frequency of the mesh
    M = [M, gbd.calc.gearbody.modes(g.body, D, slack * g.top)]; %#ok<AGROW>
end
if isempty(M)                                          % a stout gear: only its lowest mode, far above
    M = gbd.calc.gearbody.modes(g.body, first:3, Inf);
    [~, k] = min([M.f]);
    M = M(k);
end
[~, k] = sort([M.f]);
g.M = M(k);
g.lowest = g.M(1).f;
g.X = gbd.calc.gearbody.crossings(g.M, K, g.body, g.E, range);
[inside, close] = deal([g.X.away] == 0, [g.X.away] < need);
bad = [g.X.safety] < safe;
g.state = 'pass';
by = 'safety';
if any(inside & [g.X.best] < safe)                     % it fails in the most likely case too
    [g.state, by] = deal('finding', 'best');
    pick = find(inside & [g.X.best] < safe);
elseif any(inside & bad)
    g.state = 'unsure';
    pick = find(inside & bad);
elseif any(close & bad)
    g.state = 'near';
    pick = find(close & bad);
elseif any(close)
    pick = find(close);
else
    pick = 1;
end
[~, k] = min([g.X(pick).(by)]);
g.worst = g.X(pick(k));
g.safety = min([g.X(close).safety, Inf]);
g.damping = NaN;
if ~strcmp(g.state, 'pass')
    g.damping = enough(g, K, range, need, safe);
end
end

function z = enough(g, K, range, need, safe)
% The damping with which no resonance near the range is harmful, with the full push; Inf when none is.
z = gbd.calc.gearbody.damping();
for x = g.X([g.X.safety] < safe & [g.X.away] < need)
    m = g.M(x.mode);
    m.f = x.f_mode;
    e = g.E(x.mesh);
    spin = e.spin * min(max(x.at, range(1)), range(2));
    stands = @(v) gbd.calc.gearbody.response(m, K, g.body, e, x.order, spin, 1, 1, v) >= safe;
    if ~stands(1)
        z = Inf;
        return
    end
    if stands(z)
        continue
    end
    v = log([z, 1]);
    for i = 1:30
        half = mean(v);
        v(1 + stands(exp(half))) = half;
    end
    z = exp(v(2));
end
end
