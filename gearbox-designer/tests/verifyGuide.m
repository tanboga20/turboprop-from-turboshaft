function verifyGuide(tc, E)
%VERIFYGUIDE The guide of each trace entry: its six parts, its numbers and its next step.
%   verifyGuide(tc, E) verifies with the test case tc, for each trace entry of E
%   (gbd.trace.Recorder entries in trace order) and each language:
%     - its guide (guide_tr, guide_en) has the six parts purpose, method, design,
%       meaning, next and assumptions in this order, none empty, each item a text;
%     - the numbers of its part 'design' are the entry's: in each relation (a line after
%       the first of an item, "lead = expression = substituted = result unit") the
%       result of a lead that names a row of the entry is, as text, that row's value with
%       its unit as the guide writes it (gbd.trace.guideNumber, the unit attached), and
%       every number of a substituted part is the
%       value of a row or of a check, the result of a relation before it or a number the
%       relation writes in its symbols (a constant such as 2000); numbers are compared
%       by value, so a thousands separator the English leaves out in the arguments of a
%       function, or a power of ten (7.85·10⁻⁶), reads as the number it is;
%     - its part 'next' names only later entries of E: every id it names (stage<k>, mass
%       or select written as "mass (" or "select (", as an id is followed by its title,
%       and every token of the form word.word, a mistyped id such as layuot.shafts
%       included; an id may end a sentence) is the id of an entry after it; it names at
%       least one, or
%       says that the step is the last ("son adım", "last step"), which only the last
%       entry of its run may say: the last entry of E, or select when arch.select follows
%       it (the end of an architecture run in an automatic run);
%     - every entry whose input rows cite an earlier entry ("iz: <id>" in a source) is
%       named in the part 'next' of that entry, so the data flow the sources state is the
%       one the guides read.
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
        named = namedIds(txt, ids);
        stray = named(~ismember(named, ids(k + 1:end)));
        tc.verifyEmpty(stray, [what ': names no later entry ' strjoin(stray, ', ') ': ' txt]);
        last = contains(txt, {'son adım', 'last step'});
        endsRun = k == numel(E) || (strcmp(e.id, 'select') && strcmp(ids{k + 1}, 'arch.select'));
        tc.verifyTrue(~last || endsRun, [what ': only the last entry of its run is the last step: ' txt]);
        tc.verifyTrue(~isempty(named) || last, [what ': ' txt]);
    end
end
% the flow the sources state is the one the next parts read
for j = 1:numel(E)
    cited = regexp(strjoin(E(j).inputs.source', ' '), 'iz: ([\w.]+)', 'tokens');
    cited = unique(cellfun(@(c) c{1}, cited, 'UniformOutput', false));
    for c = reshape(cited, 1, [])
        i = find(strcmp(ids(1:j - 1), c{1}), 1);
        if isempty(i)
            continue                             % a later entry (select names the design)
        end
        for lang = {'tr', 'en'}
            txt = strjoin(E(i).(['guide_' lang{1}]).next, ' ');
            tc.verifyTrue(ismember(E(j).id, namedIds(txt, ids)), sprintf('%s %s: next names %s, which cites it', ...
                E(i).id, lang{1}, E(j).id));
        end
    end
end
end

function named = namedIds(txt, ~)
% The entry ids a part 'next' names: stage<k>, mass and select before their title, and
% every token of the form word.word, which is an entry id or a mistyped one, never a
% word of the text (the guides write no other such token). An id may be followed by the
% period that ends its sentence.
named = regexp(txt, '(?<![\w.])(stage\d+|[a-z]+\.[a-z]\w*)(?!\w|\.\w)', 'match');
named = unique([named, regexp(txt, '(?<![\w.])(mass|select)(?= \()', 'match')]);
end

function verifyNumbers(tc, e, design, lang, what)
% The numbers of the relations of the part 'design' are those of the entry.
rows = [e.inputs.name, e.inputs.value, e.inputs.unit; e.outputs.name, e.outputs.value, e.outputs.unit];
known = [];
for r = 1:size(rows, 1)
    known = [known, shown(rows{r, 2}, rows{r, 3}, lang)]; %#ok<AGROW>
end
for c = reshape(e.checks, 1, [])
    known = [known, shown(c.value, '', lang), shown(c.limit, '', lang)]; %#ok<AGROW>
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
        if ~isempty(k) && (isnumeric(rows{k, 2}) || islogical(rows{k, 2})) && isscalar(rows{k, 2})
            tc.verifyEqual(seg{end}, gbd.trace.guideNumber(double(rows{k, 2}), lang, 'Unit', rows{k, 3}, ...
                'Attach', true), [what ': ' s]);
        end
        constants = [];
        for j = 2:numel(seg) - 1
            if hasSymbol(seg{j})
                constants = [constants, numbersIn(seg{j}, lang)]; %#ok<AGROW>
            end
        end
        pool = [known, constants];
        for j = 2:numel(seg) - 1
            if ~hasSymbol(seg{j})
                x = numbersIn(seg{j}, lang);
                unknown = x(arrayfun(@(y) ~any(abs(pool - y) <= 1e-12 * max(1, abs(y))), x));
                tc.verifyEmpty(unknown, [what ': ' s]);
            end
        end
        known(end + 1) = result(1); %#ok<AGROW>
    end
end
end

function x = shown(v, unit, lang)
% The values of v as the guide writes them (gbd.trace.guideNumber), read back; none for
% a text.
x = [];
if (isnumeric(v) || islogical(v)) && ~isempty(v)
    v = double(v(:)');
    v = v(isfinite(v));
    x = arrayfun(@(y) numbersIn(gbd.trace.guideNumber(y, lang, 'Unit', unit), lang), v);
end
end

function x = numbersIn(s, lang)
% The numbers of a text in the format of lang, the symbols (and the digits of their
% subscripts) left out; a mantissa times a power of ten (7,85·10⁻⁶) is one number.
s = regexprep(s, gbd.trace.symbolPattern(), ' ');
s = regexprep(s, '(?<![\w)])−(?=\d)', '-');          % a sign, not the operator of a relation
if strcmp(lang, 'tr')
    num = '-?\d+(?:\.\d{3})*(?:,\d+)?';
else
    num = '-?\d+(?:,\d{3})*(?:\.\d+)?';
end
tok = regexp(s, ['(' num ')(·10[⁻]?[⁰¹²³⁴⁵⁶⁷⁸⁹]+)?'], 'tokens');
x = zeros(1, numel(tok));
for k = 1:numel(tok)
    m = tok{k}{1};
    if strcmp(lang, 'tr')
        m = strrep(strrep(m, '.', ''), ',', '.');
    else
        m = strrep(m, ',', '');
    end
    x(k) = str2double(m);
    if numel(tok{k}) > 1 && ~isempty(tok{k}{2})
        x(k) = x(k) * 10^tenPower(tok{k}{2});
    end
end
end

function p = tenPower(s)
% The power of ten written in superscript characters after '·10'.
s = extractAfter(s, '·10');
digits = '⁰¹²³⁴⁵⁶⁷⁸⁹';
v = arrayfun(@(c) find(digits == c, 1) - 1, s(s ~= '⁻'));
p = polyval(v, 10);
if any(s == '⁻')
    p = -p;
end
end

function tf = hasSymbol(s)
% A part of a relation written in symbols: a letter that is not of a function name.
s = regexprep(s, '\<(sin|cos|tan|max|min)\>|π|√', '');
tf = ~isempty(regexp(s, '[A-Za-zα-ωΑ-Ω]', 'once'));
end
