function title = drawChanges(ax, lang, q, ch)
%DRAWCHANGES What each change does to the temperature between the teeth.
%   title = drawChanges(ax, lang, q, ch) draws into the axes ax a bar for the temperature between
%   the teeth as it is, of the verdict q (gbd.therm.scuff), and one for each change ch of
%   gbd.calc.film.changes: the bar is the best estimate, the thin line beside it goes on to the
%   worst case. The two marks on each bar are the limits of its oil, the temperature at which one
%   gear in ten scuffs, for the worst case, and the mean, for the best estimate. Returns the title
%   in lang 'tr' or 'en'. Texts: data/strings/film.csv.

say = @(key) gbd.ui.str(['film_fig_' key], lang);
all = [q, ch.q];
n = numel(all);
names = cell(1, n);
names{1} = say('now');
for k = 1:numel(ch)
    value = '';
    if ~isnan(ch(k).value)
        value = gbd.ui.fmtShort(ch(k).value, lang, []);
    end
    names{k + 1} = sprintf(say(['if_' ch(k).id]), value);
end
T = arrayfun(@(q) q.contact(1), all);
worst = arrayfun(@(q) q.contact(2), all);
y = n:-1:1;
amber = [0.80 0.47 0.13];
red = [0.706 0.137 0.094];
hold(ax, 'on');
b = barh(ax, 1:n, flip(T), 0.62, 'FaceColor', 'flat', 'EdgeColor', 'none', 'HandleVisibility', 'off');
b.CData = repmat([0.55 0.70 0.85], n, 1);
b.CData(end, :) = [0.129 0.400 0.674];          % the design of today, the bar on top
ink = [1 1 1; 0.10 0.15 0.20];                  % the numbers, inside the bars
at = @(x) reshape([x; x; nan(1, n)], 1, []);
span = @(half) reshape([y - half; y + half; nan(1, n)], 1, []);
h = plot(ax, reshape([T; worst; nan(1, n)], 1, []), at(y), '-', 'Color', [0.27 0.32 0.38], 'LineWidth', 2.2);
h(2) = plot(ax, at([all.low]), span(0.42), ':', 'Color', amber, 'LineWidth', 2);
h(3) = plot(ax, at([all.mean]), span(0.42), '-', 'Color', red, 'LineWidth', 1.8);
for k = 1:n
    text(ax, 0.6 * T(k), y(k), [gbd.ui.fmt(round(T(k)), lang) ' °C'], 'FontSize', 9, 'Color', ink(1 + (k > 1), :), ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', 'Interpreter', 'none');
end
hold(ax, 'off');
ylim(ax, [0.4, n + 0.6]);
xlim(ax, [0, 1.05 * max([worst, all.mean])]);
set(ax, 'YTick', 1:n, 'YTickLabel', fliplr(names), 'TickLabelInterpreter', 'none');
xlabel(ax, say('contact_axis'));
grid(ax, 'on');
legend(ax, h, {say('to_worst'), say('low'), say('mean')}, 'Location', 'southoutside', 'NumColumns', 3);
title = say('changes_title');
end
