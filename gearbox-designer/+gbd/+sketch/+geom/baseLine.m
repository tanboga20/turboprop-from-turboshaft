function p = baseLine(q)
%BASELINE The left end of the base line of a text.
%   p = gbd.sketch.geom.baseLine(q), q an element 'text' of gbd.sketch.prims with its anchor
%   and its angle.

back = [gbd.cad.drw.textWidth(q.text, q.h) * (find('lcr' == q.anchor(1)) - 1), ...
    q.h * (find('bmt' == q.anchor(2)) - 1)] / 2;
a = sum(q.a0);                                      % [] is 0
p = q.p - [back(1) * cosd(a) - back(2) * sind(a), back(1) * sind(a) + back(2) * cosd(a)];
end
