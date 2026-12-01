function verifyGuide(tc, E)
%VERIFYGUIDE The guide of each trace entry: its six parts, its numbers and its next step.
%   verifyGuide(tc, E) verifies with the test case tc, for each trace entry of E
%   (gbd.trace.Recorder entries in trace order) and each language:
%     - its guide (guide_tr, guide_en) has the six parts purpose, method, design,
%       meaning, next and assumptions in this order, none empty, each item a text;
%     - the numbers of its part 'design' are the entry's: in each relation (a line after
%       the first of an item, "lead = expression = substituted = result unit") the
%       result of a lead that names a row of the entry is that row's value in the number
%       format of the language (gbd.ui.fmt), and every number of a substituted part is
%       the value of a row or of a check, the result of a relation before it or a
%       number the relation writes in its symbols (a constant such as 2000);
%     - its part 'next' names the id of an entry after it in E, or says that the step
%       is the last ("son adım", "last step").
%
%   Shared helper of the tests (not a test itself).

E = reshape(E, 1, []);
ids = {E.id};
parts = {'purpose', 'method', 'design', 'meaning', 'next', 'assumptions'};
for k = 1:numel(E)
    e = E(k);
    for lang = {'tr', 'en'}
        g = e.(['guide_' lang{1}]);
        what = [e.id ' ' lang{1}];
        tc.assertEqual(fieldnames(g)', parts, what);
        for p = parts
            tc.verifyNotEmpty(g.(p{1}), [what ': ' p{1}]);
            tc.verifyTrue(all(cellfun(@(x) ischar(x) && ~isempty(strtrim(x)), g.(p{1}))), [what ': ' p{1}]);
        end
        verifyNumbers(tc, e, g.design, lang{1}, what);
        txt = strjoin(g.next, ' ');
        named = cellfun(@(id) ~isempty(regexp(txt, ['(?<![\w.])' regexptranslate('escape', id) '(?![\w.])'], ...
            'once')), ids(k + 1:end));
        tc.verifyTrue(any(named) || contains(txt, {'son adım', 'last step'}), [what ': ' txt]);
    end
end
end

function verifyNumbers(tc, e, design, lang, what)
% The numbers of the relations of the part 'design' are those of the entry.
rows = [e.inputs.name, e.inputs.value; e.outputs.name, e.outputs.value];
known = {};
for r = 1:size(rows, 1)
    known = [known, numberTexts(rows{r, 2}, lang)]; %#ok<AGROW>
end
for c = reshape(e.checks, 1, [])
    known = [known, numberTexts(c.value, lang), numberTexts(c.limit, lang)]; %#ok<AGROW>
end
for item = design
    lines = strsplit(item{1}, newline);
    for line = lines(2:end)
        s = line{1};
        seg = strsplit(s, ' = ');
        tc.verifyGreaterThanOrEqual(numel(seg), 3, [what ': ' s]);
        if numel(seg) < 3
            continue
        end
        result = numbersIn(seg{end}, lang);
        tc.verifyNotEmpty(result, [what ': ' s]);
        if isempty(result)
            continue
        end
        k = find(strcmp(rows(:, 1), seg{1}), 1, 'last');
        if ~isempty(k) && (isnumeric(rows{k, 2}) || islogical(rows{k, 2}))
            tc.verifyEqual(result{1}, gbd.ui.fmt(double(rows{k, 2}), lang), [what ': ' s]);
        end
        constants = {};
        for j = 2:numel(seg) - 1
            if hasSymbol(seg{j})
                constants = [constants, numbersIn(seg{j}, lang)]; %#ok<AGROW>
            end
        end
        for j = 2:numel(seg) - 1
            if ~hasSymbol(seg{j})
                x = numbersIn(seg{j}, lang);
                unknown = x(~ismember(x, [known, constants]));
                tc.verifyEmpty(unknown, [what ': ' s]);
            end
        end
        known{end + 1} = result{1}; %#ok<AGROW>
    end
end
end

function c = numberTexts(x, lang)
% Each number of a value in the format of lang; none for a text.
c = {};
if (isnumeric(x) || islogical(x)) && ~isempty(x)
    c = arrayfun(@(v) gbd.ui.fmt(double(v), lang), x(:)', 'UniformOutput', false);
end
end

function x = numbersIn(s, lang)
% The numbers of a text in the format of lang, the symbols (and the digits of their
% subscripts) left out.
s = regexprep(s, gbd.trace.symbolPattern(), ' ');
if strcmp(lang, 'tr')
    x = regexp(s, '-?\d+(?:\.\d{3})*(?:,\d+)?', 'match');
else
    x = regexp(s, '-?\d+(?:,\d{3})*(?:\.\d+)?', 'match');
end
end

function tf = hasSymbol(s)
% A part of a relation written in symbols: a letter that is not of a function name.
s = regexprep(s, '\<(sin|cos|tan|max|min)\>|π|√', '');
tf = ~isempty(regexp(s, '[A-Za-zα-ωΑ-Ω]', 'once'));
end
