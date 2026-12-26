function B = bomTable(T, lang, mm)
%BOMTABLE The parts list of the assembly sheet: its texts and the widths of its columns.
%   B = gbd.cad.drw.bomTable(T, lang, mm): T of gbd.cad.bom in the language lang, mm the sizes of
%   the drawing rules (R.mm). Fields of B:
%     heads    the headings: item, part number, name, quantity, material, mass of one piece
%     cells    a row of texts for each item, in the order of the item numbers
%     widths   of the columns [mm], tall the height of the table with its heading
%     align    'l' or 'r' for each column
%   The mass has four digits. A bolt or pin has its standard and size in place of a part
%   number. The decimal sign of the size follows the language; the property class behind it,
%   as 10.9, is a name and stays as it is.

say = @(key) gbd.ui.str(['drwsheet_bom_' key], lang);
B.heads = {say('item'), say('part_no'), say('name'), say('qty'), say('material'), say('mass')};
B.cells = cell(0, 6);
for k = 1:height(T)
    partNo = char(T.part_no(k));
    if strlength(T.file(k)) == 0             % a size, with the decimal sign of the sheet
        partNo = gbd.cad.hardwareSize(partNo, lang);
    end
    mass = '–';
    if isfinite(T.mass_each_kg(k))
        mass = gbd.ui.fmt(T.mass_each_kg(k), lang, 'Significant', 4);
    end
    B.cells(end + 1, :) = {sprintf('%d', T.sira(k)), partNo, char(T.name(k)), sprintf('%d', T.qty(k)), ...
        char(T.material(k)), mass};
end
B.align = 'rllrlr';
wide = cellfun(@(t) gbd.cad.drw.textWidth(t, mm.text_table), [B.heads; B.cells]);
B.widths = max(wide, [], 1) + 3;
B.widths(3) = B.widths(3) + max(0, mm.title_width - sum(B.widths));    % as wide as the title block
B.tall = (size(B.cells, 1) + 1) * mm.table_row;
end
