function olcutB(varargin)
% Working file, not part of the app: one engine sized and settled, its smallest margins (numbers only).
k = gbd.audit.criteria();
for id = varargin
    t = tic;
    try
        res = gbd.size.run(gbd.accept.inputsOf(id{1}));
        if ~res.ok, fprintf('@@ B %s no design (%.0f s)\n', id{1}, toc(t)); continue, end
        P = gbd.cad.partPlan(res);
        m = gbd.cad.designMass(res, P);
        fprintf('@@ B %s mass %.3f kg arch %s span %.1f %.0f s\n', id{1}, m.drawn, char(res.arch), res.R.in.prop_span, toc(t));
        for p = reshape(gbd.arch.parts(res).planetary, 1, [])
            s = p.ref;
            fprintf('@@ P %s ds %.2f dp %.2f dr %.2f b %.2f m %.3g\n', id{1}, s.ds, s.dp, s.dr, s.b, s.m);
        end
        tier = 'final';
        if isempty(ver('pde')), tier = 'fast'; end
        A = gbd.audit.run(res, struct('tier', tier));
        r = A.rows([A.rows.blocking] & ~isnan([A.rows.margin]));
        [~, order] = sort([r.margin]);
        for n = 1:min(8, numel(order))
            q = r(order(n));
            of = k(strcmp({k.id}, q.id));
            fprintf('@@ C %s %s [%s] %s value %.4g limit %.4g margin %+.3f %s (%s)\n', id{1}, q.id, of(1).state, ...
                q.state, q.value, q.limit, q.margin, q.check_en, q.part_en);
        end
        c = A.counts;
        fprintf('@@ N %s tier %s pass %d cured %d fail %d open %d info %d, %.0f s\n', id{1}, tier, c.pass, c.cured, c.fail, ...
            c.not_evaluated, c.info, toc(t));
        for q = reshape(A.K, 1, [])
            fprintf('@@ K %s %s KHb %.3f->%.3f SH %.3f SF %.3f\n', id{1}, q.name_en, q.assumed, q.K, q.SH, q.SF);
        end
    catch err
        fprintf('@@ X %s: %s\n', id{1}, strrep(getReport(err, 'extended', 'hyperlinks', 'off'), newline, ' | '));
    end
end
end
