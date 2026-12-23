function [p, t] = dimPrims(d, mm)
%DIMPRIMS A dimension of a sheet as elements, as the preview draws it.
%   [p, t] = gbd.cad.drw.dimPrims(d, mm): d an element of sheet.dims, mm the sizes of the
%   drawing rules (R.mm). p are elements of gbd.cad.drw.prim on the layer 'dim': the dimension
%   line, its arrows, the extension lines and the box round a theoretically exact size. t is the text: text, h, at (its middle [x y])
%   and turned, true when it is read from the right (turned 90° anticlockwise), which an
%   element cannot say.

line = {'layer', 'dim', 'lw', mm.line_thin};
p = gbd.cad.drw.prim('line', d.line, line{:});
for q = d.ext.'
    p = [p, gbd.cad.drw.prim('line', reshape(q, 2, 2).', line{:})]; %#ok<AGROW>
end
for k = 1:size(d.tips, 1)
    if size(d.tips, 1) == 1                % a radius
        back = d.line(end - 1, :) - d.line(end, :);
    else
        back = d.tips(3 - k, :) - d.tips(k, :);
        if ~d.inside
            back = -back;
        end
    end
    p = [p, arrowHead(d.tips(k, :), back, mm.arrow_length, 'dim')]; %#ok<AGROW>
end
if d.basic
    half = [gbd.cad.drw.textWidth(d.text, mm.text_dim) / 2 + 0.35 * mm.text_dim, 0.8 * mm.text_dim];
    if d.turned
        half = fliplr(half);
    end
    p = [p, gbd.cad.drw.prim('line', d.textAt + half .* [-1 -1; 1 -1; 1 1; -1 1; -1 -1], line{:})];
end
t = struct('text', d.text, 'h', mm.text_dim, 'at', d.textAt, 'turned', d.turned);
end
