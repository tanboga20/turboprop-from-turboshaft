classdef StoryTest < matlab.unittest.TestCase
%STORYTEST The stories of the calculators: what their reports say, step by step.
%   A calculator with a story (gbd.calc.<name>.story) is run at its defaults, with every
%   choice of its page and with every input set of the study's design. Each time the report
%   must be valid, which compares every formula with its result; every formula of a
%   complete result must be written; every symbol of a formula must be explained; every
%   check must have its meaning. The headline is a sentence with the state of the result.
%   The inputs are a line each, said where they come from in a few words; what stands under
%   many of them is said once. The tests that calculate much run once per calculator.

    properties (TestParameter)
        id = idsOf(told())          % the calculators with a story
    end

    methods (Test)
        function testNumbersInTheFormulaGiveTheResult(tc, id)
            e = toldOf(id);
            S = e.calc();
            for c = casesOf(S)
                checkReport(tc, e, S, c);
            end
        end

        function testStoriesOfTheStudyDesign(tc, id)
            e = toldOf(id);
            S = e.calc();
            if isempty(S.fromDesign)
                return                          % takes nothing from a design
            end
            sets = S.fromDesign(designCase('M1'));
            for k = 1:min(numel(sets), 4)
                checkReport(tc, e, S, struct('in', withSet(S, sets(k)), 'what', ['design, ' sets(k).label_en]));
            end
        end

        function testEveryCalculatorHasAStory(tc)
            C = gbd.tools.catalog();
            C = C(~cellfun(@isempty, {C.calc}));
            tc.verifyEmpty(setdiff({C.id}, idsOf(told())));
        end

        function testTheHeadlineIsASentence(tc)
            for e = told()
                S = e.calc();
                in = gbd.calc.defaults(S);
                out = e.compute(in);
                B = gbd.report.calcDocument(e, S, in, out);
                line = B.lead{1};
                tc.verifyEqual(line.state, out.headline.state, e.id);
                for lang = {'tr', 'en'}
                    t = line.(['text_' lang{1}]);
                    tc.verifyNotEmpty(regexp(t, '^[A-ZÇĞİÖŞÜ0-9%].*\.$', 'once'), [e.id ': ' t]);
                    tc.verifyFalse(contains(t, out.headline.(['label_' lang{1}])), [e.id ': ' t]);
                    tc.verifyFalse(contains(t, {'_', 'NaN', 'Inf', '%s'}), [e.id ': ' t]);
                end
            end
        end

        function testBadInputLeavesTheQuestionOpen(tc)
            % an invalid input: a valid report whose headline claims nothing
            for e = told()
                S = e.calc();
                numbers = S.inputs(strcmp({S.inputs.type}, 'number'));
                for d = numbers(1:min(end, 6))
                    in = gbd.calc.defaults(S);
                    in.(d.id) = NaN;
                    out = e.compute(in);
                    what = [e.id ' ' d.id];
                    B = gbd.report.calcDocument(e, S, in, out);
                    tc.verifyWarningFree(@() gbd.report.doc.validate(B), what);
                    tc.verifyFalse(contains(B.lead{1}.text_en, 'NaN'), what);
                end
            end
        end

        function testInputsAreShortAndSaidOnce(tc)
            T = gbd.ui.str('tr');
            for e = told()
                S = e.calc();
                in = gbd.calc.defaults(S);
                origins = struct(S.inputs(1).id, struct('kind', 'design', ...
                    'title_tr', 'Miller: en küçük çap, Goodman yorulma', 'title_en', 'Shafts: least diameter, Goodman fatigue'));
                B = gbd.report.calcDocument(e, S, in, e.compute(in), origins);
                inputs = B.sections(2).blocks{2};
                tc.verifyFalse(any(strcmp({inputs.W.type}, 'note')), e.id);
                from = inputs.data(:, strcmp({inputs.W.id}, 'origin'));
                from = unique(cellfun(@(t) t{1}, from, 'UniformOutput', false));
                tc.verifyTrue(all(ismember(from, {T.calcdoc_origin_default, T.calcdoc_origin_empty, ...
                    'tasarımdan (Miller adımı)'})), strjoin([{e.id}; from(:)], ', '));
                page = gbd.report.doc.html(withoutDrawings(B), 'tr');
                key = [extractAfter(e.id, '.') '_src_range'];
                if isfield(T, key)
                    tc.verifyFalse(contains(page, gbd.ui.esc(T.(key))), [e.id ': the range note']);
                end
                tc.verifyLessThanOrEqual(numel(strfind(page, gbd.ui.esc(T.calcdoc_sample))), 0, e.id);
                tc.verifyEmpty(regexp(page, '(?<!\d)0 girdi', 'once'), [e.id ': a count of zero']);
            end
        end
    end
end

% ---------------------------------------------------------------- helpers

function checkReport(tc, e, S, c)
% The report of the calculator e with the inputs of the case c.
what = sprintf('%s (%s)', e.id, c.what);
out = e.compute(c.in);
[B, Y] = gbd.report.calcDocument(e, S, c.in, out);
try
    gbd.report.doc.validate(B);
catch err
    tc.verifyFail([what ': ' err.message]);
    return
end
tc.verifyEmpty(setdiff({out.checks.id}, fieldnames(Y.meaning)), [what ': every check has its meaning']);
tc.verifyEmpty(setdiff(Y.unused, {S.inputs.id}), [what ': unused names inputs']);
rows = {Y.steps.row};
tc.verifyEmpty(setdiff(rows(~cellfun(@isempty, rows)), {out.rows.id}), [what ': the steps lead to rows']);
blocks = B.sections(3).blocks;
heads = cellfun(@(b) strcmp(b.kind, 'text') && strcmp(b.style, 'heading'), blocks);
at = cumsum(heads);                                 % the step of each block
is = cellfun(@(b) strcmp(b.kind, 'formula'), blocks);
formulas = blocks(is);
at = at(is);
whole = isfinite(out.headline.value) && ~any(strcmp({out.checks.state}, 'not_evaluated'));
if whole
    n = nnz(~cellfun(@isempty, {Y.steps.tpl}));
    tc.verifyEqual(numel(formulas), n, [what ': every formula is written']);
end
for k = 1:numel(formulas)
    f = formulas{k};
    if k == 1 || at(k) ~= at(k - 1)
        said = {};                                  % each step explains its symbols
    end
    F = gbd.report.doc.fill(f.tpl, f.values, 'en');
    for u = F.used
        v = f.values(strcmp(f.values(:, 1), u{1}), :);
        if ~isempty(v{1, 4})
            said{end + 1} = u{1}; %#ok<AGROW>
        end
        tc.verifyTrue(any(strcmp(said, u{1})), sprintf('%s: %s is not explained in %s', what, u{1}, f.tpl));
    end
end
page = gbd.report.doc.html(withoutDrawings(B), 'tr');
tc.verifyEmpty(regexp(page, '<p class="error">.*?</p>', 'match', 'once'), what);
end

function B = withoutDrawings(B)
B.sections(5).blocks = {};
end

function C = casesOf(S)
% The defaults and, one at a time, every other choice of the page.
in = gbd.calc.defaults(S);
C = struct('in', in, 'what', 'defaults');
for d = reshape(S.inputs(strcmp({S.inputs.type}, 'choice')), 1, [])
    others = setdiff(d.choices, {char(d.default)}, 'stable');
    for v = others(1:min(end, 5))
        C(end + 1) = struct('in', setfield(in, d.id, v{1}), 'what', [d.id ' = ' v{1}]); %#ok<AGROW,SFLD>
    end
end
end

function C = told()
% The calculators with a story.
C = gbd.tools.catalog();
C = C(~cellfun(@isempty, {C.calc}));
C = C(arrayfun(@(e) ~isempty(which(regexprep(func2str(e.calc), 'spec$', 'story'))), C));
end

function e = toldOf(id)
% One of them.
e = told();
e = e(strcmp(idsOf(e), id));
end

function ids = idsOf(C)
ids = {C.id};
end
