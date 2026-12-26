function life = planetLife(zs, zp, zr, N, ns, in)
%PLANETLIFE The life factors of the sun, the planets and the ring of a planetary stage.
%   life = gbd.arch.stage.planetLife(zs, zp, zr, N, ns, in) is gbd.arch.stage.gearLife for
%   the sun, a planet and the ring, in this order, of a stage with the sun at ns [rpm], the
%   carrier as output and the ring fixed. Load cycles of a tooth in a minute, all in the
%   carrier:
%     sun     N (n_s - n_c), once with every planet
%     planet  (n_s - n_c) z_s/z_p: each flank meets one of the two mates once a turn; the
%             root is bent both ways in that turn, which is one cycle of reversed bending
%             (Y_M, in.YM_planet)
%     ring    N n_c, nitrided or carburized (gbd.arch.stage.ringSteel)
%   with n_c = n_s/(1 + z_r/z_s).

n_c = ns ./ (1 + zr ./ zs);
life = gbd.arch.stage.gearLife(in, [N .* (ns - n_c), (ns - n_c) .* zs ./ zp, N .* n_c], {'case', 'case', gbd.arch.stage.ringSteel(in)});
end
