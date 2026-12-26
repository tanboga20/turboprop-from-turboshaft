function env = envelope(p1, p2, b1, b2, in)
% The housing envelope of a pair of stages with the parts p1 and p2 (stageParts) and the face
% widths b1 and b2: a cylinder around the one axis, a = 0, D_z = max(D_h1, D_h2) + 30, L_g =
% (b_1 + 2 t_c1 + 30) + (b_2 + 2 t_c2 + 30) + 200. D_z also has what the oil asks for
% (gbd.arch.layout.sumpGrowth of the inputs in).
env = struct('a', 0, 'D_h1', p1.D_h, 'D_h2', p2.D_h, 'D_z', max(p1.D_h, p2.D_h) + 30 + gbd.arch.layout.sumpGrowth(in), ...
    'L_g', (b1 + 2 * p1.t_c + 30) + (b2 + 2 * p2.t_c + 30) + 200);
end
