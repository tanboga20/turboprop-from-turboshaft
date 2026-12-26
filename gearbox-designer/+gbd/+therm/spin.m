function g = spin(d, D, m, n)
%SPIN How a turning ring or shaft widens.
%   g = gbd.therm.spin(d, D, m, n)
%     d, D   bore and outside diameter [mm], d 0 for a solid part
%     m      its material: E [MPa], nu [-], rho [kg/m³]
%     n      speed [rpm], a number or a column
%   g has a row per speed:
%     bore     growth of the bore [µm], 0 for a solid part
%     out      growth of the outside diameter [µm]
%     hoop     the highest hoop stress, at the bore or at the centre of a solid part [MPa]
%   The part is a free ring of one thickness (plane stress), so that the radial stress is zero
%   at both edges:
%     growth of the bore      rho omega² d/(16 E) ((3 + nu) D² + (1 - nu) d²)
%     growth of the outside   rho omega² D/(16 E) ((3 + nu) d² + (1 - nu) D²)
%     stress at the bore      rho omega²/16 ((3 + nu) D² + (1 - nu) d²)
%   Derived for the app from the equilibrium of a turning disc with a hole; the tests solve the
%   same equation by finite differences. Elastic, so that what a fit does to the part is added.

w = m.rho * (double(n(:)) * pi / 30).^2 / 16;       % kg/(m³ s²)
[d, D] = deal(d / 1000, D / 1000);                  % m
at = @(a, b) w * ((3 + m.nu) * b^2 + (1 - m.nu) * a^2);
g = struct('bore', d * at(d, D) / m.E, 'out', D * at(D, d) / m.E, 'hoop', at(d, D) / 1e6);
if d == 0
    g.hoop = w * 2 * (3 + m.nu) * D^2 / 4 / 1e6;
end
end
