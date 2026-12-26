function s = spigotOf(P, L)
%SPIGOTOF The collar of a box behind the reducer that closes the way of the oil between the two.
%   s = spigotOf(P, L): P the part plan of the reducer, L the layout of the box or as much of it
%   as front, take and z_face. The box stands off the shaft that drives it: the screws of a ring
%   need room there, or a longer boss beside it. A collar of its base bridges that distance. It
%   ends on the ring that keeps the liner, inside the screws, and is as wide as the liner.
%   So it stays clear of the rings of all other shafts: each straight edge between two rings
%   lies beyond the liner (gbd.cad.plan.holdsBeside). Without a ring it ends on the boss of the
%   bearing, and round a shaft that has no bearing there, as the floating one of M2 and M4, on
%   the face of the reducer; it is a housing wall wide then. An O-ring in its end face seals it; the groove is not drawn.
%   s has D = [inside, outside] and z = [the plane of the box, the end]. It is [] in front of the
%   reducer (standOf) and where there is no distance.

s = [];
if L.front
    return
end
rule = @gbd.cad.rule;
D = [];
on = L.take.z;
for h = [P.layout.liners.hold]
    if h.side < 0 && norm(h.xy - L.take.xy) < 1e-6
        D = [h.ring.D_i, h.D_out];
        on = h.ring.z(1);
    end
end
if isempty(D)
    D = L.take.d_o + 2 * rule('running_clearance') + [0, 2 * rule('housing_wall')];
    for p = P.parts(startsWith({P.parts.id}, 'brg_'))
        for q = reshape(p.instances, 1, [])
            if norm(q.t(1:2) - L.take.xy) < 1e-6 && abs(q.t(3) - L.take.z) < 1e-6
                D = p.bearing.D + [0, 2 * rule('housing_wall')];
            end
        end
    end
end
if on - L.z_face > 1e-6
    s = struct('D', D, 'z', [L.z_face, on]);
end
end
