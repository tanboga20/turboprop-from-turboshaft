function [R, A] = meshContact(x, f_T, f_n)
%MESHCONTACT Where the teeth of two meshing gears touch and give heat to each other.
%   [R, A] = gbd.therm.meshContact(x, f_T, f_n)
%     x        the mesh: count (alike meshes), b [mm], eps (transverse contact ratio), rho
%              [mm] (equivalent radius of curvature at the pitch point), F [N] (normal force in
%              the transverse plane), v [m/s] (speed the flanks roll at through the contact), k
%              [W/(m·K)] and alpha [m²/s], conductivity and thermal diffusivity of the steel
%     f_T, f_n   shares of that force and of that speed [-]
%   R [K/W] is the resistance of the steel, A [mm²] the area of contact; the oil film between
%   the flanks lies in series with R, 1/(h A) with h the coefficient 'mesh_film' of
%   gbd.therm.coef.
%   The contact is a band of the width 2 a by b per pair of teeth, eps pairs on average, with
%   the half width of Hertz a = sqrt(4 w rho/(pi E*)), w = F/(eps b), E* = E/(2 (1 - nu²)).
%   A point of a flank is in it for the time tau = 2 a/v. Two thick bodies of different
%   temperature that touch for so long give each other, averaged over tau, the heat flux
%   k dT/sqrt(pi alpha tau) (conduction into half-spaces: closed form). The network of Changenet, Ville and Velex, Gear Technology, January/February 2016,
%   joins the teeth of its two gears in the mesh in the same way.
%   E = 206 GPa and nu = 0.3 for steel (assumption of the app). A is 0 without load or speed.

w = f_T * x.F / (x.eps * x.b * 1e-3);
a = sqrt(4 * w * x.rho * 1e-3 / (pi * 206e9 / (2 * (1 - 0.3^2))));
v = f_n * x.v;
[R, A] = deal(0);
if a > 0 && v > 0
    A = x.count * x.eps * 2 * a * x.b * 1e3;
    R = sqrt(pi * x.alpha * 2 * a / v) / (x.k * A * 1e-6);
end
end
