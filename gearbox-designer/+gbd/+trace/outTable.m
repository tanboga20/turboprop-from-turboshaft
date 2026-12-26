function T = outTable(rows)
%OUTTABLE The outputs table of a trace entry.
%   T = gbd.trace.outTable(rows): rows is a cell with one row per output {name, value,
%   unit}; T has the variables name, value and unit, the value column kept as a cell.

T = table(rows(:, 1), rows(:, 2), rows(:, 3), 'VariableNames', {'name', 'value', 'unit'});
end
