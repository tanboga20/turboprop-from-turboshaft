function C = circlesOf(X, A, r)
%CIRCLESOF What the housing of an accessory train X encloses: rows [x y D].
%   The gear tips with gap_wall and the wall, the bearing seats with the metal about them, the
%   pads, and on the nose of the reducer the ring for the bolts (W.ring, its diameter).

W = X.W;
C = zeros(0, 3);
if W.ring > 0
    C = [W.shafts(1).xy, W.ring];
end
for g = W.gears
    C(end + 1, :) = [W.shafts(g.shaft).xy, (g.z + 2) * g.mn + 2 * (r.gap_wall + r.wall)]; %#ok<AGROW>
end
for s = W.shafts
    C(end + 1, :) = [s.xy, max(s.D_seat + 2 * r.boss, s.d + 2 * (r.gap_wall + r.wall))]; %#ok<AGROW>
    if s.acc > 0
        C(end + 1, :) = [s.xy, A(s.acc).D_pad]; %#ok<AGROW>
    end
end
end
