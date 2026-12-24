function zz_denet(id)
% One library engine: Hesapla, full check, housing sized, full check again.
if ~isfolder('ci_out'), mkdir('ci_out'); end
f = fopen(fullfile('ci_out', [id '.txt']), 'w', 'n', 'UTF-8'); done = onCleanup(@() fclose(f));
t = tic; res = gbd.size.settle(gbd.run(gbd.accept.inputsOf(id)));
if ~res.ok, fprintf(f, '%s NO DESIGN\n', id); return, end
fprintf(f, '#### %s Hesapla %.2f kg, %.0f s\n', id, gbd.arch.massOf(res.R.best), toc(t));
put(f, res);
t = tic; S = gbd.tools.cad.sizedDesign(res, struct('coupling', 'auto', 'mount', 'auto'), @(varargin) false);
res = gbd.tools.cad.withDetail(res, S);
fprintf(f, '#### %s sized %.2f kg, held %d, %.0f s\n', id, gbd.arch.massOf(res.R.best), S.held, toc(t));
put(f, res);
end

function put(f, res)
t = tic;
try
    A = gbd.audit.run(res, struct('tier', 'final'));
catch err
    fprintf(f, 'ERR %s\n', strrep(getReport(err, 'extended', 'hyperlinks', 'off'), newline, ' / ')); return
end
c = A.counts; n = fieldnames(c);
for k = 1:numel(n), fprintf(f, '%s %d  ', n{k}, c.(n{k})); end
fprintf(f, ' %.0f s\n', toc(t));
for r = reshape(A.rows, 1, [])
    if ~ismember(r.state, {'pass', 'info'})
        fprintf(f, '%-13s %-24s bl %d %8.4g / %8.4g %s | %s | %s | %s\n', r.state, r.id, r.blocking, r.value, r.limit, r.unit, r.part_tr, r.check_tr, r.reason_tr);
    end
end
end
