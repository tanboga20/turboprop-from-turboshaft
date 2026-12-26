function zz_tpe(engine)
% The oil of one engine whose housing was sized: its part plan is kept, its outlets are listed (temporary look).
if ~isfolder('ci_out'), mkdir('ci_out'); end
addpath('tests');
f = fopen(fullfile('ci_out', ['tpe_' engine '.txt']), 'w', 'n', 'UTF-8'); done = onCleanup(@() fclose(f));
try
    t = tic;
    reg = gbd.params.Registry();
    gbd.lib.applyExample(reg, engine);
    res = gbd.size.settle(gbd.run(reg));
    fprintf(f, 'settled %.2f kg %.0f s\n', gbd.arch.massOf(res.R.best), toc(t));
    z = res.R.sized;
    fprintf(f, 'growth %g D_z %.1f least %s\n', z.sump, res.R.best.env.D_z, jsonencode(z.least));
    own = gbd.calc.shared.oneDesign(res);
    fprintf(f, 'from nothing %g, narrower by one %.2f mm too high\n', gbd.cad.oil.sumpRoom(own), shortWith(own, -1));
    fprintf(f, 'cost of the growth %.3f kg housing\n', housingAt(own, 0) - housingAt(own, -z.sump));
    for q = gbd.size.sentences(z, 'tr'), fprintf(f, 's %s\n', q{1}); end
    S = gbd.tools.cad.sizedDesign(res, struct('coupling', 'auto', 'mount', 'auto'));
    res = gbd.tools.cad.withDetail(res, S);
    fprintf(f, 'sized %.2f kg %.0f s held %d\n', gbd.arch.massOf(res.R.best), toc(t), S.held);
    x = gbd.size.withRunning(gbd.calc.shared.oneDesign(res));
    P = gbd.cad.partPlan(x);
    lube = gbd.cad.oil.supply(x);
    Y = gbd.cad.oil.system(P, lube);
    fprintf(f, 'short %.2f D_z %.1f growth %g\n', gbd.cad.oil.system(P, lube, struct('sump', true)).short, x.R.best.env.D_z, x.R.sized.sump);
    fprintf(f, 'sized: cost of the growth %.3f kg housing\n', housingAt(x, 0) - housingAt(x, -x.R.sized.sump));
    for q = Y.findings, fprintf(f, 'F %s | %s\n', q.code, q.msg_en); end
    for p = Y.ports, fprintf(f, 'p %-16s %s at %s d %.0f\n', p.id, p.kind, mat2str(round(p.at, 1)), p.d_mm); end
    for w = reshape(Y.windows, 1, []), fprintf(f, 'w %s\n', jsonencode(rmfield(w, 'outline'))); end
catch err
    fprintf(f, 'ERR %s\n', strrep(getReport(err, 'extended', 'hyperlinks', 'off'), newline, ' / '));
end
end

function mm = shortWith(res, grown)
res.R.best.env.D_z = res.R.best.env.D_z + grown;
P = gbd.cad.partPlan(res, struct('sweep', false, 'bearings', rmfield(gbd.maint.bearings(res), 'own')));
mm = gbd.cad.oil.system(P, gbd.cad.oil.supply(res), struct('sump', true)).short;
end

function m = housingAt(res, grown)
res.R.best.env.D_z = res.R.best.env.D_z + grown;
P = gbd.cad.partPlan(res, struct('sweep', false, 'bearings', rmfield(gbd.maint.bearings(res), 'own')));
m = sum([P.parts(strcmp({P.parts.kind}, 'housing')).mass_kg]);
end
