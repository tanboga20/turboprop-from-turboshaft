function title = drawChanges(ax, lang, ix, ch, limit)
%DRAWCHANGES What each change does to the scoring index.
%   title = drawChanges(ax, lang, ix, ch, limit) draws into the axes ax a bar for the index as it
%   is, ix.T, and one for each change ch of gbd.calc.film.changes, with the highest index
%   allowed limit [°C]. Returns the title in lang 'tr' or 'en'. Texts: data/strings/film.csv.

say = @(key) gbd.ui.str(['film_fig_' key], lang);
T = [ix.T, ch.T];
names = cell(1, numel(T));
names{1} = say('now');
for k = 1:numel(ch)
    value = '';
    if ~isnan(ch(k).value)
        value = gbd.ui.fmtShort(ch(k).value, lang, []);
    end
    names{k + 1} = sprintf(say(['if_' ch(k).id]), value);
end
hold(ax, 'on');
y = numel(T):-1:1;
b = barh(ax, 1:numel(T), flip(T), 0.62, 'FaceColor', 'flat', 'EdgeColor', 'none');
b.CData = repmat([0.55 0.70 0.85], numel(T), 1);
b.CData(end, :) = [0.129 0.400 0.674];          % the design of today, the bar on top
ink = [1 1 1; 0.10 0.15 0.20];                  % the numbers, inside the bars, off the line of the limit
plot(ax, [limit limit], [0.4, numel(T) + 0.6], ':', 'Color', [0.706 0.137 0.094], 'LineWidth', 1.8);
for k = 1:numel(T)
    text(ax, T(k), y(k), [gbd.ui.fmt(round(T(k)), lang) ' °C '], 'FontSize', 9, 'Color', ink(1 + (k > 1), :), ...
        'HorizontalAlignment', 'right', 'VerticalAlignment', 'middle', 'Interpreter', 'none');
end
text(ax, limit, numel(T) + 0.62, say('limit'), 'FontSize', 9, 'Color', [0.706 0.137 0.094], ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', 'Interpreter', 'none');
hold(ax, 'off');
ylim(ax, [0.4, numel(T) + 1.1]);
xlim(ax, [0, 1.2 * max([T, limit])]);
set(ax, 'YTick', 1:numel(T), 'YTickLabel', fliplr(names), 'TickLabelInterpreter', 'none');
xlabel(ax, say('index'));
grid(ax, 'on');
title = say('changes_title');
end
