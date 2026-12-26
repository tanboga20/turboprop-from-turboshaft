function p = crossAt(c, r)
%CROSSAT The centre lines of a circle of the radius r about c.

p = styled([gbd.cad.drw.prim('line', c + [-r 0; r 0]), gbd.cad.drw.prim('line', c + [0 -r; 0 r])], 'centre');
end
