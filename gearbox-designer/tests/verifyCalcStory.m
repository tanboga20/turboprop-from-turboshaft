function verifyCalcStory(tc, id, in, out)
%VERIFYCALCSTORY The report of a calculator tells how its result comes about, step by step.
%   verifyCalcStory(tc, id, in, out) makes the document of the calculator id of
%   gbd.tools.catalog for the inputs in and their result out (gbd.report.calcDocument) and
%   verifies: it is valid, which compares every formula, filled with the numbers the report
%   shows, with the row it leads to; no formula is left out; every check is explained; both
%   languages have a page without an error.
%
%   Shared helper of the tests (not a test itself).

T = gbd.tools.catalog();
e = T(strcmp({T.id}, id));
[B, Y] = gbd.report.calcDocument(e, e.calc(), in, out);
tc.assertNotEmpty(Y, [id ' has a story']);
tc.verifyWarningFree(@() gbd.report.doc.validate(B));
rows = {Y.steps.row};
tc.verifyTrue(all(ismember(rows(~cellfun(@isempty, rows)), {out.rows.id})));
kinds = cellfun(@(b) b.kind, B.sections(3).blocks, 'UniformOutput', false);
tc.verifyEqual(nnz(strcmp(kinds, 'formula')), nnz(~cellfun(@isempty, {Y.steps.tpl})));
tc.verifyTrue(all(isfield(Y.meaning, {out.checks.id})));
B.sections(5).blocks = {};                  % the drawings take their time elsewhere
for lang = {'tr', 'en'}
    page = gbd.report.doc.html(B, lang{1});
    tc.verifyEmpty(regexp(page, '<p class="error">', 'once'), lang{1});
end
end
