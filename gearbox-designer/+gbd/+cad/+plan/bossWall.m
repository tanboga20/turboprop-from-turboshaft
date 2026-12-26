function [t, zone] = bossWall(cast, xy, z)
%BOSSWALL How thick the metal round a bearing seat of the housing is.
%   [t, zone] = gbd.cad.plan.bossWall(cast, xy, z): cast is P.layout.cast of gbd.cad.partPlan, xy [mm] the
%   axis of the seat, z the middle of it. t [mm] and its zone in gbd.cad.plan.thickness: hub outside a nose,
%   nose in one. A boss that stands out of an end without a nose is hub too. Round the seat at the free
%   end of a nose stands the ring of gbd.cad.plan.noseRing: its zone is tip, and t is the mean along the seat.

k = find(~isnan(cast.zones(:, 3)) & cast.zones(:, 1) <= z & cast.zones(:, 2) >= z, 1);
zone = 'nose';
if isempty(k) || hypot(xy(1), xy(2)) >= 1e-6
    zone = 'hub';
end
t = cast.thick.(zone);
if strcmp(zone, 'hub')
    return
end
way = 1 - 2 * (k == 1);
free = cast.zones(k, 1 + (way > 0));
for q = reshape(cast.walls, 1, [])
    for s = q.seats.'
        ends = s(5) + [0, s(4)];
        if hypot(s(1), s(2)) < 1e-6 && z > ends(1) && z < ends(2) && abs(ends(1 + (way > 0)) - free) < 1e-6
            zone = 'tip';
            t = t + max(cast.thick.tip - t, 0) * diff(gbd.cad.plan.noseRing(ends, way, cast.thick)) / s(4);
            return
        end
    end
end
end
