function title = drawWays(ax, lang, ways, range)
%DRAWWAYS The sound power by each published way and the range they give.
%   title = drawWays(ax, lang, ways, range) draws into the axes ax a line per way of
%   gbd.calc.noise.published, blue when it holds for the gearbox and grey when not, over the band
%   range (gbd.calc.noise.soundRange). Returns the title in lang 'tr' or 'en'. The texts are in
%   data/strings/noise.csv.

say = @(key) gbd.ui.str(['noise_fig_' key], lang);
n = numel(ways);
hold(ax, 'on');
h = patch(ax, range([1 2 2 1]), [0.4, 0.4, n + 0.6, n + 0.6], [1 0.93 0.78], 'EdgeColor', 'none');
colors = {[0.6 0.6 0.6], [0.129 0.400 0.674]};
line = gobjects(1, 2);
names = cell(1, n);
for k = 1:n
    w = ways(k);
    y = n + 1 - k;
    names{y} = say(['way_' w.id]);
    c = colors{1 + w.valid};
    line(1 + w.valid) = plot(ax, [w.low, w.high], [y, y], '-o', 'Color', c, 'MarkerFaceColor', c, 'LineWidth', 2.5);
    text(ax, w.high, y + 0.22, ['  ' gbd.ui.fmt(w.high, lang, 'Significant', 3) ' dB'], 'FontSize', 9, 'Color', c, ...
        'Interpreter', 'none', 'HorizontalAlignment', 'center');
end
hold(ax, 'off');
ends = [range, [ways.low], [ways.high]];
set(ax, 'YTick', 1:n, 'YTickLabel', names, 'YLim', [0.4, n + 0.6], 'XLim', [min(ends) - 4, max(ends) + 4], ...
    'TickLabelInterpreter', 'none', 'XGrid', 'on', 'Layer', 'top');
xlabel(ax, say('ways_x'), 'Interpreter', 'none');
words = {say('range'), say('way_out'), say('way_in')};
shown = [h, line];
keep = isgraphics(shown);
legend(ax, shown(keep), words(keep), 'Location', 'southoutside', 'Interpreter', 'none', 'Box', 'off', ...
    'Orientation', 'horizontal');
title = say('ways_title');
end
