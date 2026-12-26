function [p, w] = frame(cells, x, y, h)
%FRAME A tolerance frame as elements of a sheet.
%   [p, w] = gbd.cad.drw.frame(cells, x, y, h): cells is a row of the compartments that
%   gbd.calc.gdt.frame writes, {'⌖', 'Ø0,02 Ⓜ', 'A', 'B-C'}: the symbol (or the name) of
%   the characteristic, the tolerance, the datums in their order. (x, y) is the lower left
%   corner of the frame, h the height of its letters, 2h the height of the frame, w its
%   width [mm]. p are elements of gbd.cad.drw.prim on the layer 'gdt': the characteristic,
%   the diameter sign and the circle about M and L are drawn, only the value, CZ (a common
%   pattern of zones, 'Ø0,008 CZ'), these two letters and the datums are texts.
%
%   Height 2h, first compartment square, lines h/10 wide and at least twice that, and
%   0.7 mm, between a line and the letters: ISO 7083:1983 as its public preview at iTeh
%   Standards shows it (cdn.standards.iteh.ai/samples/13655, read 2026-12-22). The space
%   of 0.35 h beside the letters, the sizes of the diameter sign and of the circled letter
%   (0.8 h in a circle of 1.5 h) are assumptions of the app: they fit in the frame and
%   read well.

d = h / 10;
pad = max(0.35 * h, 0.7 + d / 2);                   % from the middle of a line to the text
opts = {'layer', 'gdt', 'lw', d};
prim = @gbd.cad.drw.prim;
H = 2 * h;
p = gbd.cad.drw.symbol(cells{1}, x + 0.3 * h, y + 0.3 * h, 1.4 * h);
edges = [0, H];
for k = 2:numel(cells)
    at = edges(end) + pad;
    parts = regexp(strrep(char(cells{k}), ' ', ''), 'Ø|Ⓜ|Ⓛ|CZ|((?!CZ)[^ØⓂⓁ])+', 'match');
    for j = 1:numel(parts)
        if j > 1
            at = at + (0.2 + 0.3 * strcmp(parts{j}, 'CZ')) * h;
        end
        switch parts{j}
            case 'Ø'
                c = [x + at + 0.38 * h, y + h];
                p = [p, prim('circle', c, 0.36 * h, opts{:}), ...
                    prim('line', c + h * [-0.38 -0.5; 0.38 0.5], opts{:})]; %#ok<AGROW>
                at = at + 0.76 * h;
            case {'Ⓜ', 'Ⓛ'}
                c = [x + at + 0.75 * h, y + h];
                letter = 'ML';
                p = [p, prim('circle', c, 0.75 * h, opts{:}), ...
                    prim('text', c, letter(1 + strcmp(parts{j}, 'Ⓛ')), 0.8 * h, 'cm', opts{:})]; %#ok<AGROW>
                at = at + 1.5 * h;
            otherwise
                p = [p, prim('text', [x + at, y + h], parts{j}, h, 'lm', opts{:})]; %#ok<AGROW>
                at = at + gbd.cad.drw.textWidth(parts{j}, h);
        end
    end
    edges(end + 1) = at + pad; %#ok<AGROW>
end
w = edges(end);
for e = edges
    p = [p, prim('line', [x + e, y; x + e, y + H], opts{:})]; %#ok<AGROW>
end
p = [p, prim('line', [x, y; x + w, y], opts{:}), prim('line', [x, y + H; x + w, y + H], opts{:})];
end
