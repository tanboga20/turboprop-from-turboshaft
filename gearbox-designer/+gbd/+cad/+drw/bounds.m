function b = bounds(p)
%BOUNDS The box around elements of a sheet.
%   b = gbd.cad.drw.bounds(p), p elements of gbd.cad.drw.prim, is [x0 y0 x1 y1] in mm; []
%   for no element. Lines count without their width. A text counts with the full height of
%   the font: 0.3 h under its base line for the tails (g, ş) and 1.27 h above it for the
%   marks on capitals (İ, Ğ), after the descent 434 and the ascent 1854 of 2048 of Arial
%   (gbd.cad.drw.textWidth).

b = [];
for e = p
    switch e.type
        case 'line'
            xy = e.p;
        case 'circle'
            xy = e.p + e.r * [-1 -1; 1 1];
        case 'arc'
            a = [e.a0, e.a1, 90 * (ceil(e.a0 / 90):floor(e.a1 / 90))];      % its ends and its extremes
            xy = e.p + e.r * [cosd(a); sind(a)].';
        case 'text'
            w = gbd.cad.drw.textWidth(e.text, e.h);
            x = e.p(1) - w * (strfind('lcr', e.anchor(1)) - 1) / 2;
            y = e.p(2) - e.h * (strfind('bmt', e.anchor(2)) - 1) / 2;       % the base line
            xy = [x, y - 0.3 * e.h; x + w, y + 1.27 * e.h];
    end
    b = [min([b(1:end / 2); xy], [], 1), max([b(end / 2 + 1:end); xy], [], 1)];
end
end
