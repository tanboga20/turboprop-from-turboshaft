function khbOwn(ids)
% As khbCurve of g-govde, with the deviations of making and mounting kept apart from the rated K (ownTilt.m). Numbers only.
t0 = tic; [LAST, END] = deal(120 * 60, 134 * 60);      % no new case after LAST, a sizing ends at END [s]
base = cell(1, numel(ids));
for K = [1.25 1.35 1.20 1.30 1.50]
    for j = 1:numel(ids)
        if toc(t0) > LAST, fprintf('\n@@ K %s %.2f not started, %.0f min gone\n', ids{j}, K, toc(t0) / 60); continue, end
        try
            if isempty(base{j})
                reg = gbd.accept.inputsOf(ids{j}); reg.set('SH_min', 1.25);
                base{j} = {reg, gbd.run(reg)}; say(ids{j}, 0, 'search', base{j}{2});
            end
            one(ids{j}, K, base{j}{:}, @(varargin) toc(t0) > END);
        catch e
            fprintf('\n@@ K %s %.2f ended: %s | %s\n', ids{j}, K, e.identifier, strrep(e.message, newline, ' '));
            for s = reshape(e.stack(1:min(3, end)), 1, []), fprintf('   %s:%d\n', s.name, s.line); end
        end
        fprintf('   %s %.2f: %.0f min gone\n', ids{j}, K, toc(t0) / 60);
    end
end
end

function one(id, K, reg, base, stop)
% The same teeth and arrangement: the lightest module and width of the last stage that carries K, then all that follows.
L = base.R.best; ch = gbd.arch.choice(base, L, 'mass'); in = base.R.in; k = numel(ch.stage);
switch char(base.arch)
    case 'M1', p = gbd.arch.m1.points(in, L.t);
    case 'M2', p = gbd.arch.m2.points(in, L.t);
    case 'M4', p = gbd.arch.m4.points(in, L.t);
    otherwise, fprintf('\n@@ K %s: %s has no planets at the propeller\n', id, char(base.arch)); return
end
V = gbd.arch.stage.options(p(k).t, p(k).T, p(k).n, in, K, p(k).n_lo);
[~, order] = sort([V.mass]); res = [];
for v = V(order(1:min(6, end)))
    ch.stage(k) = struct('mn', v.mn, 'psi', v.psi, 'KHb', K);
    try, res = gbd.run(reg, 'Choice', ch); catch e, fprintf('   %s %.2f m %g psi %g: %s\n', id, K, v.mn, v.psi, e.message); res = []; end
    if ~isempty(gbd.arch.parts(res).arch), break, end
    fprintf('   %s %.2f m %g psi %g gives no design\n', id, K, v.mn, v.psi); res = [];
end
if isempty(res), fprintf('\n@@ K %s %.2f: none of %d widths and modules gives a design\n', id, K, numel(V)); return, end
t = tic; res = gbd.size.settle(res); say(id, K, 'settled', res); a = toc(t);
t = tic; S = gbd.tools.cad.sizedDesign(res, struct('coupling', 'auto', 'mount', 'auto'), stop);
x = gbd.tools.cad.withDetail(res, S); g = say(id, K, 'sized', x);
get = @(n) sum([0, g(ismember({g.id}, n)).drawn]);
teeth = get({'own', 'gears', 'planets', 'ring'});
fprintf(['\n@@ K %s %.2f held %d total %.2f teeth %.2f carriers %.2f housing %.2f rest %.2f | before sizing %.2f | %s + %s | ' ...
    'settle %.0f s, size %.0f s\n'], id, K, S.held, S.mass(2), teeth, get('carrier'), get('housing'), S.mass(2) - teeth - get({'carrier', 'housing'}), ...
    S.mass(1), took(S, 'coupling'), took(S, 'mount'), a, toc(t));
w = S.walls(S.walls.there > 0, :); names = gbd.calc.housingfea.zoneNames(); names = names(S.walls.there > 0);
fprintf('   walls %s\n', strjoin(arrayfun(@(i) sprintf('%s %g mm by %s %s %s %s;', names{i}, w.after(i), w.why{i}, w.load{i}, w.a{i}, w.b{i}), 1:height(w), 'UniformOutput', false)));
q = S.limits; f = q.after ./ q.limit; f(strcmp(q.sense, 'min')) = 1 ./ f(strcmp(q.sense, 'min')); [f, o] = sort(f, 'descend');
fprintf('   use %s\n', strjoin(arrayfun(@(i) sprintf('%s %s %s %.4f;', q.id{o(i)}, q.a{o(i)}, q.b{o(i)}, f(i)), 1:numel(o), 'UniformOutput', false)));
try, teethSee(id, K, x, S); catch e, fprintf('   seen: %s\n', e.message); end
end

function teethSee(id, K, x, S)
% Per mesh of the planets what the teeth of the sized design see [um], and what class 4 of ISO 1328-1 allows the two gears.
crown = 0; if S.took > 0, crown = S.steps.crown_um(S.took); end
F = gbd.calc.housingfea.sizingRun(x, S.walls.after.', 2); P = gbd.arch.parts(x); s = P.planetary(end);
fh = @(z) subsref(gbd.std.iso1328.flank(s.m * z, s.m, s.b, 4), substruct('.', 'f_Hb'));
fprintf('   seen %s %.2f: f_Hb of class 4 sun %.1f planet %.1f ring %.1f um\n', id, K, fh(s.zs), fh(s.zp), fh(s.zr));
for j = [1 3]
    p = F.planets(j); if isempty(p.X), continue, end
    M = p.M; over = M(1).over; f = gbd.calc.housingfea.planetTilt(p.X, crown / over);
    for k = 1:numel(M)
        own = gbd.calc.housingfea.ownTilt(M(k).KHb, M(k).w, M(k).c); all = own + gbd.calc.housingfea.runIn(f(k), own, over);
        n = @(C) gbd.calc.housingfea.crownedLoad(all, M(k).w, M(k).c, C);
        fprintf(['@@ seen %s %.2f sense %d %s: rated %.3f SH %.4f SF %.3f w %.1f N/mm c %.2f own %.2f um tilt %.2f um crown %.1f over %.2f | ' ...
            'K with crown %.3f without %.3f allowed %.3f\n'], id, K, (j + 1) / 2, char(string(p.mate{k})), M(k).KHb, M(k).SH, M(k).SF, M(k).w, M(k).c, own, f(k), ...
            crown, over, n(crown / over), n(0), gbd.calc.housingfea.allowedK(M(k).KHb, M(k).SH, M(k).SF, x.R.in.SH_min, x.R.in.SF_min));
    end
end
end

function t = took(S, name)
t = 'none';
if S.took > 0 && ismember(name, S.steps.Properties.VariableNames), t = char(string(S.steps.(name)(S.took))); end
end

function g = say(id, K, state, res)
% The last planet stage and the groups of masses of a design.
P = gbd.arch.parts(res); g = gbd.cad.designMass(res, gbd.calc.shared.designPlan(res)); 
fprintf('   %s %.2f %s: %s, drawn %.2f kg:%s\n', id, K, state, P.arch, g.drawn, sprintf(' %s', strjoin(arrayfun(@(x) sprintf('%s %.2f', x.id, x.drawn), g.groups, 'UniformOutput', false))));
if ~isempty(P.planetary)
    s = P.planetary(end); d = s.m * min(s.zs, s.zp); planned = s.in.f.KHb;
    fprintf('   %s %.2f %s: zs %d zp %d zr %d N %d m %g b %g b/d %.3f planned K %.3f SH_min %g\n', id, K, state, s.zs, s.zp, s.zr, s.N, s.m, s.b, s.b / d, planned, s.in.SH_min);
end
g = g.groups;
end
