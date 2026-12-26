function D = ringD(d_o, D_brg)
%RINGD The outer diameter of a ring that is a shoulder on a shaft.
%   D = gbd.cad.plan.ringD(d_o, D_brg): d_o the diameter of the shaft, D_brg the outer diameters
%   of its bearings [mm]. D = d_o + shoulder_ratio (min(D_brg) - d_o), the shoulder of the smallest
%   bearing (gbd.cad.part.shaft). Such rings stand where a shaft has no shoulder of its own
%   (gbd.cad.plan.spacers), and a hole in a wall that a shaft passes is as much larger. A bearing
%   no larger than the shaft does not count (it was chosen by hand and has its own finding);
%   D = d_o when no other is left: there is no room for a ring.

D_brg = D_brg(D_brg > d_o);
if isempty(D_brg)
    D = d_o;
    return
end
D = d_o + gbd.cad.rule('shoulder_ratio') * (min(D_brg) - d_o);
end
