function title = drawStart(ax, lang, M, A)
%DRAWSTART The temperatures of the main parts through a cold start.
%   title = drawStart(ax, lang, M, A) draws into the axes ax, over the minutes after the engine
%   starts, the hottest teeth, the hottest bearing, the housing and the oil at the inlet and in
%   the sump. A vertical line marks the take-off power. Returns the title in lang 'tr' or 'en'.
%   The texts are in data/strings/thermal.csv.

s = A.start;
t = s.t / 60;
last = min(t(end), s.t_takeoff / 60 + 30);
hottest = @(k) k(find(max(s.T(:, k), [], 1) == max(max(s.T(:, k))), 1));
show = zeros(1, 0);
for set = {find(strcmp(M.spot, 'teeth')).', find(strcmp(M.group, 'bearing')).', find(startsWith(M.part, 'case_')).', ...
        find(strcmp(M.part, 'sump')).', find(strcmp(M.part, 'feed')).'}
    if ~isempty(set{1})
        show(end + 1) = hottest(set{1}); %#ok<AGROW>
    end
end
color = [0.706 0.137 0.094; 0.902 0.624 0; 0.45 0.45 0.45; 0.129 0.400 0.674; 0.129 0.400 0.674];
style = {'-', '-', '-', '-', '--'};
hold(ax, 'on');
h = gobjects(1, numel(show));
for k = 1:numel(show)
    h(k) = plot(ax, t(t <= last), s.T(t <= last, show(k)), style{k}, 'Color', color(k, :), 'LineWidth', 1.6);
end
low = min(s.T(:));
high = max(max(s.T(:, show)));
go = s.t_takeoff / 60;
plot(ax, go * [1 1], [low, high], ':', 'Color', [0.35 0.40 0.47], 'LineWidth', 1.2);
text(ax, go, high, [' ' gbd.ui.str('thermal_fig_start_go', lang)], 'FontSize', 9, 'Color', [0.27 0.32 0.38], ...
    'Interpreter', 'none', 'VerticalAlignment', 'top');
hold(ax, 'off');
xlim(ax, [0 last]);
ylim(ax, [low, high + 0.05 * (high - low)]);
grid(ax, 'on');
xlabel(ax, gbd.ui.str('thermal_fig_time', lang), 'Interpreter', 'none');
ylabel(ax, gbd.ui.str('thermal_fig_start_y', lang), 'Interpreter', 'none');
legend(ax, h, M.label(show, 1 + strcmp(lang, 'en')), 'Location', 'eastoutside', 'FontSize', 8, 'Interpreter', 'none', 'Box', 'off');
title = gbd.ui.str('thermal_fig_start_title', lang);
end
