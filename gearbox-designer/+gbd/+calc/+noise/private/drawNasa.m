function title = drawNasa(ax, lang)
%DRAWNASA The index against the noise NASA measured, six pairs of gears.
%   title = drawNasa(ax, lang) draws into the axes ax a point per pair of gbd.calc.noise.nasaPairs,
%   the mean of its six test conditions, each less pair 1: a point on the line is ranked as it
%   was measured, the band is gbd.calc.noise.resolution to each side. Returns the title in lang
%   'tr' or 'en'. The texts are in data/strings/noise.csv.

say = @(key) gbd.ui.str(['noise_fig_' key], lang);
T = groupsummary(gbd.calc.noise.nasaPairs(), 'pair', 'mean', {'d_index', 'd_measured'});
r = gbd.calc.noise.resolution();
ends = [-24, 4];
aligned = {'left', 'right'};
hold(ax, 'on');
patch(ax, ends([1 2 2 1]), [ends + r, ends([2 1]) - r], [0.92 0.94 0.97], 'EdgeColor', 'none');
plot(ax, ends, ends, '-', 'Color', [0.5 0.5 0.5]);
plot(ax, T.mean_d_index, T.mean_d_measured, 'o', 'MarkerFaceColor', [0.129 0.400 0.674], 'MarkerEdgeColor', 'none', ...
    'MarkerSize', 8);
for k = 1:height(T)
    left = any(T.pair(k) == [2 5]);                 % where the name on the right would meet another
    text(ax, T.mean_d_index(k) + 0.6 - 1.2 * left, T.mean_d_measured(k) - 0.9 + 1.8 * left, ...
        gbd.ui.str(sprintf('noise_pair_%d', T.pair(k)), lang), 'FontSize', 8, 'Interpreter', 'none', ...
        'HorizontalAlignment', aligned{1 + left});
end
hold(ax, 'off');
grid(ax, 'on');
set(ax, 'XLim', ends, 'YLim', ends, 'Layer', 'top');
xlabel(ax, say('nasa_x'), 'Interpreter', 'none');
ylabel(ax, say('nasa_y'), 'Interpreter', 'none');
legend(ax, {say('nasa_band'), say('nasa_line'), say('nasa_point')}, 'Location', 'northwest', 'Interpreter', 'none', ...
    'Box', 'off');
title = say('nasa_title');
end
