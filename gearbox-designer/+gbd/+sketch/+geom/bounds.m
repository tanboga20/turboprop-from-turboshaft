function b = bounds(p)
%BOUNDS The box around elements of a drawing, turned texts included.
%   b = gbd.sketch.geom.bounds(p), p elements of gbd.cad.drw.prim whose texts may have an
%   angle in a0 (gbd.sketch.prims), is [x0 y0 x1 y1], [] for no element. An upright text
%   counts as in gbd.cad.drw.bounds, a turned one with the box around its turned box.

b = gbd.cad.drw.bounds(p(~turned(p)));
for q = p(turned(p))
    c = gbd.cad.drw.bounds(setfield(q, 'p', [0 0])); %#ok<SFLD>
    x = c([1 3 3 1]);
    y = c([2 2 4 4]);
    X = q.p(1) + x * cosd(q.a0) - y * sind(q.a0);
    Y = q.p(2) + x * sind(q.a0) + y * cosd(q.a0);
    b = [min([b(1:end / 2); X(:), Y(:)], [], 1), max([b(end / 2 + 1:end); X(:), Y(:)], [], 1)];
end
end

function tf = turned(p)
tf = arrayfun(@(q) strcmp(q.type, 'text') && ~isempty(q.a0) && q.a0 ~= 0, p);
end
