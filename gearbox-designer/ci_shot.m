function ci_shot()
% The row of the critical speed in the full check when the housing could spoil it, in both languages, and the numbers.
addpath('tests');
out = fullfile(pwd, 'ci_out');
if ~isfolder(out), mkdir(out); end
res = designCase('M1');
for m = 2 .^ (0:8)
    x = res;
    x.R.in.m_prop = m * res.R.in.m_prop;
    a = gbd.audit.run(x, struct('only', {{'prop_whirl'}}));
    r = gbd.calc.shaft.propWhirl(x);
    fprintf('SHOT mass x %d: %s n_fwd %.0f n_lim %.0f n_sure %.0f\n', m, a.rows.state, r.n_fwd, r.n_lim, r.n_sure);
    if strcmp(a.rows.state, 'not_evaluated'), break; end
end
fprintf('SHOT %s\nSHOT %s\n', a.rows.reason_tr, a.rows.reason_en);
A = auditSample('pass');
at = strcmp({A.rows.id}, 'prop_whirl');
fprintf('SHOT rows with the id: %d\n', nnz(at));
for n = reshape(intersect(fieldnames(A.rows), fieldnames(a.rows)), 1, [])
    A.rows(at).(n{1}) = a.rows.(n{1});
end
ctx = StubContext();
ctx.Result = res;
ctx.Check = A;
for lang = {'tr', 'en'}
    ctx.Lang = lang{1};
    f = uifigure('Position', [40 40 1160 720]);
    p = uipanel(uigridlayout(f, [1 1], 'Padding', [0 0 0 0]), 'BorderType', 'none');
    P = gbd.tools.design.AuditPage(p, ctx);
    shown(P, true);
    body = string(P.Rows.Body);
    for row = regexp(body, '<tr[^>]*data-row="[^"]*".*?</tr>', 'match')
        if ~contains(row, 'data-row="prop_whirl"')
            body = replace(body, row, "");
        end
    end
    P.Rows.Body = char(body);
    drawnow
    pause(4)
    exportapp(f, fullfile(out, ['whirl_' lang{1} '.png']));
    delete(f);
end
end
