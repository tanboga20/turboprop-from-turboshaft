function title = drawRise(ax, lang, c, fl, teeth, q)
%DRAWRISE The temperature between the teeth along the path of contact.
%   title = drawRise(ax, lang, c, fl, teeth, q) draws into the axes ax the temperature of the
%   teeth teeth(1) plus the flash temperature fl.path (gbd.therm.flash) over the place on the path
%   of contact fl.s, its highest point, the same for the hottest teeth teeth(2), the pitch point of
%   the path c (gbd.calc.film.path), where the flanks do not slide, and the two limits of the
%   verdict q (gbd.therm.scuff). Returns the title in lang 'tr' or 'en'. Texts:
%   data/strings/film.csv.

say = @(key) gbd.ui.str(['film_fig_' key], lang);
blue = [0.129 0.400 0.674];
grey = [0.35 0.40 0.47];
red = [0.706 0.137 0.094];
x = 100 * fl.s(:).';
T = teeth(1) + fl.path(:).';
hold(ax, 'on');
h = plot(ax, x, T, '-', 'Color', blue, 'LineWidth', 1.8);
name = {say('contact')};
if teeth(2) > teeth(1)
    h(end + 1) = plot(ax, x, teeth(2) + fl.path(:).', '--', 'Color', blue, 'LineWidth', 1.3);
    name{end + 1} = say('contact_max');
end
h(end + 1) = plot(ax, [0 100], teeth([1 1]), '-.', 'Color', grey, 'LineWidth', 1.3);
h(end + 1) = plot(ax, [0 100], [q.low q.low], ':', 'Color', [0.80 0.47 0.13], 'LineWidth', 1.8);
h(end + 1) = plot(ax, [0 100], [q.mean q.mean], '-', 'Color', red, 'LineWidth', 1.3);
name = [name, {say('tooth'), say('low'), say('mean')}];
[~, k] = max(T);
plot(ax, x(k), T(k), 'o', 'Color', blue, 'MarkerFaceColor', blue, 'MarkerSize', 7, 'HandleVisibility', 'off');
side = 'left';
if x(k) > 60
    side = 'right';
end
text(ax, x(k), T(k), ['  ' gbd.ui.fmt(round(T(k)), lang) ' °C  '], 'FontSize', 9, 'Color', [0.27 0.32 0.38], ...
    'VerticalAlignment', 'bottom', 'HorizontalAlignment', side, 'Interpreter', 'none');
high = max([T + teeth(2) - teeth(1), q.mean]);
low = teeth(1) - 0.12 * (high - teeth(1));
[~, p] = min(abs(c.v1 - c.v2));
text(ax, 100 * c.s(p), low + 0.02 * (high - low), say('pitch'), 'FontSize', 9, 'Color', grey, 'HorizontalAlignment', 'center', ...
    'VerticalAlignment', 'bottom', 'Interpreter', 'none');
hold(ax, 'off');
xlim(ax, [0 100]);
ylim(ax, [low, high + 0.1 * (high - low)]);
xlabel(ax, say('place'));
ylabel(ax, say('temperature'));
grid(ax, 'on');
legend(ax, h, name, 'Location', 'southoutside', 'NumColumns', 3);
title = say('rise_title');
end
