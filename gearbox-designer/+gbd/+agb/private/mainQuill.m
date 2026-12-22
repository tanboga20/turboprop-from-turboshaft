function q = mainQuill(T, T_lim, bore)
%MAINQUILL The splined quill between a shaft of the reducer and the drive shaft.
%   q = mainQuill(T, T_lim, bore) for the rated and the static torque [N·m] and the bore of
%   the reducer's shaft [mm]. The spline is that of the drive pads (30 degrees, flat root,
%   module 1.27 mm, MS3326), with the fewest teeth from 12 on that keep the flank pressure at
%   T within p_all and hold T_lim without yield in the bar under the spline; its engagement is
%   1.5 pitch diameters at most. q has the fields z, m [mm], D, D_ee, D_ie, L, d_body [mm], p,
%   p_all [MPa], n_y (yield safety of the bar at T_lim), fits (D_ee goes into the bore) and
%   mass [kg]. The steel is that of the accessory quills (gbd.agb.quillSteel).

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
q = struct('z', z, 'm', m, 'D', g.D, 'D_ee', g.D_ee, 'D_ie', g.D_ie, 'L', L, 'd_body', g.D_ie, ...
    'p', 2000 * T / (g.D * z * mat.K_phi * g.h_w * L), 'p_all', mat.p_all, 'n_y', n_y, ...
    'fits', g.D_ee <= bore, 'mass', 7.85e-6 * pi / 4 * g.D^2 * (2 * L + 30));
end
