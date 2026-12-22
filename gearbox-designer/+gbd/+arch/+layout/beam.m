function B = beam(L, loads)
%BEAM Bearing reactions and largest bending moment of a shaft on two bearings.
%   B = gbd.arch.layout.beam(L, loads)
%
%   The shaft is a beam on two simple supports, the bearings at x = 0 and x = L [mm].
%   loads is a struct array, one element per loaded section, with the fields
%     x        place of the section [mm]: between the bearings (0 to L) or beyond the
%              bearing at L (overhung)
%     F1, F2   transverse forces in two perpendicular planes [N]
%     C1, C2   point couples in those planes [N·m]
%   In each plane the reactions follow from the moments about the bearing at 0:
%   R_L = sum(F x + 1000 C)/L and R_0 = sum(F) - R_L, so a positive couple loads the
%   bearing at L as a positive force does; the bending moment at a section x is
%   R_0 x + R_L max(x - L, 0) - sum over the loads before x of (F (x - x_k) - 1000 C).
%   B has the fields
%     R0, RL   resultant reactions of the two planes at x = 0 and x = L [N]
%     M        largest resultant bending moment [N·m], taken over the bearings and the
%              loaded sections, each on both of its sides (a couple makes a step)
%   A gear at mid-span with the tangential force in plane 1 and the separating force
%   and the couple of the axial force, F_a r, in plane 2 gives the moment and the
%   reaction of legacy rgb_layout (rgb_layout.m:110-111); an overhung weight with a
%   couple gives its propeller shaft reactions (rgb_layout.m:63-66).

loads = reshape(loads, 1, []);
x = [loads.x];
F = [loads.F1; loads.F2];
C = 1e3 * [loads.C1; loads.C2];             % N·mm
RL = sum(F .* x + C, 2) / L;
R0 = sum(F, 2) - RL;
M = 0;
for p = unique([0, L, x])
    for before = {x < p, x <= p}            % the loads on the two sides of the section at p
        k = reshape(find(before{1}), 1, []);
        m = R0 * p + RL * max(p - L, 0) - sum(F(:, k) .* (p - x(k)) - C(:, k), 2);
        M = max(M, norm(m));
    end
end
B = struct('R0', norm(R0), 'RL', norm(RL), 'M', M / 1e3);
end
