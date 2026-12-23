function [i, side] = planetOut(G, k)
%PLANETOUT A planetary stage in which one planet carries nothing.
%   [i, side] = gbd.calc.special.planetOut(G, k) for the parts G of gbd.calc.special.readParts at k
%   times the take-off torque: one planet bearing of each stage has failed. The planet turns loose
%   without jamming, its teeth are whole, and the N - 1 others carry the torque, the hardest loaded
%   of them g times its load before. i is the item list (gbd.calc.special.item) of the teeth and of
%   the planet bearings of each stage and of its carrier, static, at least 1. side is a struct
%   array: name of the stage, g and F.
%     A sun that a bearing or a stiff shaft holds keeps its place: the others share evenly,
%       g = N/(N - 1),
%     and their mesh forces no longer cancel. The force that is left is that of one planet,
%       F = 1000 T/(N - 1)/(a cos 20 deg)/2,  T the torque of the carrier.
%     A floating sun, as most stages have it, moves until the forces cancel. The planets are equally
%     stiff, so their loads F_i, over the load before, are those of least squares with
%       sum F_i = N,  sum F_i e_i = 0,  e_i the directions of the N - 1 planets:
%     2.00 for four planets (the two beside the gap carry all), 1.81 for five, 1.67 for six. Two
%     or three planets have no such balance: the sun must touch its stop, and g = N/(N - 1).
%   g is the larger of the two. The uneven sharing K_gamma of the whole stage stays in the loads.
%   In reality a broken bearing often jams its planet and its splinters run through the meshes. So
%   this is a look at the load alone and no proof that the gearbox goes on running. No rule asks for
%   it; the failure of a bearing belongs to the safety analysis (14 CFR 33.75, CS-E 510).
%   A stage of two planets has none to spare: g is 2 and one planet carries all.

i = gbd.calc.special.item();
side = struct('name', {}, 'g', {}, 'F', {});
for s = 1:numel(G.carriers)
    c = G.carriers(s);
    g = hardest(c.N);
    side(s) = struct('name', {c.name}, 'g', g, 'F', 1000 * k * c.T / (c.N - 1) / c.a / 2 / cosd(20));
    for q = G.teeth([G.teeth.stage] == s)
        i(end + 1) = gbd.calc.special.item('planet_out', q.name, 'flank', q.SH / sqrt(k * g)); %#ok<AGROW>
        i(end + 1) = gbd.calc.special.item('planet_out', q.name, 'root', q.SF / (k * g)); %#ok<AGROW>
    end
    for q = G.rollers([G.rollers.stage] == s)
        i(end + 1) = gbd.calc.special.item('planet_out', q.name, 'raceway', q.C0 / hypot(k * g * q.P_T + q.P_0, q.F_c)); %#ok<AGROW>
    end
    r = gbd.calc.special.carrierStress(c, k, 1, g);
    i(end + 1) = gbd.calc.special.item('planet_out', c.name, 'yield', c.Re / max([r.pin, r.post, r.plate])); %#ok<AGROW>
end
end

function g = hardest(N)
% The load of the hardest loaded planet when one of N is missing, over its load before.
g = N / (N - 1);
if N >= 4
    p = 2 * pi * (1:N - 1) / N;
    g = max(pinv([ones(1, N - 1); cos(p); sin(p)]) * [N; 0; 0]);
end
end
