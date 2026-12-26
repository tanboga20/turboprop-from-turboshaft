function p = balloon(n, center, target, h, d)
%BALLOON An item number in a circle with a line to its part.
%   p = gbd.cad.drw.balloon(n, center, target, h)      a circle 3h wide about center [x y]
%   p = gbd.cad.drw.balloon(n, center, target, h, d)   or one of the diameter d [mm]
%   n is the item number (a text or a whole number), h the height of its digits, target
%   [x y] the point on the part, where the line ends in a dot; a target inside the circle
%   gets no line. p are elements of gbd.cad.drw.prim: circle and number on the layer
%   'balloon', the line and its dot on 'leader'.
%
%   Assumptions of the app: the diameter, three digits fit in it; lines h/10 wide; the
%   dot, 0.35 h wide, is a circle whose line is as wide as its radius, since a sheet has
%   no filled areas.

if nargin < 5
    d = 3 * h;
end
prim = @gbd.cad.drw.prim;
opts = {'lw', h / 10};
p = [prim('circle', center, d / 2, 'layer', 'balloon', opts{:}), ...
    prim('text', center, char(string(n)), h, 'cm', 'layer', 'balloon', opts{:})];
v = target - center;
far = hypot(v(1), v(2));
if far > d / 2
    dot = 0.35 * h;
    p = [p, prim('line', [center + v * d / 2 / far; target], 'layer', 'leader', opts{:}), ...
        prim('circle', target, dot / 4, 'layer', 'leader', 'lw', dot / 2)];
end
end
