function title = drawCases(ax, lang, items)
%DRAWCASES The weakest part of every special case.
%   title = drawCases(ax, lang, items) draws into the axes ax a bar for each case of the item list
%   items (gbd.calc.special.item): the smallest safety factor over the one required, with the part
%   it belongs to, and the line of 1, from where a case is passed. A bar far above the others is
%   shortened, and its number says so. Returns the title in lang 'tr' or 'en'. Texts: data/strings/special.csv.

say = @(key) gbd.ui.str(['special_' key], lang);
j = 1 + strcmp(lang, 'en');
ids = unique({items.id}, 'stable');
n = numel(ids);
[x, names] = deal(zeros(1, n), cell(1, n));
for k = 1:n
    one = items(strcmp({items.id}, ids{k}));
    [x(k), i] = min([one.ratio]);
    names{k} = [say(['case_' ids{k}]) ': ' one(i).name{j}];
end
top = max(4, 1.25 * min(max(x), 8));
hold(ax, 'on');
y = n:-1:1;
b = barh(ax, 1:n, flip(min(x, 0.97 * top)), 0.6, 'FaceColor', 'flat', 'EdgeColor', 'none');
low = flip(x < 1);              % from the bottom up, as the bars take their colours
b.CData = repmat([0.129 0.400 0.674], n, 1);
b.CData(low, :) = repmat([0.706 0.137 0.094], nnz(low), 1);
h = plot(ax, [1 1], [0.4, n + 0.6], '--', 'Color', [0.35 0.40 0.47], 'LineWidth', 1.4);
for k = 1:n
    s = gbd.ui.fmtShort(x(k), lang, 1);
    if x(k) > 0.97 * top
        s = sprintf(say('fig_short'), s);
    end
    text(ax, min(x(k), 0.97 * top) + 0.015 * top, y(k), s, 'FontSize', 9, 'Color', [0.27 0.32 0.38], 'BackgroundColor', 'w', 'Margin', 1, ...
        'VerticalAlignment', 'middle', 'Interpreter', 'none');
end
hold(ax, 'off');
xlim(ax, [0, (1.12 + 0.28 * any(x > 0.97 * top)) * top]);      % room for the words after a shortened bar
ylim(ax, [0.4, n + 0.6]);
set(ax, 'YTick', 1:n, 'YTickLabel', fliplr(names), 'TickLabelInterpreter', 'none');
xlabel(ax, say('fig_ratio'));
grid(ax, 'on');
legend(ax, h, say('fig_met'), 'Location', 'southoutside', 'Interpreter', 'none');
title = say('fig_cases_title');
end
