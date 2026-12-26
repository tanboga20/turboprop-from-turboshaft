function [on, side, part, angle] = gaps(H, X)
%GAPS The places of a housing between two ribs where its stress has to be known.
%   [on, side, part, angle] = gbd.calc.housingfea.gaps(H, X): H the housing (gbd.calc.housingfea.readHousing),
%   X 3xN points of its half x >= 0 [mm]. on is PxN logical, the points that lie in each of the P places.
%   side ('front' or 'back'), part and angle, that of the middle of the gap [deg] from the x axis, are 1xP.
%   A nose stands on a flat wall, and its foot carries the bending of the propeller. At its free end the
%   ring round the bearing bends between the ribs. A place is one gap between two ribs (without ribs
%   one of twelve equal sectors), and its part is
%     wall   the wall round the foot
%     nose   the nose at its foot
%     ring   the outer face of the metal round one bearing seat of the nose, a place for each seat
%   Foot means no further from it than the wall thickness and sqrt(r t), the length over which the bending
%   at the edge of a shell dies away (r the outer radius of the nose, t the wall).

[on, side, part, angle] = deal(false(0, size(X, 2)), {}, {}, []);
n = 12;
if ~isempty(H.ribs)
    n = H.ribs.n;
end
[radius, turn] = deal(hypot(X(1, :), X(2, :)), atan2d(X(2, :), X(1, :)));
t = H.thick;
R = H.nose_d / 2 + t.nose;
OUT = 1.025;                                         % so far the corners of a polygon may lie outside its circle
near = max(t.front, t.nose) + sqrt(R * max(t.front, t.nose));
middle = 90 + 180 / n + 360 / n * (0:n - 1);
middle = mod(middle + 180, 360) - 180;
middle = middle(cosd(middle) > 1e-9);                % the half that is modelled
sides = {'front', H.nose, H.L, 1, t.front; 'back', H.back, 0, -1, t.rear};
for k = 1:2
    [name, len, foot, way, deep] = sides{k, :};
    if len <= 0
        continue
    end
    ahead = way * (X(3, :) - foot);                  % along the nose, from the outer face of the wall
    parts = {'wall', radius > OUT * R & radius < R + near & ahead < 1e-6 & ahead > -deep - 1e-6; ...
        'nose', radius <= OUT * R & ahead > 0 & ahead < near};
    for s = reshape(H.seats, 1, [])
        if hypot(s.x, s.y) < 1e-6 && way * (s.z0 + s.B / 2 - foot) > 0 && ~any(strcmp(s.role, {'ring', 'pass', 'relief'}))
            [~, atEnd, z] = gbd.calc.housingfea.endRing(H, s);
            [low, high] = deal(s.D / 2 + 0.9 * t.nose, OUT * R);
            if atEnd
                [low, high] = deal(s.D / 2 + 0.9 * max(t.tip, t.nose), OUT * (s.D / 2 + max(t.tip, t.nose)));
            else
                ends = s.z0 + [0, s.B];              % what of it the ring does not cover
                if ~isempty(z)
                    ends(1 + (way > 0)) = way * min(way * ends(1 + (way > 0)), way * z(1 + (way < 0)));
                    if diff(ends) < t.nose           % closer to a corner than any stress is read
                        continue
                    end
                end
                z = ends;
            end
            parts(end + 1, :) = {'ring', radius > low & radius <= high & X(3, :) > z(1) - 1e-6 & X(3, :) < z(2) + 1e-6}; %#ok<AGROW>
        end
    end
    for a = middle
        inside = abs(mod(turn - a + 180, 360) - 180) < 180 / n;
        for p = parts.'
            on(end + 1, :) = inside & p{2}; %#ok<AGROW>
            [side{end + 1}, part{end + 1}, angle(end + 1)] = deal(name, p{1}, a); %#ok<AGROW>
        end
    end
end
end
