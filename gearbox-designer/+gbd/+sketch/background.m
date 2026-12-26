function [p, box] = background(M, lang)
%BACKGROUND A free drawing as elements of a sheet, where its own paper has them.
%   p = gbd.sketch.background(M, lang), M a drawing, lang 'tr' or 'en', is a row of
%   gbd.cad.drw.prim in mm on the paper from its lower left corner: what the PDF of M shows, less
%   the frame and the title block, in one colour. A sheet knows full lines only, so a centre or a
%   hidden line comes as its strokes. A text keeps its angle [deg] in a0.
%   [p, box] = ... also gives the box around the drawing on the paper [x0 y0 x1 y1], [] when it is
%   empty.

L = gbd.sketch.out.layout(M);
M.paper.at = L.origin;                              % where it lies does not change without the frame
M.paper.frame = false;
p = gbd.cad.drw.prim();
for q = gbd.sketch.out.page(M, lang).items
    if strcmp(q.kind, 'text')
        t = gbd.cad.drw.prim('text', q.p, q.s, q.h, 'lb');
        if q.a ~= 0
            t.a0 = q.a;
        end
        p = [p, t]; %#ok<AGROW>
        continue
    end
    long = gbd.sketch.geom.lengths(q.P);
    parts = cell(1, size(q.P, 1));
    for k = 1:numel(parts)
        parts{k} = strokes(q.P(k, :), long(k), q.dash, q.lw);
    end
    p = [p, parts{:}]; %#ok<AGROW>
end
box = gbd.sketch.geom.extent(gbd.sketch.geom.flat(M));
if ~isempty(box)
    box = (box - L.origin([1 2 1 2])) * M.paper.scale;
end
end

function p = strokes(P, long, dash, lw)
% A piece of a path (gbd.sketch.geom.pieces) as a line, arc or circle, or as the strokes of its
% pattern, which starts anew with each piece.
at = [0 1];
if ~isempty(dash) && long > 0
    s = cumsum([0, repmat(dash, 1, ceil(long / sum(dash)))]);
    at = [s(1:2:end - 1); s(2:2:end)].' / long;
    at = min(at(at(:, 1) < 1, :), 1);
end
p = cell(1, size(at, 1));
for k = 1:numel(p)
    if P(7) == 0
        p{k} = gbd.cad.drw.prim('line', P(1:2) + at(k, :).' * (P(3:4) - P(1:2)), 'lw', lw);
    elseif abs(P(9)) >= 360 && isequal(at, [0 1])
        p{k} = gbd.cad.drw.prim('circle', P(5:6), P(7), 'lw', lw);
    else
        a = sort(P(8) + P(9) * at(k, :));
        p{k} = gbd.cad.drw.prim('arc', P(5:6), P(7), a(1), a(2), 'lw', lw);
    end
end
p = [p{:}];
end
