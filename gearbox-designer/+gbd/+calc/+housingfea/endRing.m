function [inNose, atEnd, z] = endRing(H, s)
%ENDRING Whether a bearing seat lies in a nose of the housing, and the ring round the bore at its free end.
%   [inNose, atEnd, z] = gbd.calc.housingfea.endRing(H, s): H the housing of gbd.calc.housingfea.readHousing, s one of
%   its seats, of a bearing or of the rest of its liner; for any other hole both are false. A boss that
%   stands out of an end without a nose lies in none. atEnd is true for a seat that reaches the free end of
%   the nose. The seats that follow each other from there with the same diameter are one bore. Round it the
%   housing has a ring, z = [z0 z1] [mm] along the shaft (gbd.cad.plan.noseRing). z is given for every seat
%   of this nose, [] where no bore reaches its end.

NEAR = 0.5;                                          % [mm] the page rounds its lengths
isBore = @(q) ~any(strcmp(q.role, {'ring', 'pass', 'relief'})) && hypot(q.x, q.y) < 1e-6;
zm = s.z0 + s.B / 2;
inNose = isBore(s) && (zm > H.L && H.nose > 0 || zm < 0 && H.back > 0);
[atEnd, z] = deal(false, []);
if ~inNose
    return
end
way = 1 - 2 * (zm < 0);
free = H.L + H.nose;
if way < 0
    free = -H.back;
end
atEnd = abs(s.z0 + s.B * (way > 0) - free) < NEAR;
[edge, D] = deal(free, NaN);
rest = H.seats(arrayfun(isBore, H.seats));
while ~isempty(rest)
    ends = [[rest.z0]; [rest.z0] + [rest.B]];
    k = find(abs(ends(1 + (way > 0), :) - edge) < NEAR & (isnan(D) | abs([rest.D] - D) < NEAR), 1);
    if isempty(k)
        break
    end
    [edge, D] = deal(ends(1 + (way < 0), k), rest(k).D);
    rest(k) = [];
end
if edge ~= free
    z = gbd.cad.plan.noseRing(sort([edge, free]), way, H.thick);
end
end
