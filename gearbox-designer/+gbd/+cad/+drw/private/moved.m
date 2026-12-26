function p = moved(p, by)
%MOVED Elements of gbd.cad.drw.prim moved by [dx dy] mm.
for k = 1:numel(p)
    p(k).p = p(k).p + by;
end
end
