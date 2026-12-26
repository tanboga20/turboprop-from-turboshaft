function title = drawMicropitting(ax, lang, r)
%DRAWMICROPITTING The oil film along the path of contact against the one micropitting needs.
%   title = drawMicropitting(ax, lang, r) draws into the axes ax the specific film r.path of
%   gbd.calc.film.micropitting over the place on the path of contact, the seven places of the
%   document, the thinnest of them and the limit r.limit. Returns the title in lang 'tr' or
%   'en'. Texts: data/strings/film.csv.

say = @(key) gbd.ui.str(['film_fig_' key], lang);
blue = [0.129 0.400 0.674];
red = [0.698 0.133 0.133];
x = 100 * r.P.s;
lam = r.path;
hold(ax, 'on');
h = plot(ax, x(8:end), lam(8:end), '-', 'Color', blue, 'LineWidth', 1.8);
h(2) = plot(ax, [0 100], r.limit * [1 1], '--', 'Color', red, 'LineWidth', 1.6);
plot(ax, x(1:7), lam(1:7), 'o', 'Color', blue, 'MarkerFaceColor', [1 1 1], 'MarkerSize', 6, 'HandleVisibility', 'off');
plot(ax, x(r.k), r.lam, 'o', 'Color', blue, 'MarkerFaceColor', blue, 'MarkerSize', 7, 'HandleVisibility', 'off');
text(ax, x(r.k), r.lam, ['  ' gbd.ui.fmtShort(r.lam, lang, r.limit)], 'FontSize', 9, 'Color', [0.27 0.32 0.38], ...
    'VerticalAlignment', 'top', 'Interpreter', 'none');
hold(ax, 'off');
xlim(ax, [0 100]);
ylim(ax, [0, 1.2 * max(r.limit, min(max(lam(1:7)), 6 * r.lam))]);
xlabel(ax, say('place'));
ylabel(ax, say('ratio'));
grid(ax, 'on');
legend(ax, h, {say('film_line'), say('least')}, 'Location', 'southoutside', 'Orientation', 'horizontal');
title = say('micropitting_title');
end
