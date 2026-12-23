function W = page(M, lang)
%PAGE A drawing on its paper: what the PDF, the picture and the printer draw.
%   W = gbd.sketch.out.page(M, lang), lang 'tr' or 'en', has the fields of
%   gbd.sketch.out.layout and
%     title    the name of the document
%     scale    mm on the paper for a mm of the drawing
%     items    1xK struct array, drawn one over the other:
%       kind   'path' or 'text'
%       P      pieces of a path (gbd.sketch.geom.pieces); a piece that does not start where
%              the one before it ended starts a line of its own
%       s, p, h, a  a text, the left end of its base line, the height of its capitals and the
%              angle it is written at [deg]; its font is Arial, font size h * 2048 / 1467
%              (gbd.cad.drw.textWidth)
%       lw     width of the line, dash its pattern ([] for a solid one: line, gap, ...)
%       rgb    colour, 0 to 1
%   Everything in mm on the paper from its lower left corner, y up. The frame and the title
%   block come first, then the hatches, then the layers of the drawing in their order. A hatch
%   leaves room for the texts on it (gbd.sketch.geom.textBoxes). Hidden layers are left out: the paper shows what the workspace shows. Dimensions, texts, signs and hatches are
%   drawn thin whatever their layer says for its lines.
%
%   Patterns: centre line 9 2 1 2, hidden 4 2, phantom 9 2 1 2 1 2 mm on the paper;
%   assumption of the app.

DASH = struct('continuous', [], 'center', [9 2 1 2], 'hidden', [4 2], 'phantom', [9 2 1 2 1 2]);
F = gbd.sketch.geom.flat(M);
P = M.paper;
W = gbd.sketch.out.layout(M, gbd.sketch.geom.extent(F, 1:numel(F.entities)));
W.title = P.title;
W.scale = P.scale;
items = struct('kind', {}, 'P', {}, 's', {}, 'p', {}, 'h', {}, 'a', {}, 'lw', {}, 'dash', {}, 'rgb', {});
if P.frame
    lw = gbd.cad.drw.rules().mm.line_frame;
    items = [drawn(gbd.cad.drw.prim('line', W.area([1 2; 3 2; 3 4; 1 4; 1 2]), 'layer', 'border', 'lw', lw), [0 0 0], []), ...
        drawn(gbd.sketch.out.titleBlock(W.block, P, lang), [0 0 0], [])];
end
type = {F.entities.type};
curve = ismember(type, {'line', 'polyline', 'circle', 'arc'});
hatch = strcmp(type, 'hatch');
free = gbd.sketch.geom.textBoxes(F, lang);
for under = [true false]                            % the hatches first, beneath everything else
    for y = F.layers
        rows = strcmp({F.entities.layer}, y.name) & hatch == under;
        rgb = [0 0 0];
        if P.color
            rgb = gbd.sketch.out.ink(y.color);
        end
        Q = gbd.sketch.geom.scene(F, find(rows & curve));
        if ~isempty(Q)
            items(end + 1) = struct('kind', 'path', 'P', onPaper(Q, W), 's', '', 'p', [], 'h', [], 'a', 0, ...
                'lw', y.width, 'dash', DASH.(y.linetype), 'rgb', rgb); %#ok<AGROW>
        end
        parts = arrayfun(@(e) gbd.sketch.prims(M, e, lang, free), F.entities(rows & ~curve), 'UniformOutput', false);
        if ~isempty(parts)
            items = [items, drawn([parts{:}], rgb, W)]; %#ok<AGROW>
        end
    end
end
W.items = items;
end

function P = onPaper(P, W)
% Pieces of the drawing in mm on the paper.
s = W.scale;
for k = [1 3]
    P(:, k:k + 1) = (P(:, k:k + 1) - W.origin) * s;
end
r = P(:, 7) > 0;
P(r, 5:6) = (P(r, 5:6) - W.origin) * s;
P(:, 7) = P(:, 7) * s;
end

function items = drawn(p, rgb, W)
% Elements of a sheet as items, the lines of one width together. With W they come from the
% drawing, else they are in mm on the paper.
blank = struct('kind', 'path', 'P', [], 's', '', 'p', [], 'h', [], 'a', 0, 'lw', 0.25, 'dash', [], 'rgb', rgb);
items = blank([]);
text = strcmp({p.type}, 'text');
for lw = reshape(unique([p(~text).lw]), 1, [])
    parts = arrayfun(@(q) gbd.sketch.geom.pieces(q.type, q), p(~text & [p.lw] == lw), 'UniformOutput', false);
    one = blank;
    one.P = vertcat(parts{:});
    if ~isempty(W)
        one.P = onPaper(one.P, W);
    else
        one.lw = lw;
    end
    items(end + 1) = one; %#ok<AGROW>
end
for q = p(text)
    one = blank;
    one.kind = 'text';
    one.s = q.text;
    one.h = q.h;
    one.a = sum(q.a0);                              % [] is 0
    one.p = gbd.sketch.geom.baseLine(q);
    if ~isempty(W)
        one.p = (one.p - W.origin) * W.scale;
        one.h = one.h * W.scale;
    end
    items(end + 1) = one; %#ok<AGROW>
end
end
