function title = drawFilm(ax, lang, c, fi)
%DRAWFILM The oil film along the path of contact against the roughness of the flanks.
%   title = drawFilm(ax, lang, c, fi) draws into the axes ax the film fi.path [µm]
%   (gbd.calc.film.lambda) over the place on the path of contact c.s, its thinnest point, the
%   roughness of the two flanks together, sigma, and four times it, from where the film keeps
%   the flanks apart. Returns the title in lang 'tr' or 'en'. Texts: data/strings/film.csv.

say = @(key) gbd.ui.str(['film_fig_' key], lang);
blue = [0.129 0.400 0.674];
grey = [0.35 0.40 0.47];
x = 100 * c.s;
hold(ax, 'on');
h = plot(ax, x, fi.path, '-', 'Color', blue, 'LineWidth', 1.8);
h(2) = plot(ax, [0 100], fi.sigma * [1 1], '--', 'Color', grey, 'LineWidth', 1.3);
h(3) = plot(ax, [0 100], 4 * fi.sigma * [1 1], ':', 'Color', grey, 'LineWidth', 1.6);
plot(ax, x(fi.k), fi.h, 'o', 'Color', blue, 'MarkerFaceColor', blue, 'MarkerSize', 7, 'HandleVisibility', 'off');
text(ax, x(fi.k), fi.h, ['  ' gbd.ui.fmtShort(fi.h, lang, []) ' µm'], 'FontSize', 9, 'Color', [0.27 0.32 0.38], ...
    'VerticalAlignment', 'top', 'Interpreter', 'none');
hold(ax, 'off');
xlim(ax, [0 100]);
ylim(ax, [0, 1.15 * max(4 * fi.sigma, 1.3 * fi.h)]);
xlabel(ax, say('place'));
ylabel(ax, say('film'));
grid(ax, 'on');
legend(ax, h, {say('film_line'), say('sigma'), say('apart')}, 'Location', 'southoutside', 'Orientation', 'horizontal');
title = say('film_title');
end
