function title = drawPressure(ax, lang, eps, BD, D, psi, eta, omega)
%DRAWPRESSURE The drawing of the plain bearing calculator: the film around the bearing.
%   title = drawPressure(ax, lang, eps, BD, D, psi, eta, omega) draws along the
%   circumference from the widest gap (phi = 0), into the axes ax the pressure of the film
%   in the bearing's middle plane, p = P eta omega/psi² [MPa] from the solution of
%   gbd.calc.plainbearing.reynolds at the relative eccentricity eps and width ratio BD,
%   and into a second axes under it (gbd.calc.shared.twoAxes) the gap
%   h = (D/2) psi (1 + eps cos phi) [µm] (ISO 7902-1:2026, (1) and 7.5), with D [m], the
%   effective relative clearance psi, the effective viscosity eta [Pa·s] and the
%   hydrodynamic angular velocity omega [1/s]; returns its title in lang 'tr' or 'en'.
%   Its texts come from data/strings/plainbearing.csv.

R = gbd.calc.plainbearing.reynolds(eps, BD);
phi = R.phi;
p = R.P(:, 1) * eta * omega / psi^2 / 1e6;
h = D / 2 * psi * (1 + eps * cos(phi)) * 1e6;
deg = phi * 180 / pi;
[top, bottom] = gbd.calc.shared.twoAxes(ax);
plot(top, deg, p, 'LineWidth', 1.5);
subtitle(top, gbd.ui.str('plainbearing_fig_p', lang));
ylim(top, [0, max([p(:); realmin]) * 1.1]);
plot(bottom, deg, h, 'LineWidth', 1.5);
subtitle(bottom, gbd.ui.str('plainbearing_fig_h', lang));
ylim(bottom, [0, max(h) * 1.1]);
xlabel(bottom, gbd.ui.str('plainbearing_fig_phi', lang));
xticks([top, bottom], 0:60:360);
xlim(bottom, [0, 360]);
title = gbd.ui.str('plainbearing_fig_title', lang);
end
