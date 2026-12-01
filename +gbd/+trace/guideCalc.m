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
%   format of lang ('tr' or 'en'; gbd.ui.fmt, five significant digits), a value in
%   degrees followed by °, a negative one in parentheses. The line reads
%     lead = expression = substituted = result unit
%   the result being the value of the row lead, or f(v) for a quantity computed on the
%   way, which V then holds for the lines after it; the substituted part is left out
%   when it reads as the result. For a row, f(v) must give the row's value within a
%   relative 1e-9: a relation whose numbers would not compute the value shown (the rows
%   of values entered by hand against the parameter model) is left out, never shown. A
%   line is also left out when V lacks a symbol of its expression that has an
%   underscore, when an operand is not one number, or when its result is not one finite
%   number (no design selected); an item left without a line is left out too. The tests
%   pin the relations of the study's and of the coaxial case's entries (GuideTest), so
%   a relation written wrong shows as one left out.
%   out is a 1xn cell row of the items: the label, then each line after a newline.

tr = strcmp(lang, 'tr');
out = cell(1, 0);
for k = 1:numel(items)
    it = items{k};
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
if any(~known & contains(tok, '_')) || any(cellfun(@(t) ~isscalar(V(t).x), tok(known)))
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
sub = expr;
for i = numel(tok):-1:1
    if known(i)
        sub = [sub(1:at(i) - 1) numText(V(tok{i}), lang) sub(to(i) + 1:end)];
    end
end
res = gbd.ui.fmt(y, lang);
if strcmp(unit, '°')
    res = [res '°'];
elseif ~isempty(unit) && ~strcmp(unit, '–')
    res = [res ' ' unit];
end
if any(known) && ~strcmp(sub, gbd.ui.fmt(y, lang))
    s = [lead ' = ' expr ' = ' sub ' = ' res];
else
    s = [lead ' = ' expr ' = ' res];
end
end

function s = numText(r, lang)
% A value in a substituted relation.
s = gbd.ui.fmt(r.x, lang);
if strcmp(r.u, '°')
    s = [s '°'];
end
if r.x < 0
    s = ['(' s ')'];
end
end
