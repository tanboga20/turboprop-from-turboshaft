function title = drawFrequencies(ax, lang, f, x, margin, mesh)
%DRAWFREQUENCIES The natural frequencies of the housing beside what may excite them.
%   title = drawFrequencies(ax, lang, f, x, margin, mesh) draws into the axes ax, on a logarithmic
%   scale, the natural frequencies f [Hz] as points over their numbers, those closer than
%   margin [%] to an excitation in red, and the excitations x (struct array with name {tr, en}
%   and f) as lines with the band of this distance; the meshing frequencies mesh [Hz], NaN
%   left out, are grey lines without a band. Returns the title in lang 'tr' or 'en';
%   the texts come from data/strings/housingfea.csv.

BLUE = [0.129 0.400 0.674];
RED = [0.706 0.137 0.094];
INK = [0.27 0.32 0.38];
BAND = [0.850 0.450 0];
n = numel(f);
near = false(1, n);
hold(ax, 'on');
right = n + 0.6;
for e = x
    near = near | 100 * abs(f / e.f - 1) < margin;
    patch(ax, [0.4 right right 0.4], e.f * (1 + [-1 -1 1 1] * margin / 100), BAND, 'FaceAlpha', 0.2, 'EdgeColor', 'none');
    plot(ax, [0.4 right], [e.f e.f], '-', 'Color', BAND, 'LineWidth', 1.2);
end
for q = unique(mesh(isfinite(mesh)))
    plot(ax, [0.4 right], [q q], '-', 'Color', [0.6 0.6 0.6], 'LineWidth', 1.2);
    x(end + 1) = struct('name', {{gbd.ui.str('housingfea_fig_freq_mesh', 'tr'), ...
        gbd.ui.str('housingfea_fig_freq_mesh', 'en')}}, 'f', q); %#ok<AGROW>
end
[~, order] = sort([x.f]);
last = 0;
for e = x(order)                                 % names of close lines one above the other
    last = max(e.f, 1.13 * last);
    text(ax, right + 0.1, last, e.name{1 + strcmp(lang, 'en')}, 'Color', INK, 'FontSize', 9, ...
        'VerticalAlignment', 'middle', 'Interpreter', 'none');
end
for k = 1:n
    col = BLUE;
    if near(k)
        col = RED;
    end
    plot(ax, k, f(k), 'o', 'Color', col, 'MarkerFaceColor', col, 'MarkerSize', 8);
    text(ax, k, f(k) * 1.07, gbd.ui.fmt(f(k), lang, 'Significant', 3), 'Color', INK, 'FontSize', 9, ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', 'Interpreter', 'none');
end
hold(ax, 'off');
set(ax, 'YScale', 'log');
shown = [f(:); reshape([x.f], [], 1)];
xlim(ax, [0.4, right + 0.42 * n]);
ylim(ax, [0.7 * min(shown), 1.5 * max(shown)]);
xticks(ax, 1:n);
xlabel(ax, gbd.ui.str('housingfea_fig_freq_x', lang));
ylabel(ax, gbd.ui.str('housingfea_fig_freq_y', lang));
grid(ax, 'on');
title = gbd.ui.str('housingfea_fig_freq_title', lang);
end
