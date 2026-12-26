function title = drawSpeeds(ax, lang, v, limits)
%DRAWSPEEDS The second drawing of the lubrication calculator: the speeds in the lines.
%   title = drawSpeeds(ax, lang, v, limits) draws into the axes ax the speeds v [m/s] of the
%   suction, pressure and return lines over their recommended ranges, the rows of limits;
%   returns its title in lang 'tr' or 'en'. Its texts come from data/strings/lube.csv.

hold(ax, 'on');
for k = 1:3
    y = 4 - k;
    band = patch(ax, limits(k, [1 2 2 1]), y + 0.3 * [-1 -1 1 1], [0.75 0.88 0.80], 'EdgeColor', 'none');
    dot = plot(ax, v(k), y, 'o', 'MarkerSize', 9, 'MarkerFaceColor', [0.129 0.400 0.674], 'Color', [0.2 0.2 0.2]);
end
hold(ax, 'off');
names = cellfun(@(n) gbd.ui.str(['lube_line_' n], lang), {'return', 'pressure', 'suction'}, 'UniformOutput', false);
set(ax, 'YTick', 1:3, 'YTickLabel', names, 'YLim', [0.4 3.6], 'XLim', [0, 1.1 * max([v(:); limits(:)])], ...
    'FontSize', 8, 'TickLabelInterpreter', 'none', 'XGrid', 'on');
xlabel(ax, gbd.ui.str('lube_fig_speed', lang));
legend(ax, [dot, band], {gbd.ui.str('lube_fig_actual', lang), gbd.ui.str('lube_fig_range', lang)}, 'Location', 'southoutside', ...
    'Orientation', 'horizontal');
title = gbd.ui.str('lube_fig_title_speed', lang);
end
