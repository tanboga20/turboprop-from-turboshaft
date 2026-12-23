function f = lifeFactors(f, life, k)
%LIFEFACTORS The rating factors f with the life factors of the two gears of a mesh.
%   f = gbd.arch.stage.lifeFactors(f, life, k) writes the factors of the gears k = [k1 k2]
%   of life (gbd.arch.stage.gearLife) into the fields ZNT, YNT (gear 1) and ZNT2, YNT2
%   (gear 2) legacy iso6336_lite reads.

[f.ZNT, f.ZNT2] = deal(life.Z(k(1)), life.Z(k(2)));
[f.YNT, f.YNT2] = deal(life.Y(k(1)), life.Y(k(2)));
end
