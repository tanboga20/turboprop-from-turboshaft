function s = standOf(P, L)
%STANDOF The collar on the nose of the reducer that carries the box past the ring of a liner.
%   s = standOf(P, L): P the part plan of the reducer, L the layout of the box or as much of it
%   as front, take and z_face. s is [] behind the reducer, where the box brings a collar of its
%   own (spigotOf), and where no ring stands before the last bearing of the nose.
%   Else D = [inside, outside] of the collar, z where it stands on the housing, along the
%   thickening for the screws and on to the box, and bore where it is open for the ring.

s = [];
if ~L.front
    return
end
for h = [P.layout.liners.hold]
    if h.side > 0 && norm(h.xy - L.take.xy) < 1e-6
        D = h.ring.D_o + 2 * gbd.cad.rule('running_clearance');
        s.D = [D, max(D + 2 * gbd.cad.rule('housing_wall'), h.pad.D)];
        s.z = [h.pad.z(1), L.z_face];
        s.bore = [h.pad.z(2), L.z_face];
    end
end
end
