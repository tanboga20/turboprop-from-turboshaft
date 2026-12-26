function L = jointLoad(H, xy)
%JOINTLOAD What the joint of the housing asks of its bolts at the limit load.
%   L = gbd.calc.bolt.jointLoad(H, xy): H the housings {H1, H2} of
%   gbd.calc.housingfea.designHousing at the limit load, with the moment of the propeller in
%   both senses; xy the places of the bolts, rows [x y] [mm]. The housing is held at its engine
%   side, so the joint carries what all bearings and the ring gear ahead of it take. A plate
%   between two stages has such a plane on either side, both held by the same bolts. With the
%   force F and the moment M of these about the middle of the bolts, in the joint plane, the
%   worse plane and the worse sense taken:
%     Dt   twice the mean distance of the bolts from their middle [mm]
%     FA   the most loaded bolt [N], F_z/n + the share of the bending moment of a stiff flange,
%          which grows with the distance from the middle
%     T    |M_z| + F_xy D_t/2 [N m]: friction also carries the lateral force; the dowels are left
%          out
%     n    the number of bolts

mid = mean(xy, 1);
arm = xy - mid;
n = size(xy, 1);
Dt = 2 * mean(vecnorm(arm, 2, 2));
[FA, T] = deal(0);
for h = [H{:}]
    for joint = unique([h.joint, h.joint + h.plate])
        s = h.seats([h.seats.z0] + [h.seats.B] / 2 >= joint);
        F = vertcat(s.F);
        r = [[s.x].' - mid(1), [s.y].' - mid(2), [s.z0].' + [s.B].' / 2 - joint];
        M = sum(cross(r, F(:, 1:3), 2), 1) / 1000 + [0, 0, sum(F(:, 4))];      % N m
        share = 1000 * arm * ((arm.' * arm) \ [-M(2); M(1)]);
        FA = max(FA, sum(F(:, 3)) / n + max(share));
        T = max(T, abs(M(3)) + norm(sum(F(:, 1:2), 1)) * Dt / 2000);
    end
end
L = struct('Dt', Dt, 'FA', max(FA, 0), 'T', T, 'n', n);
end
