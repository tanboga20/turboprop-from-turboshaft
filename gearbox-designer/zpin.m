function zpin(names, twice, a)
% the box of each engine with its pins; twice: again with inputs disturbed by 1e-12
addpath('tests'); addpath(pwd);
out = 'ci_out'; [~, ~] = mkdir(out);
for name = names
    n = name{1};
    try
        t = tic;
        reg = gbd.accept.inputsOf(n);
        if nargin > 2, reg.set('overhang_mm', a); end
        r = gbd.run(reg);
        A = gbd.agb.list(gbd.agb.defaults(n), r);
        b = gbd.agb.run(r, A);
        fprintf('@@ %s reducer %.3f found %d ok %d %s (%.0f s)\n', n, r.R.best.mass.total, b.found, b.ok, b.msg_en, toc(t));
        if ~b.found
            for c = reshape(b.candidates, 1, []), fprintf('@@   %s %s %s\n', c.id, c.status, c.reason_en); end
            continue
        end
        say(b); for c = b.coupling.checks(~[b.coupling.checks.pass]), fprintf('@@   reducer fails %s before %.3f now %.3f limit %.3f\n', c.code, c.before, c.value, c.limit); end
        C = b.coupling; fprintf('@@   flange %.1f overhang %s push M %.0f F %.0f checks %s key %s\n', C.flange_mm, jsonencode(C.overhang), C.push.M, C.push.F, jsonencode([C.checks.value]), jsonencode(r.R.best.key));
        for f = b.findings, fprintf('@@   finding %s %s\n', f.severity, f.msg_en); end
        fprintf('@@   checks failing: %s\n', strjoin({b.checks(strcmp({b.checks.state}, 'fail')).id}));
        r.agb = b; P = gbd.cad.partPlan(r, struct('agb', true));
        C = cadClashes(P);
        fprintf('@@   plan %d parts %d findings clashes %d\n', numel(P.parts), numel(P.findings), numel(C));
        for c = C, fprintf('@@     %s %s z %.2f area %.2f\n', c.a, c.b, c.z, c.area); end
        for f = P.findings, fprintf('@@     finding %s %s\n', f.code, f.msg_en); end
        res = r; save(fullfile(out, ['pin_' n '.mat']), 'res', 'P');
        if twice
            p = reg.toStruct(); k = 0;
            for f = fieldnames(p).'
                v = p.(f{1});
                if isnumeric(v) && isscalar(v) && isfinite(v) && (v ~= round(v) || abs(v) >= 100)
                    try
                        reg.set(f{1}, v * (1 - 1e-12)); k = k + 1;
                    catch
                    end
                end
            end
            t = tic;
            r2 = gbd.run(reg);
            A2 = gbd.agb.list(gbd.agb.defaults(n), r2);
            for f = {'n_lo', 'n_hi', 'T', 'T_over', 'T_static', 'P', 'M_over', 'D', 'L', 'm'}
                for i = 1:numel(A2), A2(i).(f{1}) = A2(i).(f{1}) * (1 - 1e-12); end
            end
            b2 = gbd.agb.run(r2, A2);
            fprintf('@@   DISTURBED %d inputs, reducer %.9f was %.9f (%.0f s)\n', k, massOf(r2), massOf(r), toc(t));
            say(b2);
            same = isequal(size(b.W.gears), size(b2.W.gears)) && isequal([b.W.gears.z], [b2.W.gears.z]) ...
                && max(abs([b.W.shafts.xy] - [b2.W.shafts.xy])) < 1e-6 && isequal(size(b.mount.bolts), size(b2.mount.bolts)) ...
                && max(abs(b.mount.bolts(:) - b2.mount.bolts(:))) < 1e-6 && max(abs(b.mount.pins.xy(:) - b2.mount.pins.xy(:))) < 1e-6;
            fprintf('@@   same box %d, mass differs by %.3g kg\n', same, b2.mass.total - b.mass.total);
        end
    catch e
        fprintf('@@ %s ERROR %s\n', n, strrep(getReport(e, 'extended', 'hyperlinks', 'off'), newline, ' | '));
    end
end
end

function say(b)
M = b.mount; s = M.slip; D = b.drawn; q = M.pins; w = q.load;
fprintf('@@   takeoff %s %s standoff %g | %d x %s %s S %.2f Sg %.2f slip %.3f cut %.2f F0/FA %.2f\n', b.takeoff.id, b.takeoff.drive, b.standoff, numel(M.kind), M.thread, M.class, M.S, M.S_boss, s.S, s.S_cut, s.F_0 / s.F_A);
fprintf('@@   drawn %.3f estimate %.3f both %.3f known %d\n', D.total, D.estimate, D.both, D.known);
fprintf('@@   pins %s %g x %g h %g t %g R_boss %g', q.state, q.d, q.l, q.h, q.t, q.R_boss);
if ~isempty(w)
    fprintf(' a %.1f F %.0f Fc %.0f shear %.2f press %.2f Sc %.2f | %s %s', w.a, w.F, w.F_c, w.S_shear, w.S_press, w.S_c, strjoin(q.kind), mat2str(round(q.xy, 1)));
end
fprintf('\n');
end

function m = massOf(r)
if isempty(r.R.best), m = NaN; else, m = r.R.best.mass.total; end
end
