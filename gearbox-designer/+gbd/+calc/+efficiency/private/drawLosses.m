function title = drawLosses(ax, lang, items)
%DRAWLOSSES The first drawing of the efficiency calculator: where the power is lost.
%   title = drawLosses(ax, lang, items) draws into the axes ax one horizontal bar per item
%   of a designLosses output [W], the largest at the top, its colour the kind of the loss;
%   returns its title in lang 'tr' or 'en'. Its texts come from data/strings/efficiency.csv.

kinds = {'mesh', 'bearing', 'windage', 'extra'};
colors = [0.129 0.400 0.674; 0.902 0.624 0; 0 0.620 0.451; 0.5 0.5 0.5];
[P, order] = sort([items.P]);
items = items(order);
names = {items.(['label_' lang])};
hold(ax, 'on');
h = gobjects(1, 0);
shown = {};
for k = 1:numel(kinds)
    mine = strcmp({items.kind}, kinds{k});
    if any(mine)
        h(end + 1) = barh(ax, find(mine), P(mine), 0.7 / max([1, min(diff(find(mine)))]), ...
            'FaceColor', colors(k, :), 'EdgeColor', 'none'); %#ok<AGROW>
        shown{end + 1} = gbd.ui.str(['efficiency_fig_' kinds{k}], lang); %#ok<AGROW>
    end
end
hold(ax, 'off');
set(ax, 'YTick', 1:numel(items), 'YTickLabel', names, 'YLim', [0.4, numel(items) + 0.6], 'FontSize', 8, ...
    'TickLabelInterpreter', 'none');
xlabel(ax, gbd.ui.str('efficiency_fig_loss', lang));
legend(ax, h, shown, 'Location', 'southeast');
title = gbd.ui.str('efficiency_fig_title_loss', lang);
end
