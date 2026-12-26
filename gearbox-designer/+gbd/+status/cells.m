function C = cells(T, lang)
%CELLS The table of the steps as words, for the report and the workbook of a design.
%   C = gbd.status.cells(T, lang) for the table T (gbd.status.table) is a cell of texts: the headings,
%   then a row per part with the state of each of its steps.

[rows, columns] = gbd.status.steps();
name = ['name_' lang];
C = [{gbd.ui.str('statuspage_col_part', lang)}, {columns.(name)}; {rows.(name)}.', cell(numel(rows), numel(columns))];
for r = 1:numel(rows)
    for c = 1:numel(columns)
        C{1 + r, 1 + c} = gbd.ui.str(['statuspage_state_' T(r, c).state], lang);
    end
end
end
