function s = formulaText(n, names, values, lang, mode)
%FORMULATEXT A formula tree (parseFormula) as text or as MathML.
%   s = formulaText(tree, names, values, lang, mode): with values {} the symbols, else
%   their numbers in the format of lang; mode 'plain' or 'mathml'. A negative number in a
%   formula stands in parentheses. In MathML a quotient is a fraction and a root covers
%   what is under it, so the parentheses that only group those are left out; a sum of more
%   than seven terms goes on in further lines, so that it stays on the paper.

TERMS = 7;
math = strcmp(mode, 'mathml');
numbers = ~isempty(values);
write = @(m) formulaText(m, names, values, lang, mode);
inner = @(m) formulaText(ungrouped(m), names, values, lang, mode);
switch n.op
    case 'num'
        s = tag('mn', gbd.ui.fmt(str2double(n.text), lang, 'Significant', 15), math);
    case 'pi'
        s = tag('mi', 'π', math);
    case 'sym'
        if ~numbers
            s = symbolOf(n.text, lang, mode);
            return
        end
        x = values{strcmp(names, n.text)};
        s = gbd.ui.fmt(x, lang);
        if isnan(x)
            s = '—';
        end
        s = tag('mn', s, math);
        if x < 0
            s = bracketed('(', s, math);
        end
    case 'neg'
        s = [tag('mo', '−', math) write(n.args{1})];
    case 'sum'
        s = write(n.args{1});
        lines = {};
        for k = 2:numel(n.args)
            if math && mod(k - 1, TERMS) == 0       % the next line of a long sum
                lines{end + 1} = s; %#ok<AGROW>
                s = '';
            end
            sign = '+';
            if n.text(k) == '-'
                sign = '−';
            end
            if ~math
                sign = [' ' sign ' ']; %#ok<AGROW>
            end
            sign = tag('mo', sign, math);
            if isempty(s)                           % at the start of a line it keeps its space
                sign = strrep(sign, '<mo>', '<mo form="infix">');
            end
            s = [s sign write(n.args{k})]; %#ok<AGROW>
        end
        if ~isempty(lines)
            s = ['<mtable>' sprintf('<mtr><mtd>%s</mtd></mtr>', lines{:}, s) '</mtable>'];
        end
    case 'mul'
        s = write(n.args{1});
        for k = 2:numel(n.args)
            dot = numbers || n.text(k) == '*' || startsWithNumber(n.args{k});
            if dot
                sep = tag('mo', '·', math);
            elseif math
                sep = '<mspace width="0.2em"/>';
            else
                sep = ' ';
            end
            s = [s sep write(n.args{k})]; %#ok<AGROW>
        end
    case 'div'
        if math
            s = ['<mfrac><mrow>' inner(n.args{1}) '</mrow><mrow>' inner(n.args{2}) '</mrow></mfrac>'];
        else
            s = [write(n.args{1}) '/' write(n.args{2})];
        end
    case 'pow'
        if math
            s = ['<msup><mrow>' write(n.args{1}) '</mrow><mrow>' inner(n.args{2}) '</mrow></msup>'];
        else
            s = [write(n.args{1}) raised(inner(n.args{2}))];
        end
    case 'group'
        s = bracketed(n.text, write(n.args{1}), math);
    case 'deg'
        s = [write(n.args{1}) tag('mi', '°', math)];
    case 'func'
        s = functionText(n.text, cellfun(inner, n.args, 'UniformOutput', false), lang, math);
end
end

function s = functionText(name, args, lang, math)
names = {'asin', 'arcsin'; 'acos', 'arccos'; 'atan', 'arctan'};
shown = name;
if any(strcmp(names(:, 1), name))
    shown = names{strcmp(names(:, 1), name), 2};
end
sep = ', ';
if strcmp(lang, 'tr')
    sep = '; ';                                     % the comma marks the decimals
end
switch name
    case {'sqrt', 'cbrt'}
        if math && strcmp(name, 'sqrt')
            s = ['<msqrt>' args{1} '</msqrt>'];
        elseif math
            s = ['<mroot><mrow>' args{1} '</mrow><mn>3</mn></mroot>'];
        elseif strcmp(name, 'sqrt')
            s = ['√(' args{1} ')'];
        else
            s = ['∛(' args{1} ')'];
        end
    case 'abs'
        if math
            bar = @(form) ['<mo form="' form '" stretchy="true" lspace="0" rspace="0">|</mo>'];
            s = ['<mrow>' bar('prefix') args{1} bar('postfix') '</mrow>'];
        else
            s = ['|' args{1} '|'];
        end
    otherwise
        list = args{1};
        for k = 2:numel(args)
            list = [list tag('mo', sep, math) args{k}]; %#ok<AGROW>
        end
        s = [tag('mi', shown, math) bracketed('(', list, math)];
end
end

function m = ungrouped(m)
% What stands in the parentheses of a group.
while strcmp(m.op, 'group')
    m = m.args{1};
end
end

function tf = startsWithNumber(m)
% Whether a factor begins with a number, which must not run into the one before it.
while any(strcmp(m.op, {'mul', 'div', 'pow', 'deg'}))
    m = m.args{1};
end
tf = strcmp(m.op, 'num');
end

function s = bracketed(open, s, math)
close = ')';
if open == '['
    close = ']';
end
if math
    s = ['<mrow><mo lspace="0" rspace="0">' open '</mo>' s '<mo lspace="0" rspace="0">' close '</mo></mrow>'];
else
    s = [open s close];
end
end

function s = raised(s)
% An exponent as small digits when it is a whole number, else in parentheses after ^.
small = '⁰¹²³⁴⁵⁶⁷⁸⁹';
if all(isstrprop(s, 'digit'))
    s = small(s - '0' + 1);
else
    s = ['^(' s ')'];
end
end

function s = tag(name, s, math)
if math
    s = ['<' name '>' gbd.ui.esc(s) '</' name '>'];
end
end
