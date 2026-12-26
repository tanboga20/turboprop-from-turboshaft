function p = titleBlock(rect, P, lang)
%TITLEBLOCK The title block of a free drawing as elements of gbd.cad.drw.prim.
%   p = gbd.sketch.out.titleBlock(rect, P, lang) fills the box rect [x0 y0 x1 y1] [mm on the
%   paper] with the texts of the paper P (gbd.sketch.paper), their names in lang. The first
%   row has the title and the number of the drawing; below stand who drew it, the material
%   and the date, then the scale, the size of the paper, the revision and the unit. A text
%   that is not given leaves its field empty; a long one is written lower until it fits.
%   Heights of the letters and widths of the lines: those of the app's sheets
%   (data/drawing/sheet.csv). The choice of the fields and their places are assumptions of
%   the app; ISO 7200 was not read. The title block of the design's own sheets is another,
%   gbd.cad.drw.titleBlock, with mass, projection and the version of the tolerance rules.

mm = gbd.cad.drw.rules().mm;
prim = @gbd.cad.drw.prim;
str = @(key) gbd.ui.str(['sketchpage_block_' key], lang);
date1 = P.date;
if isempty(date1)
    date1 = char(datetime('today', 'Format', 'yyyy-MM-dd'));
end
% row, from and to in parts of the width, name, text
FIELDS = {
    1, 0.00, 0.66, 'title', P.title
    1, 0.66, 1.00, 'number', P.number
    2, 0.00, 0.40, 'author', P.author
    2, 0.40, 0.80, 'material', P.material
    2, 0.80, 1.00, 'date', date1
    3, 0.00, 0.20, 'scale', gbd.sketch.paperScales(P.scale)
    3, 0.20, 0.40, 'paper', P.size
    3, 0.40, 0.66, 'revision', P.revision
    3, 0.66, 1.00, 'unit', 'mm'
    };
edge = [rect(4), rect(4) - [10 18]];
edge(4) = rect(2);
w = rect(3) - rect(1);
p = prim('line', rect([1 2; 3 2; 3 4; 1 4; 1 2]), 'layer', 'title', 'lw', mm.line_thick);
for y = edge(2:3)
    p = [p, prim('line', [rect(1) y; rect(3) y], 'layer', 'title', 'lw', mm.line_thin)]; %#ok<AGROW>
end
for k = 1:size(FIELDS, 1)
    [row, from, to, key, s] = FIELDS{k, :};
    [low, high] = deal(edge(row + 1), edge(row));
    x = rect(1) + [from to] * w;
    if from > 0
        p = [p, prim('line', [x(1) low; x(1) high], 'layer', 'title', 'lw', mm.line_thin)]; %#ok<AGROW>
    end
    p = [p, prim('text', [x(1) + 1, high - 0.6], str(key), 1.8, 'lt', 'layer', 'title')]; %#ok<AGROW>
    if isempty(s)
        continue
    end
    h = mm.text_dim;
    if row == 1
        h = mm.text_title;
    end
    h = min(h, h * (diff(x) - 3) / gbd.cad.drw.textWidth(s, h));
    p = [p, prim('text', [x(1) + 1.5, low + 1.2], s, h, 'lb', 'layer', 'title', 'lw', mm.line_thin)]; %#ok<AGROW>
end
end
