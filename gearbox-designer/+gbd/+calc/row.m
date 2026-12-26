function r = row(id, label, symbol, value, unit, method, source)
%ROW One row of the results table of a calculator (the rows of its compute output).
%   r = gbd.calc.row(id, label, symbol, value, unit, method, source)
%   r = gbd.calc.row()          the empty row list (0x0, with the fields), to start one
%
%   id      name of the quantity (a MATLAB name)
%   label   {tr, en}: its name for a reader, no underscore
%   symbol  its symbol in TeX (typeset on the page, never a raw id)
%   value   its value (a number; NaN when it cannot be computed)
%   unit    its unit text ('–' for a pure number)
%   method  {tr, en}: the relation or method that gives it
%   source  document + topic, e.g. 'ISO 6336-2:2019, temas gerilmesi'
%
%   r has the fields id, label_tr, label_en, symbol, value, unit, method_tr,
%   method_en, source, in this order. gbd.calc.validateOut checks a list of them.

if nargin == 0
    r = struct('id', {}, 'label_tr', {}, 'label_en', {}, 'symbol', {}, 'value', {}, ...
        'unit', {}, 'method_tr', {}, 'method_en', {}, 'source', {});
    return
end
r = struct('id', id, 'label_tr', label{1}, 'label_en', label{2}, 'symbol', symbol, ...
    'value', {value}, 'unit', unit, 'method_tr', method{1}, 'method_en', method{2}, ...
    'source', source);
end
