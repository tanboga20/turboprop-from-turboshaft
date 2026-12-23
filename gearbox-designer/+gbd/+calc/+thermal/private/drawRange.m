function title = drawRange(ax, lang, M, A, limits)
%DRAWRANGE The temperature of each part with its uncertainty and its limit.
%   title = drawRange(ax, lang, M, A, limits) draws into the axes ax a line per part: a band
%   from the lowest to the highest temperature the coefficients allow, a point at the middle,
%   a short mark where 95 of 100 calculations with random coefficients stay below (A.most, for
%   the parts that are hottest at the point A.hot) and a mark at the limit of its material
%   (limits, a struct by the groups of M). Of a bearing
%   the hottest place is taken, of housing and oil the hottest one, each at the operating point
%   where it is hottest. A dashed line is the oil at the inlet. Returns the title in lang 'tr'
%   or 'en'. The texts are in data/strings/thermal.csv.

mid = cat(2, A.steady.mid);
[~, at] = max(mid, [], 2);
pick = @(field, k) A.steady(at(k)).(field)(k);
hot = max(mid, [], 2);
show = zeros(1, 0);
show = [show, find(strcmp(M.spot, 'teeth')).'];
brg = find(strcmp(M.group, 'bearing')).';
for name = unique(M.part(brg), 'stable').'
    of = brg(strcmp(M.part(brg), name{1}));
    [~, k] = max(hot(of));
    show(end + 1) = of(k); %#ok<AGROW>
end
for g = {'case', 'oil'}
    of = find(strcmp(M.group, g{1})).';
    if ~isempty(of)
        [~, k] = max(hot(of));
        show(end + 1) = of(k); %#ok<AGROW>
    end
end
n = numel(show);
blue = [0.129 0.400 0.674];
red = [0.706 0.137 0.094];
hold(ax, 'on');
feed = hot(strcmp(M.part, 'feed'));
h = gobjects(1, 5);
h(5) = plot(ax, feed * [1 1], [0.3, n + 0.7], '--', 'Color', [0.35 0.40 0.47], 'LineWidth', 1);
for i = 1:n
    k = show(i);
    y = n + 1 - i;
    h(1) = plot(ax, [pick('lo', k), pick('hi', k)], [y y], '-', 'Color', [0.66 0.79 0.91], 'LineWidth', 6);
    h(4) = plot(ax, limits.(M.group{k}) * [1 1], y + [-0.38 0.38], '-', 'Color', red, 'LineWidth', 2);
end
x = nan(1, n);
given = at(show).' == A.hot & arrayfun(@(k) pick('hi', k) > pick('lo', k), show);
x(given) = A.most(show(given));
h(3) = plot(ax, reshape([x; x; nan(1, n)], 1, []), reshape([n:-1:1; n:-1:1; nan(1, n)] + [-0.24; 0.24; 0], 1, []), '-', ...
    'Color', blue, 'LineWidth', 1.5);
h(2) = plot(ax, hot(show), n:-1:1, 'o', 'MarkerSize', 6, 'MarkerFaceColor', blue, 'MarkerEdgeColor', 'w');
hold(ax, 'off');
j = 1 + strcmp(lang, 'en');
set(ax, 'YTick', 1:n, 'YTickLabel', M.label(fliplr(show), j), 'YLim', [0.3, n + 0.7], 'FontSize', 8, ...
    'TickLabelInterpreter', 'none', 'XGrid', 'on');
top = max([arrayfun(@(k) pick('hi', k), show), arrayfun(@(k) limits.(M.group{k}), show(~strcmp(M.group(show), 'ring')))]);
xlim(ax, [min(feed, min(arrayfun(@(k) pick('lo', k), show))) - 5, top + 8]);
xlabel(ax, gbd.ui.str('thermal_fig_range_x', lang), 'Interpreter', 'none');
words = cellfun(@(w) gbd.ui.str(['thermal_fig_range_' w], lang), {'band', 'mid', 'most', 'limit', 'oil'}, 'UniformOutput', false);
legend(ax, h, words, 'Location', 'southoutside', 'Orientation', 'horizontal', 'FontSize', 8, 'Interpreter', 'none', 'Box', 'off');
title = gbd.ui.str('thermal_fig_range_title', lang);
end
