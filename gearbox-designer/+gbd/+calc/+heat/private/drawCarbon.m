function title = drawCarbon(ax, lang, D, q)
%DRAWCARBON The second drawing of the heat treatment calculator: the carbon under the surface.
%   title = drawCarbon(ax, lang, D, q) draws into the axes ax the carbon [%] of the tooth as it
%   leaves the carburizing furnace after D.time_h (gbd.prod.caseDesign), C = Cs - (Cs - C0)
%   erf(x/(2 sqrt(D t))) (gbd.prod.carburizeDepth), the 0.40 % of the end of the hard layer and
%   the metal the grinding takes off, q.stock [mm]; returns its title in lang 'tr' or 'en'.
%   Its texts come from data/strings/heat.csv.

x = linspace(0, 2.5 * D.before_lo, 200);
s = erfinv(1 - (0.40 - q.C0) / (q.Cs - q.C0)) / D.before_lo;       % 1/(2 sqrt(D t)) [1/mm]
hold(ax, 'on');
g = patch(ax, q.stock * [0 1 1 0], q.Cs * 1.1 * [0 0 1 1], [0.8 0.8 0.8], 'EdgeColor', 'none');
p = plot(ax, x, q.Cs - (q.Cs - q.C0) * erf(s * x), 'LineWidth', 1.8, 'Color', [0.129 0.400 0.674]);
h = plot(ax, [0, D.before_lo, D.before_lo], [0.40, 0.40, 0], '--', 'LineWidth', 1.2, 'Color', [0.75 0.15 0.15]);
hold(ax, 'off');
set(ax, 'XLim', x([1 end]), 'YLim', [0, 1.1 * q.Cs], 'XGrid', 'on', 'YGrid', 'on');
xlabel(ax, gbd.ui.str('heat_fig_below', lang));
ylabel(ax, gbd.ui.str('heat_fig_carbon', lang));
legend(ax, [p, h, g], {gbd.ui.str('heat_fig_profile', lang), gbd.ui.str('heat_fig_hard', lang), ...
    gbd.ui.str('heat_fig_ground', lang)}, 'Location', 'best');
title = gbd.ui.str('heat_fig_carbon_title', lang);
end
