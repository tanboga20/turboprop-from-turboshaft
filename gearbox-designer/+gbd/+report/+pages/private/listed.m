function [b, d] = listed(id, title, note, heads, C, opts)
%LISTED Rows as a table of a report and, the same rows, as a data set.
%   [b, d] = listed(id, title, note, heads, C, 'Units', U, 'Widths', w, 'Note', false)
%     id     the id of the data set; title, note {tr, en}
%     heads  a cell of {tr, en} per column
%     C      the cells: a number, a text, a pair {tr, en}, or [] for none
%   A column of numbers alone is one of numbers; the units stand in the headings of the
%   report. b is a gbd.report.doc.table, d a gbd.report.dataset.

arguments
    id
    title
    note
    heads cell
    C cell
    opts.Units = {}
    opts.Widths = []
    opts.Origin = 'computed'
end
n = numel(heads);
if isempty(opts.Units)
    opts.Units = repmat({''}, 1, n);
end
T = table();
W = struct('id', {}, 'label_tr', {}, 'label_en', {}, 'type', {}, 'width', {});
for j = 1:n
    x = C(:, j);
    numeric = ~isempty(x) && all(cellfun(@(v) (isnumeric(v) || islogical(v)) && numel(v) <= 1, x)) && ...
        ~all(cellfun(@isempty, x));
    unit = '';
    if ~any(strcmp(opts.Units{j}, {'', '–'}))
        unit = [' [' opts.Units{j} ']'];
    end
    type = 'text';
    if numeric
        x(cellfun(@isempty, x)) = {NaN};
        T.(sprintf('c%d', j)) = reshape(cellfun(@double, x), [], 1);
        C(:, j) = x;
        type = 'number';
    else
        x = cellfun(@pairOf, x, 'UniformOutput', false);    % typeset in the report, plain here
        T.(sprintf('c%d', j)) = reshape(cellfun(@(p) {gbd.ui.prose(p{1}, 'plain'), gbd.ui.prose(p{2}, 'plain')}, x, ...
            'UniformOutput', false), [], 1);
        C(:, j) = x;
    end
    width = [];
    if ~isempty(opts.Widths)
        width = opts.Widths(j);
    end
    W(j) = struct('id', sprintf('c%d', j), 'label_tr', [heads{j}{1} unit], 'label_en', [heads{j}{2} unit], ...
        'type', type, 'width', width);
end
b = gbd.report.doc.table(C, W, 'Title', title);
d = gbd.report.dataset(id, title, note, T, 'Labels', heads, 'Units', opts.Units, 'Origin', opts.Origin);
end

function p = pairOf(v)
% A cell as a pair of texts.
if iscell(v)
    p = cellfun(@plain, reshape(v, 1, []), 'UniformOutput', false);
elseif isnumeric(v) || islogical(v)
    p = {'', ''};
    if ~isempty(v)
        p = {gbd.ui.fmt(double(v(:).'), 'tr'), gbd.ui.fmt(double(v(:).'), 'en')};
    end
else
    p = {plain(v), plain(v)};
end
end

function s = plain(s)
s = char(string(s));
end
