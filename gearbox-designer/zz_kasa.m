function zz_kasa(id, v)
% Mass with the sized housing at a pitting reserve; prints numbers only.
in = gbd.accept.inputsOf(id); in.set('SH_min', v); t = tic;
res = gbd.size.settle(gbd.run(in)); m = gbd.arch.massOf(res.R.best);
fprintf('KASA %s %.2f settled %.3f kg, %.0f s\n', id, v, m, toc(t));
S = gbd.tools.cad.sizedDesign(res, struct(), @(varargin) []);
fprintf('KASA %s %.2f sized %s kg, held %d, %.0f s\n', id, v, sprintf('%.3f ', S.mass), S.held, toc(t));
L = S.limits;
if istable(L), b = find(L.missed > 0).'; for i = b, fprintf('KASA %s %.2f missed %s\n', id, v, char(string(L.id(i)))); end, end
end
