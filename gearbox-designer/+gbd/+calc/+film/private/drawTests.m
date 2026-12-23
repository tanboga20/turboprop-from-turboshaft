function title = drawTests(ax, lang, v, en)
%DRAWTESTS The friction energy of the mesh among the gears that scuffed in the tests.
%   title = drawTests(ax, lang, v, en) draws into the axes ax the friction energy at which the
%   gears of gbd.calc.film.scuffed scuffed over the speed of their pitch circle, the limit of
%   the speed of this mesh for its oil as a line, and the point of this mesh: its speed v [m/s] and energy en.E
%   (gbd.calc.film.energy). Returns the title in lang 'tr' or 'en'. Texts: data/strings/film.csv.

say = @(key) gbd.ui.str(['film_fig_' key], lang);
T = gbd.calc.film.scuffed();
red = [0.706 0.137 0.094];
hold(ax, 'on');
h = plot(ax, T.v_ms, T.E, 'x', 'Color', red, 'LineWidth', 1.6, 'MarkerSize', 8);
h(2) = plot(ax, [0 en.hi], en.limit * [1 1], ':', 'Color', red, 'LineWidth', 1.8);
h(3) = plot(ax, v, en.E, 'o', 'Color', [0.129 0.400 0.674], 'MarkerFaceColor', [0.129 0.400 0.674], 'MarkerSize', 9);
hold(ax, 'off');
set(ax, 'YScale', 'log');
low = min([0.1, 0.7 * en.E]);
high = max([20, 1.5 * en.E]);
ylim(ax, [low high]);
ticks = [0.01 0.02 0.05 0.1 0.2 0.5 1 2 5 10 20 50 100];
ticks = ticks(ticks >= low & ticks <= high);
set(ax, 'YTick', ticks, 'YTickLabel', arrayfun(@(x) gbd.ui.fmt(x, lang), ticks, 'UniformOutput', false));
xlim(ax, [0, max(110, 1.1 * v)]);
xlabel(ax, say('speed'));
ylabel(ax, say('energy'));
grid(ax, 'on');
legend(ax, h, {say('scuffed'), say('lowest'), say('mesh')}, 'Location', 'southoutside', 'Orientation', 'horizontal');
title = say('tests_title');
end
