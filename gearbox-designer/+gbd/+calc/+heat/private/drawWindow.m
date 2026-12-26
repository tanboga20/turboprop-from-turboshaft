function title = drawWindow(ax, lang, mn, D)
%DRAWWINDOW The first drawing of the heat treatment calculator: the case depth by module.
%   title = drawWindow(ax, lang, mn, D) draws into the axes ax the windows of carburizing and
%   nitriding (gbd.prod.caseWindow) against the module, and at the module mn [mm] the depth of
%   D (gbd.prod.caseDesign) and the depth its load asks for; returns its title in lang 'tr' or
%   'en'. Its texts come from data/strings/heat.csv.

m = linspace(0.5, max(5, 1.6 * mn), 80);
[lo, hi] = arrayfun(@(x) gbd.prod.caseWindow('carburize', x), m);
[thin, thick] = gbd.prod.caseWindow('nitride', 1);
if D.deep
    thick = D.hi;                          % deep nitriding, as the load asks for it
end
hold(ax, 'on');
c = patch(ax, [m, fliplr(m)], [lo, fliplr(hi)], [0.129 0.400 0.674], 'FaceAlpha', 0.25, 'EdgeColor', 'none');
n = patch(ax, m([1 end end 1]), [thin thin thick thick], [0.85 0.55 0.13], 'FaceAlpha', 0.25, 'EdgeColor', 'none');
d = plot(ax, [mn mn], [D.depth_lo, D.depth_hi], '-', 'LineWidth', 5, 'Color', [0.15 0.15 0.15]);
shown = [c, n, d];
names = {'fig_carb', 'fig_nitr', 'fig_chosen'};
if ~isnan(D.need)
    shown(4) = plot(ax, mn, D.need, 'd', 'MarkerSize', 8, 'MarkerFaceColor', [0.75 0.15 0.15], 'Color', [0.75 0.15 0.15]);
    names{4} = 'fig_need';
end
hold(ax, 'off');
set(ax, 'XLim', m([1 end]), 'YLim', [0, 1.1 * max([hi, D.depth_hi, D.need])], 'XGrid', 'on', 'YGrid', 'on');
xlabel(ax, gbd.ui.str('heat_fig_module', lang));
ylabel(ax, gbd.ui.str('heat_fig_depth', lang));
legend(ax, shown, cellfun(@(k) gbd.ui.str(['heat_' k], lang), names, 'UniformOutput', false), 'Location', 'best');
title = gbd.ui.str('heat_fig_window_title', lang);
end
