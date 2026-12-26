function title = drawPlay(ax, lang, A)
%DRAWPLAY How much of the clearance of bearings and gear pairs is left through a cold start.
%   title = drawPlay(ax, lang, A) draws into the axes ax, over the minutes after the engine
%   starts, the smallest clearance as a share of the smallest one at 20 °C before mounting (a
%   bearing) or in the cold gearbox (a gear pair), for the four things that lose most, with
%   the coefficients worst for the tightest bearing. Below zero nothing is left. Returns the
%   title in lang 'tr' or 'en'. The texts are in data/strings/thermal.csv.

s = A.startBad;
if isempty(s)
    s = A.start;
end
item = A.item(ismember({A.item.kind}, {'play', 'backlash'}));
item = item(~isnan([item.left]));
t = s.t / 60;
last = min(t(end), s.t_takeoff / 60 + 30);
hold(ax, 'on');
[left, names] = deal({});
for q = item
    r = q.at(s.T, A.turning(s));
    if strcmp(q.kind, 'play')
        left{end + 1} = 100 * r.c_min / q.S0(1); %#ok<AGROW>
    else
        left{end + 1} = 100 * r.j_min / r.j20(1); %#ok<AGROW>
    end
    names{end + 1} = q.name{1 + strcmp(lang, 'en')}; %#ok<AGROW>
end
[~, order] = sort(cellfun(@min, left));
order = order(1:min(4, end));
color = [0.706 0.137 0.094; 0.902 0.624 0; 0.129 0.400 0.674; 0 0.620 0.451];
h = gobjects(1, 0);
for k = 1:numel(order)
    h(k) = plot(ax, t(t <= last), left{order(k)}(t <= last), '-', 'Color', color(k, :), 'LineWidth', 1.6);
end
go = s.t_takeoff / 60;
low = min([0, cellfun(@min, left(order)) * 1.05]);
high = max([100, cellfun(@max, left(order))]);
plot(ax, [0 last], [0 0], '-', 'Color', [0.35 0.40 0.47], 'LineWidth', 1.2);
text(ax, last, 0, [gbd.ui.str('thermal_fig_play_zero', lang) ' '], 'FontSize', 9, 'Color', [0.27 0.32 0.38], 'Interpreter', ...
    'none', 'HorizontalAlignment', 'right', 'VerticalAlignment', 'bottom');
plot(ax, go * [1 1], [low, high], ':', 'Color', [0.35 0.40 0.47], 'LineWidth', 1.2);
text(ax, go, low, [' ' gbd.ui.str('thermal_fig_start_go', lang)], 'FontSize', 9, 'Color', [0.27 0.32 0.38], ...
    'Interpreter', 'none', 'VerticalAlignment', 'bottom');
hold(ax, 'off');
xlim(ax, [0 last]);
ylim(ax, [low, high + 0.05 * (high - low)]);
grid(ax, 'on');
xlabel(ax, gbd.ui.str('thermal_fig_time', lang), 'Interpreter', 'none');
ylabel(ax, gbd.ui.str('thermal_fig_play_y', lang), 'Interpreter', 'none');
if ~isempty(h)
    legend(ax, h, names(order), 'Location', 'eastoutside', 'FontSize', 8, 'Interpreter', 'none', 'Box', 'off');
end
title = gbd.ui.str('thermal_fig_play_title', lang);
end
