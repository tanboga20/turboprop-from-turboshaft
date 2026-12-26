function title = drawModes(ax, lang, M, m, links, names)
%DRAWMODES The shapes of the first three modes of a drive train.
%   title = drawModes(ax, lang, M, m, links, names) draws into the axes ax, for the first
%   three modes M (gbd.calc.torsion.modes) of the model m, how far each rotor swings: its
%   angle over its speed ratio, so that all are measured at the turbine, over the largest
%   one. A line joins the rotors a link of the table links joins; a steep line is a link
%   that twists. names are the names {tr, en} of the rotors. Returns the title in lang 'tr'
%   or 'en'. The texts are in data/strings/torsion.csv.

COLORS = [0.129 0.400 0.674; 0.850 0.450 0; 0 0.550 0.400];
STYLES = {'-o', '-s', '-^'};
n = size(M.Phi, 1);
count = min(3, numel(M.f));
hold(ax, 'on');
plot(ax, [0.5, n + 0.5], [0 0], '-', 'Color', [0.7 0.74 0.8], 'HandleVisibility', 'off');
h = gobjects(1, count);
shown = cell(1, count);
for k = 1:count
    y = M.Phi(:, k) ./ m.ratio;
    y = y / max(abs(y));
    [px, py] = deal([]);
    for q = 1:height(links)
        ends = [links.i(q), links.j(q); links.i(q), links.carrier(q)];
        ends = ends(all(ends > 0, 2), :);
        for e = ends'
            px = [px, e', NaN]; %#ok<AGROW>
            py = [py, y(e)', NaN]; %#ok<AGROW>
        end
    end
    h(k) = plot(ax, px, py, STYLES{k}, 'Color', COLORS(k, :), 'MarkerFaceColor', COLORS(k, :), ...
        'LineWidth', 1.6, 'MarkerSize', 6);
    shown{k} = sprintf(gbd.ui.str('torsion_fig_mode_k', lang), k, gbd.ui.fmt(M.f(k), lang, 'Significant', 3));
end
hold(ax, 'off');
xlim(ax, [0.5, n + 0.5]);
ylim(ax, [-1.1 1.1]);
j = 1 + strcmp(lang, 'en');
set(ax, 'XTick', 1:n, 'XTickLabel', cellfun(@(t) t{j}, names, 'UniformOutput', false), ...
    'XTickLabelRotation', 35, 'TickLabelInterpreter', 'none', 'FontSize', 9);
ylabel(ax, gbd.ui.str('torsion_fig_swing', lang));
grid(ax, 'on');
legend(ax, h, shown, 'Location', 'southoutside', 'Orientation', 'horizontal');
title = gbd.ui.str('torsion_fig_modes_title', lang);
end
