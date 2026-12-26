function drawSymbol(ax, characteristic, cx, cy, s, ink)
%DRAWSYMBOL The symbol of a geometric characteristic, drawn with lines.
%   drawSymbol(ax, characteristic, cx, cy, s, ink) draws into the axes ax the symbol of a
%   characteristic of gbd.calc.gdt.rules, centred on (cx, cy), its half height s in the
%   units of y, in the colour ink. The shape is the one of the drawing sheets
%   (gbd.cad.drw.symbol).

q = 0.62;       % a unit of x over one of y as seen in the frame drawing (wider than high)
for e = gbd.cad.drw.symbol(characteristic, -1, -1, 2)
    xy = e.p;
    if ~strcmp(e.type, 'line')
        a = linspace(0, 360, 73);
        if strcmp(e.type, 'arc')
            a = linspace(e.a0, e.a1, 37);
        end
        xy = e.p + e.r * [cosd(a); sind(a)].';
    end
    plot(ax, cx + s * q * xy(:, 1), cy + s * xy(:, 2), '-', 'Color', ink, 'LineWidth', 1.5);
end
end
