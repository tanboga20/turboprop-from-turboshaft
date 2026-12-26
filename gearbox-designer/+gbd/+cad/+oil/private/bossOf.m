function r = bossOf(od)
%BOSSOF The radius [mm] of the local boss round the seat of a tube's end in the housing.
%   r = bossOf(od): od the outer diameter of the tube. One wall round the oilway of drill_min
%   that goes on behind the tube, and at least 3 mm round the tube itself (assumption of the
%   app).

r = max(gbd.cad.rule('housing_wall') + gbd.cad.oil.size('drill_min') / 2, od / 2 + 3);
end
