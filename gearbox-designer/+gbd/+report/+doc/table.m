function b = table(data, W, opts)
%TABLE A table of a report document.
%   b = gbd.report.doc.table(data, W)
%   b = gbd.report.doc.table(T, [])       a MATLAB table with the variable properties
%                                         label_tr, label_en and VariableUnits, its
%                                         columns the columns; its blank rows left out
%   b = gbd.report.doc.table(..., 'Title', {tr, en}, 'Note', {tr, en}, 'Cause', cause)
%
%   W  a struct array with one element per column: id, label_tr, label_en and type, as
%      gbd.prod.columns gives it. The types:
%        'text'    a text, or {tr, en}
%        'number'  a number in the format of the language, right-aligned; an infinite one
%                  as ∞ with its reason (Cause: 'unbounded' or 'zero_load',
%                  gbd.ui.valueText), an unknown one as a dash
%        'symbol'  a symbol in TeX, typeset
%        'state'   the id of a state, shown as its word: pass, finding, not_evaluated,
%                  supported, partial, unsupported, planned, ...
%        'group'   no column of its own: a new value starts a heading row
%        'note'    no column of its own: a small line under its row
%      An optional field width gives the width of the column in per cent.
%   data  the cells, a row per line and a column per element of W; or @(lang) such cells.
%   Title stands above the table, Note under it.

arguments
    data
    W = []
    opts.Title (1, 2) cell = {'', ''}
    opts.Note (1, 2) cell = {'', ''}
    opts.Cause = 'unbounded'
end
if istable(data)
    [data, W] = ofTable(data);
end
if ~isfield(W, 'width')
    [W.width] = deal([]);
end
b = struct('kind', 'table', 'data', {data}, 'W', W, 'title_tr', opts.Title{1}, 'title_en', opts.Title{2}, ...
    'note_tr', opts.Note{1}, 'note_en', opts.Note{2}, 'cause', opts.Cause);
end

function [data, W] = ofTable(T)
% The cells and columns of a MATLAB table with labels and units, as a reader sees them.
T = gbd.report.readableTable(T);
C = T.Properties.CustomProperties;
units = T.Properties.VariableUnits;
if isempty(units)
    units = repmat({''}, 1, width(T));
end
type = repmat({'number'}, 1, width(T));
data = cell(height(T), width(T));
for j = 1:width(T)
    x = T.(j);
    if isnumeric(x) || islogical(x)
        data(:, j) = num2cell(double(x));
    else
        type{j} = 'text';
        data(:, j) = x;
    end
end
named = @(labels) cellfun(@(s, u) [s withUnit(u)], cellstr(labels), units, 'UniformOutput', false);
W = struct('id', T.Properties.VariableNames, 'label_tr', named(C.label_tr), 'label_en', named(C.label_en), ...
    'type', type);
end

function s = withUnit(u)
% ' [mm]' for a unit, '' for none and for a pure number.
s = '';
if ~any(strcmp(u, {'', '–', '-'}))
    s = [' [' u ']'];
end
end
