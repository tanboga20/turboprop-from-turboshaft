function title = drawRise(ax, lang, c, ix, T_b, limit)
%DRAWRISE The temperature between the teeth along the path of contact.
%   title = drawRise(ax, lang, c, ix, T_b, limit) draws into the axes ax the temperature T_b
%   plus the rise ix.path (gbd.calc.film.index) over the place on the path of contact c.s, its
%   highest point, the pitch point, where the flanks do not slide, T_b and the highest index
%   allowed, limit [°C]. Returns the title in lang 'tr' or 'en'. Texts: data/strings/film.csv.

say = @(key) gbd.ui.str(['film_fig_' key], lang);
blue = [0.129 0.400 0.674];
grey = [0.35 0.40 0.47];
red = [0.706 0.137 0.094];
x = 100 * c.s;
T = T_b + ix.path;
hold(ax, 'on');
h = plot(ax, x, T, '-', 'Color', blue, 'LineWidth', 1.8);
h(2) = plot(ax, [0 100], [T_b T_b], '--', 'Color', grey, 'LineWidth', 1.3);
h(3) = plot(ax, [0 100], [limit limit], ':', 'Color', red, 'LineWidth', 1.8);
plot(ax, x(ix.k), T(ix.k), 'o', 'Color', blue, 'MarkerFaceColor', blue, 'MarkerSize', 7, 'HandleVisibility', 'off');
side = 'left';
if x(ix.k) > 60
    side = 'right';
end
text(ax, x(ix.k), T(ix.k), ['  ' gbd.ui.fmt(round(T(ix.k)), lang) ' °C  '], 'FontSize', 9, 'Color', [0.27 0.32 0.38], ...
    'VerticalAlignment', 'bottom', 'HorizontalAlignment', side, 'Interpreter', 'none');
[~, p] = min(abs(c.v1 - c.v2));
high = max([T, limit]);
low = T_b - 0.12 * (high - T_b);
text(ax, x(p), low + 0.02 * (high - low), say('pitch'), 'FontSize', 9, 'Color', grey, 'HorizontalAlignment', 'center', ...
    'VerticalAlignment', 'bottom', 'Interpreter', 'none');
hold(ax, 'off');
xlim(ax, [0 100]);
ylim(ax, [low, high + 0.1 * (high - low)]);
xlabel(ax, say('place'));
ylabel(ax, say('temperature'));
grid(ax, 'on');
legend(ax, h, {say('contact'), say('blank'), say('limit')}, 'Location', 'southoutside', 'Orientation', 'horizontal');
title = say('rise_title');
end
