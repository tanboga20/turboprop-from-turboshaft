function p = arrowHead(tip, back, len, layer)
%ARROWHEAD A filled arrow head as elements of gbd.cad.drw.prim.
%   p = arrowHead(tip, back, len, layer): its point at tip [x y], back the direction to its
%   tail, len its length [mm]; a third as wide as long, filled with lines from the point.
back = back / hypot(back(1), back(2));
side = [-back(2), back(1)];
p = gbd.cad.drw.prim();
for t = -1:0.25:1
    p = [p, gbd.cad.drw.prim('line', [tip; tip + len * back + t * len / 6 * side], 'layer', layer, 'lw', 0.18)]; %#ok<AGROW>
end
end
