function title = drawFlows(ax, lang, items)
%DRAWFLOWS The first drawing of the lubrication calculator: where the oil goes.
%   title = drawFlows(ax, lang, items) draws into the axes ax one horizontal bar per item
%   with a jet, its flow [L/min], the first at the top, and a mark at the flow it needs;
%   returns its title in lang 'tr' or 'en'. Its texts come from data/strings/lube.csv.

items = items([items.jets] > 0);
y = numel(items):-1:1;
hold(ax, 'on');
h = [barh(ax, y, [items.flow], 0.6, 'FaceColor', [0.129 0.400 0.674], 'EdgeColor', 'none'), ...
    plot(ax, [items.need], y, 'd', 'MarkerSize', 7, 'MarkerFaceColor', [0.902 0.624 0], 'Color', [0.2 0.2 0.2])];
hold(ax, 'off');
set(ax, 'YTick', 1:numel(items), 'YTickLabel', flip({items.(['label_' lang])}), ...
    'YLim', [0.4, numel(items) + 0.6], 'FontSize', 8, 'TickLabelInterpreter', 'none');
xlabel(ax, gbd.ui.str('lube_fig_flow', lang));
legend(ax, h, {gbd.ui.str('lube_fig_passed', lang), gbd.ui.str('lube_fig_needed', lang)}, 'Location', 'southoutside', ...
    'Orientation', 'horizontal');
title = gbd.ui.str('lube_fig_title_flow', lang);
end
