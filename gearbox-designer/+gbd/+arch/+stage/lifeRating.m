function r = lifeRating(r, life, k, mn)
%LIFERATING A rating with the life factors of its gears and the size factor of their teeth.
%   r = gbd.arch.stage.lifeRating(r, life, k, mn) takes the rating r of iso6336_lite made
%   with the life factors life.Zfull and life.Yfull for both gears and gives it with those
%   of the gears k = [k1 k2] of life (gbd.arch.stage.gearLife). The permissible stresses, and
%   so the safety factors, are proportional to them. The bending safeties also take the size
%   factor Y_X of the module mn [mm] (gbd.calc.shared.sizeFactor), which iso6336_lite leaves
%   at 1. No other field changes. The static check has the life factors of its own load, and
%   its size factor is 1: it does not come here.

z = life.Z(k) / life.Zfull;
y = life.Y(k) / life.Yfull * gbd.calc.shared.sizeFactor(mn);
r.S_H1 = r.S_H1 * z(1);
r.S_H2 = r.S_H2 * z(2);
r.S_H = min(r.S_H1, r.S_H2);
r.S_F1 = r.S_F1 * y(1);
r.S_F2 = r.S_F2 * y(2);
end
