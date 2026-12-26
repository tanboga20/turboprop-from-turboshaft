function z = noseRing(z, way, t)
%NOSERING Where the ring round the outer bearing of a nose lies along the shaft.
%   z = gbd.cad.plan.noseRing(z, way, t): z [z0 z1] of the seat at the free end of the nose [mm], way 1
%   for a nose towards larger z and -1 for one towards smaller z, t the thicknesses of the zones
%   (gbd.cad.plan.thickness). The ring stands at the free end. It is rule('ring_b_ratio') times as wide as
%   the wall of the nose is thick, at most as wide as the seat. Behind it the seat lies in this wall alone.
%   The propeller bends the free end of the nose out of round, and what resists is the height of
%   the ring: b h^2 at the weight b h. So a narrow high ring is lighter than a wide low one.
%   With a wall as thin as its other loads allow, a ring as narrow as the wall is not enough: the whole nose
%   had to become thicker for it. Not wider than twice the wall: a casting wants no thick lump beside a thin one.

b = min(gbd.cad.rule('ring_b_ratio') * t.nose, diff(z));
if way > 0
    z = [z(2) - b, z(2)];
else
    z = [z(1), z(1) + b];
end
end
