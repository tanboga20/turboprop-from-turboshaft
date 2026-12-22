function timing()
gbd_setup(); addpath('tests');
gbd.tools.catalog(); gbd.params.definitions(); gbd.ui.str('ui_title', 'tr');
t = tic; T = gbd.terms.list(); fprintf('@@ list %d: %.2f s\n', numel(T), toc(t));
t = tic; D = gbd.terms.windowData(); fprintf('@@ window data %.2f s\n', toc(t));
t = tic; s = jsonencode(D); fprintf('@@ json %.2f s, %d letters\n', toc(t), numel(s));
fid = fopen('window.json', 'w', 'n', 'UTF-8'); fprintf(fid, '%s', s); fclose(fid);
P = gbd.calc.gearpair.spec(); in = gbd.calc.defaults(P); out = gbd.calc.gearpair.compute(in);
for k = 1:2, t = tic; L = gbd.terms.symbolsOf('calc.gearpair', P, in, out, 'tr'); a = toc(t); D2 = gbd.terms.local(L, 'tr', 'calc.gearpair'); fprintf('@@ symbols of the page %.2f + %.2f s, %d\n', a, toc(t) - a, numel(D2.entries)); end
x = gbd.report.calcHtml(struct('id', 'calc.gearpair', 'title_tr', 'a', 'title_en', 'a'), P, in, out, 'tr'); t = tic; q = gbd.terms.section(x, 'tr', 'calc.gearpair'); fprintf('@@ section of a report of %d letters %.2f s, %d words\n', numel(x), toc(t), numel(regexp(q, '<dt>')));
r = runtests({'tests/TermsTest.m', 'tests/TermsCoverageTest.m'}); disp(table(r));
end
