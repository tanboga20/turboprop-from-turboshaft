function title = drawProven(ax, lang, q)
%DRAWPROVEN The method on gears whose fate is known, and this mesh beside them.
%   title = drawProven(ax, lang, q) draws into the axes ax a bar for the temperature between the
%   teeth of each gear of gbd.therm.provenGears, red for those that scuffed and blue for those
%   that ran sound, and on top one for this mesh, the best estimate of its verdict q
%   (gbd.therm.scuff). The mark on each bar is the mean scuffing temperature of its oil. Returns
%   the title in lang 'tr' or 'en'. Texts: data/strings/film.csv.

say = @(key) gbd.ui.str(['film_fig_' key], lang);
P = gbd.therm.provenGears();
[~, order] = sort(P.contact, 'descend');
P = P(order, :);
T = [q.contact(1), P.contact.'];
limit = [q.mean, P.limit.'];
n = numel(T);
y = n:-1:1;
red = [0.706 0.137 0.094];
blue = [0.55 0.70 0.85];
color = [0.129 0.400 0.674; blue + P.scuffed .* (red - blue)];
hold(ax, 'on');
for k = 1:n
    barh(ax, y(k), T(k), 0.62, 'FaceColor', color(k, :), 'EdgeColor', 'none', 'HandleVisibility', 'off');
    text(ax, 0, y(k), ['  ' gbd.ui.fmt(round(T(k)), lang) ' °C'], 'FontSize', 9, 'HorizontalAlignment', 'left', ...
        'Color', [1 1 1] * (color(k, 2) < 0.5) + [0.10 0.15 0.20] * (color(k, 2) >= 0.5), 'VerticalAlignment', 'middle', ...
        'Interpreter', 'none');
end
h = plot(ax, NaN, NaN, 's', 'MarkerSize', 9, 'Color', red, 'MarkerFaceColor', red);
h(2) = plot(ax, NaN, NaN, 's', 'MarkerSize', 9, 'Color', blue, 'MarkerFaceColor', blue);
h(3) = plot(ax, reshape([limit; limit; nan(1, n)], 1, []), reshape([y - 0.42; y + 0.42; nan(1, n)], 1, []), '-', ...
    'Color', [0.27 0.32 0.38], 'LineWidth', 1.8);
hold(ax, 'off');
ylim(ax, [0.4, n + 0.6]);
xlim(ax, [0, 1.08 * max([T, limit])]);
set(ax, 'YTick', 1:n, 'YTickLabel', flip([{say('mesh')}; P.(['name_' lang])]), 'TickLabelInterpreter', 'none');
xlabel(ax, say('contact_axis'));
grid(ax, 'on');
legend(ax, h, {say('scuffed'), say('sound'), say('mean')}, 'Location', 'southoutside', 'NumColumns', 3);
title = say('proven_title');
end
