function b = formula(tpl, values, result, unit, opts)
%FORMULA A formula of a report document: once in symbols, once with its numbers.
%   b = gbd.report.doc.formula(tpl, values, result, unit)
%   b = gbd.report.doc.formula(..., 'Symbol', s, 'Text', {tr, en}, 'Source', {tr, en})
%     tpl     the formula with its symbols in guillemets, '«F_t»/(«b» «m_n»)'
%             (gbd.report.doc.fill), from which both lines are written
%     values  a cell row per symbol: {symbol, value, unit, label_tr, label_en}; the unit
%             and the labels may be left out. A labelled symbol is explained under the
%             formula
%     result  the value of the calculation; [] takes that of the formula. validate compares
%             the two
%     Symbol  the symbol of the result, the left-hand side of both lines
%     Text    a sentence above the formula, Source where the formula comes from
%   b = gbd.report.doc.formula({tr, en}, 'TeX')  LaTeX lines drawn as they are, for a
%                                                formula without numbers

arguments
    tpl
    values = {}
    result = []
    unit = ''
    opts.Symbol = ''
    opts.Text (1, 2) cell = {'', ''}
    opts.Source (1, 2) cell = {'', ''}
end
tex = {'', ''};
if iscell(tpl) && isequal(values, 'TeX')
    tex = tpl;
    tpl = '';
    values = {};
end
b = struct('kind', 'formula', 'tpl', char(tpl), 'values', {fullRows(values)}, 'result', result, ...
    'unit', char(unit), 'symbol', char(opts.Symbol), 'text_tr', opts.Text{1}, 'text_en', opts.Text{2}, ...
    'source_tr', opts.Source{1}, 'source_en', opts.Source{2}, 'tex_tr', tex{1}, 'tex_en', tex{2});
end

function V = fullRows(V)
% The values with all five columns.
if isempty(V)
    V = cell(0, 5);
end
V(:, end + 1:5) = {''};
end
