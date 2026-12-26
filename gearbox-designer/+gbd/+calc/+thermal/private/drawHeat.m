function title = drawHeat(ax, lang, ~, A)
%DRAWHEAT Where the heat is made and where it goes at the first operating point.
%   title = drawHeat(ax, lang, M, A) draws into the axes ax a line per source of heat and, below
%   them, a line per way out, with its kilowatts at the end. Returns the title in lang 'tr' or
%   'en'. The texts are in data/strings/thermal.csv.

s = A.steady(1);
Q = sum(s.losses.Q, 1) / 1000;
total = s.losses.P_loss / 1000;
say = @(key) gbd.ui.str(['thermal_fig_heat_' key], lang);
in = {'mesh', 'load', 'drag', 'wind', 'film'};
keep = Q > 0;
[Qin, order] = sort(Q(keep), 'descend');
in = in(keep);
in = in(order);
Qout = [A.toOil, 1 - A.toOil] * total;
n = numel(Qin);
y = [n + 3:-1:4, 2, 1];
values = [Qin, Qout];
words = [cellfun(say, in, 'UniformOutput', false), {say('oil'), say('air')}];
hold(ax, 'on');
h = barh(ax, y(1:n), Qin, 0.6, 'FaceColor', [0.902 0.624 0], 'EdgeColor', 'none');
h(2) = barh(ax, y(n + 1:end), Qout, 0.6, 'FaceColor', [0.129 0.400 0.674], 'EdgeColor', 'none');
if n > 1
    h(1).BarWidth = 0.6;
end
for k = 1:numel(values)
    text(ax, values(k), y(k), ['  ' gbd.ui.fmt(values(k), lang, 'Significant', 3) ' kW'], 'FontSize', 9, ...
        'Color', [0.27 0.32 0.38], 'Interpreter', 'none', 'VerticalAlignment', 'middle');
end
hold(ax, 'off');
[y, order] = sort(y);
set(ax, 'YTick', y, 'YTickLabel', words(order), 'YLim', [0.3, n + 3.7], 'XLim', [0, 1.15 * max([values, eps])], ...
    'TickLabelInterpreter', 'none', 'XGrid', 'on');
xlabel(ax, say('y'), 'Interpreter', 'none');
legend(ax, h, {say('in'), say('out')}, 'Location', 'southeast', 'Interpreter', 'none', 'Box', 'off');
title = say('title');
end
