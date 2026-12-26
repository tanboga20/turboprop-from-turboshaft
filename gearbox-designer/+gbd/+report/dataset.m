function d = dataset(id, title, note, T, opts)
%DATASET A table of numbers with everything a reader needs to use it elsewhere.
%   d = gbd.report.dataset(id, title, note, T)
%   d = gbd.report.dataset(..., 'Labels', L, 'Units', U, 'Origin', origin, ...)
%     id      a MATLAB name, once in a list of data sets
%     title   {tr, en}: what the table holds; the name of its sheet and file
%     note    {tr, en}: what the columns are and where they come from, a sentence or two
%     T       a MATLAB table: columns of numbers and of texts (char cells or strings), a
%             text column in both languages as a cell of {tr, en} pairs
%     Labels  a cell of {tr, en} per column, its heading. Without it T brings its own as
%             the variable properties label_tr and label_en, as the table inputs of the
%             calculators do (gbd.calc.validateSpec)
%     Units   cellstr of the units, '' for none. Without it those of T (VariableUnits)
%     Origin  'input' (entered), 'computed' (default), 'drawn' (read from a drawing), 'fea'
%             (a finite element result) or 'readback' (measured in a model read again)
%     Tool    {tr, en}: the tool the numbers come from; {'', ''} for none
%     Full    true for a table so large that it is written only when asked for, such as
%             every node of a mesh
%     Cause   why an infinite value is infinite: 'unbounded' (default) or 'zero_load'
%   d has the fields id, title_tr/en, note_tr/en, T, origin, tool_tr/en, full and cause.
%   gbd.report.writeData writes data sets to Excel and CSV, gbd.report.validateDataset
%   checks them.

arguments
    id
    title (1, 2) cell
    note (1, 2) cell
    T table
    opts.Labels cell = {}
    opts.Units cell = {}
    opts.Origin = 'computed'
    opts.Tool (1, 2) cell = {'', ''}
    opts.Full (1, 1) logical = false
    opts.Cause = 'unbounded'
end
C = T.Properties.CustomProperties;
if ~isprop(C, 'label_tr') || ~isprop(C, 'label_en')
    T = addprop(T, {'label_tr', 'label_en'}, {'variable', 'variable'});
end
if ~isempty(opts.Labels)
    T.Properties.CustomProperties.label_tr = cellfun(@(t) t{1}, opts.Labels, 'UniformOutput', false);
    T.Properties.CustomProperties.label_en = cellfun(@(t) t{2}, opts.Labels, 'UniformOutput', false);
end
if ~isempty(opts.Units)
    T.Properties.VariableUnits = opts.Units;
elseif isempty(T.Properties.VariableUnits)
    T.Properties.VariableUnits = repmat({''}, 1, width(T));
end
d = struct('id', id, 'title_tr', title{1}, 'title_en', title{2}, 'note_tr', note{1}, 'note_en', note{2}, ...
    'T', {T}, 'origin', opts.Origin, 'tool_tr', opts.Tool{1}, 'tool_en', opts.Tool{2}, 'full', opts.Full, ...
    'cause', opts.Cause);
end
