function [w, tall, col] = tableSize(G, lang, mm)
%TABLESIZE Width and height of the gear data table [mm], and the width of its first column.
%   One title row and one row for each datum, mm.table_row high, letters mm.text_table.
wide = @(field) max(cellfun(@(t) gbd.cad.drw.textWidth(t, mm.text_table), {G.(field)}));
col = wide(['label_' lang]) + 3;
w = col + wide('value') + 3;
tall = (numel(G) + 1) * mm.table_row;
end
