function [t, zone] = wallAt(H, X)
%WALLAT How thick the housing is at some points, and the zone each of them lies in.
%   [t, zone] = gbd.calc.housingfea.wallAt(H, X): H the housing of gbd.calc.housingfea.readHousing, X
%   3xN points in it [mm]. t [mm] is 1xN, zone 1xN the number of the zone in
%   gbd.calc.housingfea.zoneNames: shell, rear, front, nose, tip, hub, plate, flange, rib. A bearing
%   seat and the metal round it belong to hub, in a nose to the nose. The ring at its free end
%   (gbd.calc.housingfea.endRing) is tip, and its t the smaller one of width and height; what stands out of the
%   outline is flange, and rib beside a nose. In the elements a polygon stands for each circle. Its corners
%   lie up to 2.4 % outside (gbd.calc.housingfea.seatFaces), and they still belong to the wall.

names = gbd.calc.housingfea.zoneNames();
is = @(name) find(strcmp(names, name));
T = H.thick;
z = X(3, :);
r = hypot(X(1, :), X(2, :));
[EPS, OUT] = deal(1e-6, 1.025);
zone = is('shell') * ones(1, size(X, 2));
zone(z >= -EPS & z <= T.rear + EPS) = is('rear');
zone(z >= H.L - T.front - EPS & z <= H.L + EPS) = is('front');
for w = H.walls
    if H.plate == 0 && w > H.joint || w > H.joint + H.plate
        zone(abs(z - w) <= T.front / 2 + EPS) = is('front');
    else
        zone(abs(z - w) <= T.rear / 2 + EPS) = is('rear');
    end
end
if H.plate > 0
    zone(z >= H.joint - EPS & z <= H.joint + H.plate + EPS) = is('plate');
end
% what stands out of the outline at the joint
p = gbd.calc.housingfea.outlinePoints(H.outline + [0 0 0.2]);
at = find(abs(z - H.joint - H.plate / 2) < H.plate / 2 + gbd.cad.rule('housing_flange_t') + EPS);
at = at(~inpolygon(X(1, at), X(2, at), p(:, 1), p(:, 2)));
zone(at) = is('flange');
width = Inf;                                         % of the ring at the free end of a nose
noses = z > H.L + EPS | z < -EPS;
zone(noses) = is('nose');
R = H.nose_d / 2 + T.nose;
zone(noses & r > OUT * R) = is('rib');
for s = reshape(H.seats, 1, [])
    if any(strcmp(s.role, {'ring', 'pass', 'relief'}))
        continue
    end
    [name, t, ends] = deal('hub', T.hub, s.z0 + [0, s.B]);
    [inNose, atEnd, ring] = gbd.calc.housingfea.endRing(H, s);
    if inNose && ~atEnd
        continue                                     % it lies in the wall of the nose
    elseif inNose
        [name, t, ends] = deal('tip', max(T.tip, T.nose), ring);
        width = diff(ring);
    end
    near = hypot(X(1, :) - s.x, X(2, :) - s.y) <= OUT * (s.D / 2 + t) & z >= ends(1) - EPS & z <= ends(2) + EPS;
    zone(near) = is(name);
end
each = gbd.calc.housingfea.zoneWalls(H);
t = each(zone);
t(zone == is('tip')) = min(each(is('tip')), width);
end
