function V = revolved(rz)
%REVOLVED Volume of a closed profile turned about the axis.
%   V = revolved(rz) [mm³]: rz a path of gbd.cad.profileArea, or the corners [r z] of a
%   polygon; Pappus, 2 pi rc A.

if ~isstruct(rz)
    rz = polygon(rz);
end
[A, rc] = gbd.cad.profileArea(rz);
V = 2 * pi * rc * A;
end
