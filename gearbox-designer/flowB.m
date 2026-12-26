function flowB()
% Working file: one design through the page and the ladder with its gaps.
res = designCase('M1');
try
    t = tic;
    res = gbd.size.withRunning(res);
    for x = res.R.sized.running
        fprintf('@@ gap %s [%s] %s\n', x.key, num2str(x.seat_gap, '%.1f '), x.class);
    end
    fprintf('@@ running %.0f s\n', toc(t));
    res.detail = struct('coupling', 'spline', 'mount', 'straddle');
    sets = gbd.calc.housingfea.designSets(res);
    for k = 3
        in = withSet(gbd.calc.housingfea.spec(), sets(k));
        in.h_mm = 30;
        out = gbd.calc.housingfea.compute(in);
        for r = out.rows
            if ~isempty(regexp(r.id, '^(f|fl|fw|KHb|SH|SF|SHw|SFw|crown|helix)\d*$', 'once')) || contains(r.id, 'SH')
                fprintf('@@ row%d %s %.4g %s\n', k, r.id, r.value, r.unit);
            end
        end
        for c = out.checks
            fprintf('@@ chk%d %s %s %.4g\n', k, c.id, c.state, c.value);
        end
    end
    fprintf('@@ page %.0f s\n', toc(t));
    in = withSet(gbd.calc.housingfea.spec(), sets(1)); in.h_mm = 30;
    c = gbd.calc.housingfea.planetCrown(res, in);
    fprintf('@@ crown um %g ok %d n %d\n', c.um, c.ok, numel(c.mesh));
    for m = c.mesh, fprintf('@@ mesh %s worst %d f %.2f SH %.3f SF %.3f\n', m.mate, m.worst, m.f, m.SH, m.SF); end
    L = gbd.calc.housingfea.ladder(res, struct('h', 30));
    for s = L.steps
        fprintf('@@ step %d %s %s SH %.3f SF %.3f SHw %.3f SFw %.3f um %g teeth %d parts %d tilt %s\n', s.step, s.coupling, s.mount, ...
            s.SH, s.SF, s.SH_w, s.SF_w, s.um, s.teeth, s.parts, jsonencode(s.tilt));
    end
    fprintf('@@ ladder %.0f s\n', toc(t));
    Z = gbd.calc.housingfea.sizeHousing(res, struct('teeth', true, 'until', 'model', 'h', 30));
    fprintf('@@ housing ok %d, %.0f s\n', Z.ok, toc(t));
catch err
    fprintf('@@ X %s\n', strrep(getReport(err, 'extended', 'hyperlinks', 'off'), newline, ' | '));
end
end
