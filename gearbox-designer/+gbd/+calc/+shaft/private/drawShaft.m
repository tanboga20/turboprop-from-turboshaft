function title = drawShaft(ax, lang, D)
%DRAWSHAFT The drawing of the shaft calculator: the deflection curve and the bending moment.
%   title = drawShaft(ax, lang, D) draws along the shaft from the left bearing the
%   deflection y(x) [mm] of the gbd.calc.shaft.deflection output D (+ in the direction of
%   the load) into the axes ax and its bending moment M(x) [N·m] (+ sagging) into a second
%   axes under it (gbd.calc.shared.twoAxes); returns its title in lang 'tr' or 'en'. Its
%   texts come from data/strings/shaft.csv.

[top, bottom] = gbd.calc.shared.twoAxes(ax);
plot(top, D.xs, D.ys, 'LineWidth', 1.5);
subtitle(top, gbd.ui.str('shaft_fig_y', lang));
plot(bottom, D.xs, D.Ms, 'LineWidth', 1.5);
subtitle(bottom, gbd.ui.str('shaft_fig_M', lang));
xlabel(bottom, gbd.ui.str('shaft_fig_x', lang));
xlim(bottom, [0, max(D.xs)]);
title = gbd.ui.str('shaft_fig_title', lang);
end
