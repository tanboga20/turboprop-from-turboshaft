function sheet = toPrims(sheet, R)
%TOPRIMS The elements of a sheet that preview and CATIA draw alike.
%   sheet = gbd.cad.drw.toPrims(sheet, R): sheet as gbd.cad.drw.layoutSheet leaves it, R the
%   drawing rules. sheet.prims are elements of gbd.cad.drw.prim: the frame of the sheet, the
%   title block, the gear data table or the parts list, the notes, the names of the sections, the circles round what a detail enlarges, the ends of the
%   seats, the tolerance frames with their leaders, the datum and roughness signs. The outlines of the views, the
%   cut lines and the dimensions are not among them: CATIA makes them as views and
%   dimensions; gbd.cad.drw.viewPrims and dimPrims draw them for the preview.

mm = R.mm;
prim = @gbd.cad.drw.prim;
a = sheet.area;
p = [prim('line', a([1 2; 3 2; 3 4; 1 4; 1 2]), 'layer', 'border', 'lw', mm.line_frame), ...
    gbd.cad.drw.titleBlock(sheet.titleRect, sheet.title, sheet.lang)];

% the gear data
if ~isempty(sheet.gearTable)
    G = sheet.gearTable;
    r = sheet.tableRect;
    [~, ~, col] = tableSize(G, sheet.lang, mm);
    t = {'layer', 'table', 'lw', mm.line_thin};
    h = mm.text_table;
    x = r(1) + col;
    p = [p, prim('line', r([1 2; 3 2; 3 4; 1 4; 1 2]), 'layer', 'table', 'lw', mm.line_thick), ...
        prim('line', [x r(2); x r(4) - mm.table_row], t{:}), ...
        prim('text', [mean(r([1 3])), r(4) - mm.table_row / 2], gbd.ui.str('drwsheet_gear_title', sheet.lang), h, 'cm', t{:})];
    for k = 1:numel(G)
        y = r(4) - k * mm.table_row;
        p = [p, prim('line', [r(1) y; r(3) y], t{:}), ...
            prim('text', [r(1) + 1.5, y - mm.table_row / 2], G(k).(['label_' sheet.lang]), h, 'lm', t{:}), ...
            prim('text', [x + 1.5, y - mm.table_row / 2], G(k).value, h, 'lm', t{:})]; %#ok<AGROW>
    end
end

% the parts list, from the bottom up: its headings on the title block, then item 1
if ~isempty(sheet.bom)
    G = sheet.bom;
    r = sheet.tableRect;
    t = {'layer', 'table', 'lw', mm.line_thin};
    x = r(1) + [0, cumsum(G.widths)];
    p = [p, prim('line', r([1 2; 3 2; 3 4; 1 4; 1 2]), 'layer', 'table', 'lw', mm.line_thick)];
    for k = 2:numel(x) - 1
        p = [p, prim('line', [x(k) r(2); x(k) r(4)], t{:})]; %#ok<AGROW>
    end
    rows = [G.heads; G.cells];
    for k = 1:size(rows, 1)
        y = r(2) + k * mm.table_row;
        thick = {mm.line_thin, mm.line_thick};
        p = [p, prim('line', [r(1) y; r(3) y], 'layer', 'table', 'lw', thick{1 + (k == 1)})]; %#ok<AGROW>
        for j = 1:size(rows, 2)
            if G.align(j) == 'r'
                at = x(j + 1) - 1.5;
            else
                at = x(j) + 1.5;
            end
            p = [p, prim('text', [at, y - mm.table_row / 2], rows{k, j}, mm.text_table, [G.align(j) 'm'], t{:})]; %#ok<AGROW>
        end
    end
end

% the notes
r = sheet.noteRect;
h = mm.text_dim;
row = (r(4) - r(2)) / (numel(sheet.noteLines) + 1);
lines = [{gbd.ui.str('drwsheet_notes', sheet.lang)}, sheet.noteLines];
for k = 1:numel(lines)
    p = [p, prim('text', [r(1), r(4) - k * row + 0.3 * h], lines{k}, h, 'lb', 'layer', 'note', 'lw', mm.line_thin)]; %#ok<AGROW>
end

p = [p, sheet.views.label, sheet.views.zooms];
for v = sheet.views
    for q = v.limits.'
        p = [p, prim('line', v.origin + v.scale * reshape(q, 2, 2).', 'layer', 'note', 'lw', mm.line_thin)]; %#ok<AGROW>
    end
end
for m = sheet.marks
    p = [p, m.prims]; %#ok<AGROW>
    for q = m.ext.'
        p = [p, prim('line', reshape(q, 2, 2).', 'layer', 'leader', 'lw', mm.line_thin)]; %#ok<AGROW>
    end
    if ~isempty(m.leader)
        layer = 'leader';
        if ~isempty(m.frames)
            layer = 'gdt';                 % it goes with the frame where CATIA makes the frame
        end
        v = m.leader(end - 1, :) - m.leader(end, :);
        p = [p, prim('line', m.leader, 'layer', layer, 'lw', mm.line_thin), ...
            arrowHead(m.leader(end, :), v, mm.arrow_length, layer)]; %#ok<AGROW>
    end
end
sheet.prims = p;
end
