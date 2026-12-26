function L = layout(M, box)
%LAYOUT Where a drawing lies on its paper, and whether it fits.
%   L = gbd.sketch.out.layout(M), M a drawing with its paper (gbd.sketch.paper), has the fields
%     size     the paper [width height]
%     area     the inside of the frame [x0 y0 x1 y1], or without a frame the paper less
%              EDGE on each side
%     block    the title block [x0 y0 x1 y1], [] without a frame
%     origin   the lower left corner of the paper in the drawing [x y], mm of the drawing
%     need     the size of the drawing on the paper [width height]
%     room     the largest free rectangle for it [width height]
%     fits     false when it reaches over the frame, into the title block or off the paper
%   All in mm on the paper but origin. gbd.sketch.out.layout(M, box) takes the box of the
%   drawing (gbd.sketch.geom.extent) when it is known.
%
%   A drawing with a title block is centred in the frame; where it would touch the title
%   block, above it, and where there is no room above, on its left. A paper with a corner of
%   its own (at) stays there. The canvas shows the same (sketch.js, paperOf).
%
%   Margins, width of the title block: those of the app's sheets (data/drawing/sheet.csv).
%   EDGE and the height of the title block (a row for the title and two of 8 mm): assumptions
%   of the app.

persistent mm
if isempty(mm)
    mm = gbd.cad.drw.rules().mm;
end
EDGE = 5;
ROWS = 10 + 8 + 8;
P = M.paper;
s = P.scale;
L.size = gbd.sketch.paperSize(P);
if P.frame
    L.area = [mm.margin_left, mm.margin_other, L.size - mm.margin_other];
    L.block = [L.area(3) - mm.title_width, L.area(2), L.area(3), L.area(2) + ROWS];
else
    L.area = [EDGE, EDGE, L.size - EDGE];
    L.block = [];
end
if nargin < 2
    box = gbd.sketch.geom.extent(gbd.sketch.geom.flat(M));
end
if isempty(box)
    box = [0 0 0 0];
end
L.need = (box(3:4) - box(1:2)) * s;
free = L.area;                                      % the places it may be centred in
if P.frame
    free = [L.area; L.area(1), L.block(4), L.area(3:4); L.area(1:2), L.block(1), L.area(4)];
end
wide = free(:, 3:4) - free(:, 1:2);
[~, k] = max(min(wide(max(1, end - 1):end, :) ./ max(L.need, 1e-9), [], 2));
L.room = wide(max(1, size(wide, 1) - 2 + k), :);
L.fits = false;
SAME = 1e-6;
if ~isempty(P.at)
    L.origin = P.at;
    L.fits = clear1((box - P.at([1 2 1 2])) * s, L, SAME);
    return
end
for k = 1:size(free, 1)
    corner = (free(k, 1:2) + free(k, 3:4) - L.need) / 2;
    if k == 1 || clear1([corner, corner + L.need], L, SAME)
        L.origin = box(1:2) - corner / s;
        L.fits = clear1([corner, corner + L.need], L, SAME);
        if L.fits
            return
        end
    end
end
end

function tf = clear1(b, L, SAME)
% A box on the paper lies inside the area and beside the title block.
tf = all(b(1:2) >= L.area(1:2) - SAME) && all(b(3:4) <= L.area(3:4) + SAME);
if tf && ~isempty(L.block)
    tf = b(1) >= L.block(3) - SAME || b(3) <= L.block(1) + SAME || b(2) >= L.block(4) - SAME || b(4) <= L.block(2) + SAME;
end
end
