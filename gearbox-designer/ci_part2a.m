function ci_part2a()
% probe: every design of the library, its shafts and what the vibration takes
addpath('tests'); if ~isfolder('ci_out'), mkdir('ci_out'); end
fid = fopen(fullfile('ci_out','part2a.txt'),'w','n','UTF-8');
all = {'study_t700', ''; 'ct7_9', ''; 'pt6a_1971', ''; 'case', 'M0'; 'case', 'M2'; 'case', 'M3'; 'case', 'M4'; 'study_t700', 'M3'; 't56_a1', ''};
for c = all'
    try
    if strcmp(c{1}, 'case'), res = designCase(c{2}); else
        reg = gbd.params.Registry(); gbd.lib.applyExample(reg, c{1});
        if ~isempty(c{2}), reg.set('architecture', c{2}); end
        res = gbd.run(reg); end
    z = res.R.sized; fprintf(fid, '\n## %s %s %.3f -> %.3f kg, torsion %s\n', c{:}, z.mass_from, res.R.best.mass.total, mat2str(z.torsion, 4));
    for q = 1:numel(z.table), t = z.table(q); fprintf(fid, '  %s %g/%g -> %g/%g %s\n', t.key, t.from, t.to, strjoin(t.causes)); end
    set = gbd.calc.torsion.designSets(res); p = gbd.calc.defaults(gbd.calc.torsion.spec());
    for f = fieldnames(set.values)', p.(f{1}) = set.values.(f{1}); end
    o = gbd.calc.torsion.compute(p);
    fprintf(fid, '  check %s %s %.4g of %.4g, unsure %s\n  %s\n', o.checks(1).id, o.checks(1).state, o.checks(1).value, o.checks(1).limit, strjoin(o.unsure), o.summary_en);
    for r = o.rows(startsWith({o.rows.id}, {'vib', 'share', 'distance'})), fprintf(fid, '  %s %.5g | %s\n', r.id, r.value, r.method_en); end
    for r = reshape(z.running, 1, []), fprintf(fid, '  brg %s class %s>%s seat %s>%s hold %.3g>%.3g S %g>%g needed %.3g T %.0f\n', r.key, r.from, r.class, r.seat_from, r.seat, r.hold, r.S, r.needed, max(r.T)); end
    set = gbd.calc.thermal.designSets(res); p = gbd.calc.defaults(gbd.calc.thermal.spec());
    for f = fieldnames(set(1).values)', p.(f{1}) = set(1).values.(f{1}); end
    o = gbd.calc.thermal.compute(p);
    for k = o.checks, fprintf(fid, '  th %s %s %.4g of %.4g | %.180s\n', k.id, k.state, k.value, k.limit, k.reason_en); end
    catch e, fprintf(fid, 'FAILED %s\n', getReport(e, 'basic')); end
end
fclose(fid); type(fullfile('ci_out','part2a.txt'));
end
