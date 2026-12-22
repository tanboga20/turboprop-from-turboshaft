function T = inTable(rows)
%INTABLE The inputs table of a trace entry.
%   T = gbd.trace.inTable(rows): rows is a cell with one row per input {name, value,
%   unit, source}; T has the variables name, value, unit and source, the value column
%   kept as a cell, so numbers and text both fit.

T = table(rows(:, 1), rows(:, 2), rows(:, 3), rows(:, 4), ...
    'VariableNames', {'name', 'value', 'unit', 'source'});
end
