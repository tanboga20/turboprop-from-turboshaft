function r = lifeRating(r, life, k)
%LIFERATING A rating with the life factors of its gears.
%   r = gbd.arch.stage.lifeRating(r, life, k) takes the rating r of legacy iso6336_lite made
%   with the life factors life.Zfull and life.Yfull for both gears and gives it with those
%   of the gears k = [k1 k2] of life (gbd.arch.stage.gearLife). The permissible stresses, and
%   so the safety factors, are proportional to them; no other field changes.

z = life.Z(k) / life.Zfull;
y = life.Y(k) / life.Yfull;
r.S_H1 = r.S_H1 * z(1);
r.S_H2 = r.S_H2 * z(2);
r.S_H = min(r.S_H1, r.S_H2);
r.S_F1 = r.S_F1 * y(1);
r.S_F2 = r.S_F2 * y(2);
end
