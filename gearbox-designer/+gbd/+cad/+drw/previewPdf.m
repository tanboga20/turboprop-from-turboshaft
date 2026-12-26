function made = previewPdf(sheet, file, opts)
%PREVIEWPDF A sheet as a PDF file at true size, marked as a preview.
%   made = gbd.cad.drw.previewPdf(sheet, file)
%   made = gbd.cad.drw.previewPdf(sheet, file, opts)
%     sheet   an element of the sheets of gbd.cad.drawingPlan
%     file    path of the file; '.pdf' is put behind a name without it. A file of that name
%             stays: the new one gets '-01', '-02', ... behind its name
%     opts    rules   gbd.cad.drw.rules()
%     made    path of the file written
%   One page of the size of the paper, drawn from the same list as gbd.cad.drw.preview, by the
%   writer of the sketch page (gbd.sketch.out.pdf): lines are lines, texts are texts in Arial.
%   In the upper margin stands, in the language of the sheet, that this is a preview and not
%   the CATIA drawing (drwcheck_preview).

if nargin < 3 || isempty(opts)
    opts = struct();
end
if ~isfield(opts, 'rules') || isempty(opts.rules)
    opts.rules = gbd.cad.drw.rules();
end
RED = [0.72 0.11 0.11];
mm = opts.rules.mm;
[p, turn] = allOf(sheet, mm);
items = struct('kind', {}, 'P', {}, 's', {}, 'p', {}, 'h', {}, 'a', {}, 'lw', {}, 'dash', {}, 'rgb', {});
isText = strcmp({p.type}, 'text');
for w = unique([p(~isText).lw])
    P = arrayfun(@piece, p(~isText & [p.lw] == w), 'UniformOutput', false);
    items(end + 1) = struct('kind', 'path', 'P', vertcat(P{:}), 's', '', 'p', [], 'h', [], 'a', 0, ...
        'lw', w, 'dash', [], 'rgb', [0 0 0]); %#ok<AGROW>
end
for k = find(isText)
    items(end + 1) = written(p(k), turn(k), [0 0 0]); %#ok<AGROW>
end
note = gbd.ui.str('drwcheck_preview', sheet.lang);
margin = sheet.paper(2) - sheet.area(4);
h = min(mm.text_dim, 0.6 * margin);
items(end + 1) = written(gbd.cad.drw.prim('text', [sheet.paper(1) / 2, sheet.paper(2) - margin / 2], note, h, 'cm'), 0, RED);

[folder, name, ext] = fileparts(char(file));
if ~strcmpi(ext, '.pdf')
    name = [name ext];
end
made = fullfile(folder, [name '.pdf']);
n = 0;
while isfile(made)
    n = n + 1;
    made = fullfile(folder, sprintf('%s-%02d.pdf', name, n));
end
gbd.sketch.out.pdf(made, struct('size', sheet.paper, 'title', [sheet.id ' · ' note], 'items', items));
end

function r = piece(q)
% A line, circle or arc as a row of gbd.sketch.geom.pieces: its two ends, the centre, the
% radius, the first angle and the angle it goes through.
switch q.type
    case 'line'
        r = [q.p(1, :), q.p(2, :), 0 0 0 0 0];
        return
    case 'circle'
        [a, b] = deal(0, 360);
    otherwise
        [a, b] = deal(q.a0, q.a1);
end
r = [q.p + q.r * [cosd(a), sind(a)], q.p + q.r * [cosd(b), sind(b)], q.p, q.r, a, b - a];
end

function t = written(q, turn, rgb)
% A text as an item of the page: the left end of its base line.
part = struct('l', 0, 'c', 0.5, 'r', 1);
back = part.(q.anchor(1)) * gbd.cad.drw.textWidth(q.text, q.h);
t = struct('kind', 'text', 'P', [], 's', q.text, 'p', baseLine(q, turn) - back * [cosd(turn), sind(turn)], ...
    'h', q.h, 'a', turn, 'lw', 0, 'dash', [], 'rgb', rgb);
end
