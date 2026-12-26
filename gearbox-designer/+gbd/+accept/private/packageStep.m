function r = packageStep(C)
%PACKAGESTEP Every output of the design in one folder, read back against its list.
%   The package of the app (gbd.prod.writePackage) with what the steps before have given: the
%   design, its parts, the production plan and the calculations. The quick check, which the app
%   makes after every design, is made here for the state of the steps and the failure analysis.
%   CATIA is not started, so its models are skipped with their reason. Reports stand in it as web
%   pages; whether they print is the matter of the steps that write them. An entry per file with
%   a problem, one per output that is not in it and one for all the others.

say = @gbd.calc.shared.say;
D = struct('res', C.got.design, 'plan', [], 'production', [], ...
    'project', projectOf(C), 'calcs', struct('entry', {}, 'spec', {}, 'in', {}, 'out', {}));
design = C.engine;
if isfield(C.got, 'cad_plan')
    D.plan = C.got.cad_plan;
    design = D.plan.design_line;
end
if isfield(C.got, 'production_plan')
    D.production = C.got.production_plan;
end
for x = calcRuns(C)
    if ~any(strcmp(arrayfun(@(c) c.entry.id, D.calcs, 'UniformOutput', false), x.entry.id))
        D.calcs(end + 1) = struct('entry', x.entry, 'spec', x.entry.calc(), 'in', x.in, 'out', x.out);
    end                                    % the page holds one calculation of a tool
end
shell = gbd.accept.DesignShell(D.res, gbd.audit.run(D.res));
D.status = @() gbd.status.now(shell);
D.failures = @() gbd.failure.now(shell);
L = gbd.prod.packageItems(D, C.lang);
w = gbd.prod.writePackage(C.folder, L, struct('lang', C.lang, 'design', design));
items = gbd.accept.item();
for e = reshape(w.errors, 1, [])
    items(end + 1) = gbd.accept.item(say('accept_package_error'), 'error', errorText(e{1})); %#ok<AGROW>
end
for c = w.checks(strcmp({w.checks.state}, 'finding'))
    items(end + 1) = gbd.accept.item({c.label_tr, c.label_en}, 'error', {c.reason_tr, c.reason_en}); %#ok<AGROW>
end
for s = w.rows(strcmp({w.rows.state}, 'skipped'))
    name = strjoin([{s.folder}, repmat({s.file}, 1, ~isempty(s.file))], '/');
    items(end + 1) = gbd.accept.item({name, name}, 'skipped', {s.reason_tr, s.reason_en}); %#ok<AGROW>
end
items(end + 1) = gbd.accept.item(say('accept_package_files'), 'ok', say('accept_package_text', ...
    nnz(strcmp({w.rows.state}, 'written')), nnz(strcmp({w.checks.state}, 'pass'))));
r = gbd.accept.outcome(items, [], [], {fullfile(w.folder, 'icindekiler.csv')});
end
