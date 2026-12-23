function q = mainQuill(T, T_lim, d_o)
%MAINQUILL The splined quill between a shaft of the reducer and the drive shaft.
%   q = mainQuill(T, T_lim, d_o) for the rated and the static torque [N·m] and the outer
%   diameter d_o of the reducer's shaft [mm], whose bore is 0.6 d_o.
%
%   Both splines are those of the drive pads (30 degrees, flat root, module 1.27 mm, MS3326).
%   The one in the drive shaft has the fewest teeth from 12 on that keep the flank pressure at
%   T within p_all and hold T_lim without yield in the bar under the spline; its engagement is
%   1.5 pitch diameters at most. The one in the reducer's shaft is cut into the wall of its
%   bore, so its teeth begin outside the bore: z_big is the first number with a minor diameter
%   m (z - 1) of the internal spline above the bore, and not below z.
%   q has the fields
%     z, m [mm], D, D_ee, D_ie, L [mm]    the spline in the drive shaft and its engagement
%     D_ei                 major diameter of the spline inside the drive shaft [mm]
%     d_hub                least outer diameter of the drive shaft about it [mm]: no yield at
%                          T_lim, and a wall of one module
%     big                  the spline in the reducer's shaft: z, D, D_ee, D_ei, L, p
%     d_body               the bar between the two [mm]
%     p, p_all [MPa], n_y  yield safety of the bar at T_lim
%     fits                 the reducer's shaft has a wall of one module about the big spline
%     mass [kg]            with 30 mm between the splines
%   The steel is that of the accessory quills (gbd.agb.quillSteel).

mat = gbd.agb.quillSteel();
m = 1.27;
for z = 12:60
    g = gbd.calc.shafthub.spline(m, z, 'flat', 0);
    n_y = mat.sy / sqrt(3) / (16e3 * T_lim / (pi * g.D_ie^3));
    load = 2000 * T / (g.D * z * mat.K_phi * g.h_w * mat.p_all);
    L = max(ceil(load - 1e-9), ceil(mat.L_D(1) * g.D));
    if n_y >= 1 && L <= mat.L_D(2) * g.D
        break
    end
end
L = min(L, floor(mat.L_D(2) * g.D));
D_ei = m * (z + 1.5);
tau = (1 - mat.scatter) * mat.sy / sqrt(3);
d_hub = D_ei + 2 * m;
while 16e3 * T_lim * d_hub / (pi * (d_hub^4 - D_ei^4)) > tau
    d_hub = d_hub + 0.1;
end

zb = max(z, floor(0.6 * d_o / m) + 2);
h = gbd.calc.shafthub.spline(m, zb, 'flat', 0);
p = @(g, z, L) 2000 * T / (g.D * z * mat.K_phi * g.h_w * L);
Lb = max(ceil(2000 * T / (h.D * zb * mat.K_phi * h.h_w * mat.p_all) - 1e-9), ceil(mat.L_D(1) * h.D));
big = struct('z', zb, 'D', h.D, 'D_ee', h.D_ee, 'D_ei', m * (zb + 1.5), 'L', Lb, 'p', p(h, zb, Lb));
q = struct('z', z, 'm', m, 'D', g.D, 'D_ee', g.D_ee, 'D_ie', g.D_ie, 'D_ei', D_ei, 'L', L, 'd_hub', d_hub, ...
    'big', big, 'd_body', g.D_ie, 'p', p(g, z, L), 'p_all', mat.p_all, 'n_y', n_y, ...
    'fits', big.D_ei + 2 * m <= d_o, 'mass', 7.85e-6 * pi / 4 * (g.D^2 * L + big.D^2 * Lb + g.D_ie^2 * 30));
end
