function s = step(title, text, tpl, row, source, opts)
%STEP One step of the story of a calculation (the steps of a calculator's story).
%   s = gbd.calc.step(title, text, tpl, row, source)
%   s = gbd.calc.step(..., 'Symbol', sym, 'Unit', unit, 'Label', {tr, en}, 'Values', V)
%   s = gbd.calc.step()         the empty list of steps (0x0, with the fields)
%
%   title   {tr, en}: what the step finds; {'', ''} for a further formula of the step before
%   text    {tr, en}: why it is needed and how it is found, in plain words
%   tpl     the formula once, with its symbols in guillemets (gbd.report.doc.fill): the
%           report writes it in symbols and with its numbers; '' for a step without one.
%           A symbol is that of a result row or of an input of the page
%   row     the id of the result row the formula gives; '' for a value on the way, which
%           then has its own Symbol, Unit and Label
%   source  {tr, en}: where the formula comes from; {'', ''} for the source of the row
%   Values  the symbols of this formula that are neither row nor input, or another
%           quantity of the same symbol: {symbol, value, unit, label_tr, label_en; ...}
%
%   s has the fields title_tr, title_en, text_tr, text_en, tpl, row, source_tr, source_en,
%   symbol, unit, label_tr, label_en and values, in this order.

arguments
    title = []
    text (1, 2) cell = {'', ''}
    tpl = ''
    row = ''
    source (1, 2) cell = {'', ''}
    opts.Symbol = ''
    opts.Unit = ''
    opts.Label (1, 2) cell = {'', ''}
    opts.Values cell = cell(0, 5)
end
empty = isequal(title, []);
if empty
    title = {'', ''};
end
s = struct('title_tr', title{1}, 'title_en', title{2}, 'text_tr', text{1}, 'text_en', text{2}, 'tpl', tpl, ...
    'row', row, 'source_tr', source{1}, 'source_en', source{2}, 'symbol', opts.Symbol, 'unit', opts.Unit, ...
    'label_tr', opts.Label{1}, 'label_en', opts.Label{2}, 'values', {opts.Values});
if empty
    s = s([]);
end
end
