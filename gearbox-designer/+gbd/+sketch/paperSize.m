function s = paperSize(P)
%PAPERSIZE The size of a sheet of paper [width height] in mm.
%   s = gbd.sketch.paperSize() has a field for each size, [short long]: A4 to A0 as every
%   printer names them (ISO 216, whose text was not read; the printers of Windows give the
%   same sizes to 0.3 mm, and gbd.cad.drw.layoutSheet has A3 to A1).
%   s = gbd.sketch.paperSize(P), P the paper of a drawing (gbd.sketch.paper), is its width
%   and height as it lies: upright on its short side or not.

s = struct('A4', [210 297], 'A3', [297 420], 'A2', [420 594], 'A1', [594 841], 'A0', [841 1189]);
if nargin > 0
    s = s.(P.size);
    if ~P.upright
        s = s([2 1]);
    end
end
end
