function at = baseLine(q, turn)
%BASELINE The point of the base line under the anchor of a text.
%   at = baseLine(q, turn): q a text of gbd.cad.drw.prim, turn the angle it is written at [deg].
%   The capitals are q.h high, so the base line lies half of that under a text anchored in its
%   middle and all of it under one anchored at its top.

below = struct('b', 0, 'm', 0.5, 't', 1);
at = q.p + below.(q.anchor(2)) * q.h * [sind(turn), -cosd(turn)];
end
