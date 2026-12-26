function settledList(tc, res, engine)
%SETTLEDLIST The list of the arrangements of a settled design is of one kind.
%   settledList(tc, res, engine) verifies on the test case tc: the arrangement shown is number 1 with the mass
%   that is shown. The others were calculated at their temperatures too and follow by the masses they have
%   there. One without a design has no place and no mass, and its reason in both languages.

C = reshape(res.candidates, 1, []);
shown = strcmp({C.code}, res.arch);
tc.verifyEqual([C(shown).rank], 1, engine);
tc.verifyEqual([C(shown).mass], gbd.arch.massOf(res.R.best), 'AbsTol', 1e-9, engine);
others = C(~shown & ~isnan([C.rank]));
[ranks, order] = sort(reshape([others.rank], 1, []));
others = others(order);
tc.verifyEqual(ranks, 2:numel(others) + 1, engine);
for c = others
    tc.verifyEqual(c.status, 'ranked', [engine ' ' c.code]);
    tc.verifyTrue(all(isfield(c.R.sized, {'least', 'grades'})), [engine ' ' c.code]);
    tc.verifyEqual(c.mass, gbd.arch.massOf(c.R.best), 'AbsTol', 1e-9, [engine ' ' c.code]);
end
holding = others(arrayfun(@(c) c.R.sized.holds, others));
if res.R.sized.holds
    tc.verifyTrue(issorted([C(shown).mass, holding.mass]), engine);
end
for c = C(strcmp({C.status}, 'failed'))
    tc.verifyTrue(isnan(c.rank) && isnan(c.mass) && isempty(c.R), [engine ' ' c.code]);
    tc.verifyNotEmpty(c.reason_tr, [engine ' ' c.code]);
    tc.verifyNotEmpty(c.reason_en, [engine ' ' c.code]);
end
end
