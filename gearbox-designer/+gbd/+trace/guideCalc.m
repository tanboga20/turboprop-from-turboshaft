function out = guideCalc(V, items, lang)
%GUIDECALC The relations of a trace guide with the numbers of the design substituted.
%   out = gbd.trace.guideCalc(V, items, lang)
%
%   V holds the values of the entry's rows (gbd.trace.guideValues). items is a cell, one
%   element per item of the part 'design' of a guide (gbd.trace.guide): a cell
%   {label_tr, label_en, line, line, ...}, the label a sentence that says what the lines
%   compute, each line a cell {lead, expression, f} or {lead, expression, f, unit}:
%     lead        the symbol of the result: the name of a row of the entry, or of a
%                 quantity the step computes on the way (then unit is its unit)
%     expression  the relation in trace symbols (gbd.trace.symbolPattern), products
%                 written with '·', arguments separated by ', ' ('; ' in Turkish, where
%                 the comma is the decimal sign), e.g. '2000·T_design/d_1'
%     f           a function of v that computes the result, v(name) being the value of
%                 a symbol of V, e.g. @(v) 2000 * v('T_design') / v('d_1')
%   A number of the expression is written with a decimal point; Turkish writes it with a
%   comma. Each symbol of the expression that V holds is replaced by its value in the number
%   format of lang ('tr' or 'en'; gbd.trace.guideNumber, five significant digits), a value
%   in degrees followed by °, a negative one in parentheses; in English a value in the
%   argument list of a function (min, max, sin, ...) is written without its thousands
%   separator, so that the comma between the arguments stays unambiguous. The line reads
%     lead = expression = substituted = result unit
%   the result being the value of the row lead, or f(v) for a quantity computed on the
%   way, which V then holds for the lines after it; the substituted part is left out
%   when it reads as the result. The result is written by gbd.trace.guideNumber with its
%   unit attached (%0,22 in Turkish, 0.22 % in English). For a row, f(v) must give the
%   row's value within a relative 1e-9: a relation whose numbers would not compute the
%   value shown (the rows of values entered by hand against the parameter model) is left
%   out, never shown. A line is also left out when V lacks a symbol of its expression
%   that has a subscript or the tag of a stage (F_t1, N,2), when an operand is not one
%   number, or when its result is not one finite number (no design selected); an item
%   left without a line is left out too.
%   The expression and f are written independently: f decides whether the line is
%   shown, the expression is what the reader follows. The tests check both: GuideTest
%   pins the relations each entry of the example, of the coaxial case and of the case of
%   M2 shows (a wrong f leaves its line out) and evaluates the substituted part of every
%   line against its
%   result (a wrong expression computes another number).
%   A sentence of the part that says where values come from that no relation here
%   computes is an item marked as one: a struct with the fields tr and en, struct('tr',
%   '...', 'en', '...'), kept as it is. A cell item of its labels alone is a heading
%   without a line and is left out like any item left without a line.
%   out is a 1xn cell row of the items: the label, then each line after a newline.

tr = strcmp(lang, 'tr');
out = cell(1, 0);
for k = 1:numel(items)
    it = items{k};
    if isstruct(it)                         % a sentence marked as one: nothing to substitute
        out{end + 1} = gbd.ui.byLang(lang, it.tr, it.en); %#ok<AGROW>
        continue
    end
    lines = cell(1, 0);
    for j = 3:numel(it)
        s = lineText(V, it{j}, lang, tr);
        if ~isempty(s)
            lines{end + 1} = s; %#ok<AGROW>
        end
    end
    if ~isempty(lines)
        out{end + 1} = strjoin([it(2 - tr), lines], newline); %#ok<AGROW>
    end
end
end

function s = lineText(V, spec, lang, tr)
% One relation with its numbers; '' when it cannot be written for this entry.
s = '';
[lead, expr, f] = spec{1:3};
unit = '';
if numel(spec) > 3
    unit = spec{4};
end
if tr                                       % the Turkish signs, each as long as the English
    expr = regexprep(strrep(expr, ', ', '; '), '(?<=\d)\.(?=\d)', ',');
end
[tok, at, to] = regexp(expr, gbd.trace.symbolPattern(), 'match', 'start', 'end');
known = cellfun(@(t) isKey(V, t), tok);
if any(~known & contains(tok, {'_', ','})) || any(cellfun(@(t) ~isscalar(V(t).x), tok(known)))
    return
end
v = @(name) V(name).x;
if isKey(V, lead)
    r = V(lead);
    y = r.x;
    if isempty(unit)
        unit = r.u;
    end
    if ~isscalar(y) || ~isfinite(y)
        return
    end
    if ~isempty(f) && ~(abs(f(v) - y) <= 1e-9 * max(1, abs(y)))
        return                                  % the relation does not give the row's value
    end
else
    y = f(v);
    if ~isscalar(y) || ~isfinite(y)
        return
    end
    V(lead) = struct('x', y, 'u', unit);
end
args = inArguments(expr);
sub = expr;
for i = numel(tok):-1:1
    if known(i)
        sub = [sub(1:at(i) - 1) numText(V(tok{i}), lang, args(at(i))) sub(to(i) + 1:end)];
    end
end
res = gbd.trace.guideNumber(y, lang, 'Unit', unit, 'Attach', true);
if any(known) && ~strcmp(sub, gbd.trace.guideNumber(y, lang, 'Unit', unit))
    s = [lead ' = ' expr ' = ' sub ' = ' res];
else
    s = [lead ' = ' expr ' = ' res];
end
end

function s = numText(r, lang, plain)
% A value in a substituted relation; plain: in the argument list of a function.
s = gbd.trace.guideNumber(r.x, lang, 'Unit', r.u, 'Plain', plain);
if strcmp(r.u, '°')
    s = [s '°'];
end
if r.x < 0
    s = ['(' s ')'];
end
end

function in = inArguments(expr)
% For each character of expr, whether it lies in the argument list of a function: in
% parentheses that follow a name of letters (min(…), max(…), cos(…)).
in = false(1, numel(expr));
stack = false(1, 0);
for j = 1:numel(expr)
    c = expr(j);
    if c == '('
        stack(end + 1) = j > 1 && any(lower(expr(j - 1)) == 'a':'z'); %#ok<AGROW>
    elseif c == ')' && ~isempty(stack)
        stack(end) = [];
    end
    in(j) = any(stack);
end
end
