function title = drawShaft(ax, lang, D)
%DRAWSHAFT The drawing of the shaft calculator: the deflection curve and the bending moment.
%   title = drawShaft(ax, lang, D) draws into the axes ax, along the shaft from the left
%   bearing, the deflection y(x) [mm] of the gbd.calc.shaft.deflection output D (+ in the
%   direction of the load) and on a second axis its bending moment M(x) [N·m] (+ sagging);
%   returns its title in lang 'tr' or 'en'. Its texts come from data/strings/shaft.csv.

yyaxis(ax, 'left');
plot(ax, D.xs, D.ys, 'LineWidth', 1.5);
ylabel(ax, gbd.ui.str('shaft_fig_y', lang));
yyaxis(ax, 'right');
plot(ax, D.xs, D.Ms, '--', 'LineWidth', 1.2);
ylabel(ax, gbd.ui.str('shaft_fig_M', lang));
xlim(ax, [0, max(D.xs)]);
xlabel(ax, gbd.ui.str('shaft_fig_x', lang));
legend(ax, {gbd.ui.str('shaft_fig_y_legend', lang), gbd.ui.str('shaft_fig_M_legend', lang)}, ...
    'Location', 'best');
title = gbd.ui.str('shaft_fig_title', lang);
end
