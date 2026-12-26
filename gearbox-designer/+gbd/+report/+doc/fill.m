function F = fill(tpl, values, lang, opts)
%FILL The two lines of a formula template: in symbols, and with its numbers and result.
%   F = gbd.report.doc.fill(tpl, values, lang)
%   F = gbd.report.doc.fill(..., 'Symbol', s, 'Unit', u, 'Result', x, 'Significant', n)
%
%   tpl holds the formula once: '«F_t»/(«b» «m_n»)'. A symbol stands in guillemets, in
%   TeX ('«\sigma_{H}»'); a number has a decimal point. Signs: + - * / ^ ( ) [ ], two
%   factors side by side are multiplied, ° makes degrees of the number before it, π (or
%   pi) and the functions sqrt, cbrt, sin, cos, tan, asin, acos, atan, exp, ln, log10,
%   abs, min(a, b) and max(a, b); angles are in radians.
%   values is a cell row per symbol, {symbol, value, ...}.
%   F has the fields
%     symbols, numbers             the two lines as plain text: 'Ft/(b mn)' and
%                                  '6.000/(52·2) = 57,692', the numbers as the page writes
%                                  them in lang (gbd.ui.fmt), at most n significant digits
%                                  in the result (5 by default); with Symbol each line
%                                  begins with 'σ = ', with Unit the second ends in it
%     symbols_html, numbers_html   the same lines typeset (MathML)
%     value                        the formula computed from the values, which are not
%                                  rounded; NaN when one of them is not known
%     used                         the symbols of the formula, each once, in order
%   Result is written in place of the computed value when it is given.
%   Errors gbd:report:formula for a template that cannot be read and for a symbol without
%   a value; nothing is run from its text.

arguments
    tpl {mustBeTextScalar}
    values cell
    lang
    opts.Symbol = ''
    opts.Unit = ''
    opts.Result = []
    opts.Significant (1, 1) {mustBeInteger, mustBePositive} = 5
end
if isempty(values)
    values = cell(0, 2);
end
tree = parseFormula(char(tpl));
F.used = symbolsOf(tree);
V = cell(1, numel(F.used));
for k = 1:numel(F.used)
    j = find(strcmp(values(:, 1), F.used{k}), 1);
    if isempty(j)
        error('gbd:report:formula', 'The formula %s has no value for the symbol %s.', char(tpl), F.used{k});
    end
    V{k} = values{j, 2};
    if isempty(V{k})
        V{k} = NaN;
    end
end
F.value = formulaValue(tree, F.used, V);
x = opts.Result;
if isempty(x)
    x = F.value;
end
result = gbd.ui.fmt(x, lang, 'Significant', opts.Significant);
if isnan(x)
    result = '—';
elseif isinf(x)
    result = gbd.ui.valueText(x, lang);
end
unit = char(opts.Unit);
if any(strcmp(unit, {'', '–', '-'}))
    unit = '';
end
unitHtml = '';
gap = ' ';
if strcmp(unit, '°')                                % degrees stand at their number
    gap = '';
end
if ~isempty(unit)
    unitHtml = ['<mspace width="' num2str(0.25 * numel(gap)) 'em"/><mtext>' gbd.ui.esc(unit) '</mtext>'];
end
[left, leftHtml] = deal('');
if ~isempty(opts.Symbol)
    left = [symbolOf(opts.Symbol, lang, 'plain') ' = '];
    leftHtml = [symbolOf(opts.Symbol, lang, 'mathml') '<mo>=</mo>'];
end
F.symbols = [left formulaText(tree, F.used, {}, lang, 'plain')];
F.numbers = strtrim([left formulaText(tree, F.used, V, lang, 'plain') ' = ' result gap unit]);
F.symbols_html = math([leftHtml formulaText(tree, F.used, {}, lang, 'mathml')]);
F.numbers_html = math([leftHtml formulaText(tree, F.used, V, lang, 'mathml') ...
    '<mo>=</mo><mn class="result">' gbd.ui.esc(result) '</mn>' unitHtml]);
F = orderfields(F, {'symbols', 'numbers', 'symbols_html', 'numbers_html', 'value', 'used'});
end

function s = math(s)
s = ['<math display="block"><mrow>' s '</mrow></math>'];
end
