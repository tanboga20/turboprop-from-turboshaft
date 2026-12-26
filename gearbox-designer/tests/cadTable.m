function [rows, head] = cadTable(data, name)
%CADTABLE The rows of a table beside a CATIA script (gbd.cad.vbs.table), for tests that read one.
%   [rows, head] = cadTable(data) every row, a cellstr with a row for each line and a column for
%                                 each name of head
%   rows = cadTable(data, name)   those whose first cell is name
%
%   Shared helper of the tests (not a test itself).

line = strsplit(regexprep(data, '^\xFEFF', ''), sprintf('\r\n'));
line = line(~cellfun(@isempty, line));
cells = cellfun(@(s) strsplit(s, ';', 'CollapseDelimiters', false), line, 'UniformOutput', false);
assert(isscalar(unique(cellfun(@numel, cells))), 'cadTable: a row has another number of cells than the head');
head = cells{1};
rows = cell(0, numel(head));
if numel(cells) > 1
    rows = vertcat(cells{2:end});
end
if nargin > 1
    rows = rows(strcmp(rows(:, 1), name), :);
end
end
