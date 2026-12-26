function r = fullRating(r, life, k)
%FULLRATING A rating as it would be with the full torque for the whole life.
%   r = gbd.arch.stage.fullRating(r, life, k) takes the rating r of a mesh whose gears are
%   k = [k1 k2] of life (gbd.arch.stage.gearLife) and gives it with the factors life.Zfull
%   and life.Yfull for both gears: the safety factors the pages show beside those of the
%   mission. It undoes gbd.arch.stage.lifeRating.

z = life.Zfull ./ life.Z(k);
y = life.Yfull ./ life.Y(k);
r.S_H1 = r.S_H1 * z(1);
r.S_H2 = r.S_H2 * z(2);
r.S_H = min(r.S_H1, r.S_H2);
r.S_F1 = r.S_F1 * y(1);
r.S_F2 = r.S_F2 * y(2);
end
