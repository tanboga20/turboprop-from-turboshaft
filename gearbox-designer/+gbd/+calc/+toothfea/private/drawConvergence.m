function title = drawConvergence(ax, lang, levels, sigma, nodes, iso)
%DRAWCONVERGENCE The largest root stress over the fineness of the mesh.
%   title = drawConvergence(ax, lang, levels, sigma, nodes, iso) draws into the axes ax the
%   stress sigma [MPa] of each mesh, levels elements on the fillet radius and nodes nodes, and
%   the line of the stress iso of ISO 6336-3 [MPa] (NaN: none), and returns its title in
%   lang 'tr' or 'en'. Its texts come from data/strings/toothfea.csv.

at = 1:numel(levels);
marks = plot(ax, at, sigma, 'o-', 'LineWidth', 1.6, 'MarkerSize', 7, 'MarkerFaceColor', 'auto');
names = {gbd.ui.str('toothfea_fig_fea', lang)};
hold(ax, 'on');
if isfinite(iso)
    marks(end + 1) = plot(ax, [0.5, at(end) + 0.5], [iso, iso], 'k--', 'LineWidth', 1.4);
    names{end + 1} = gbd.ui.str('toothfea_fig_iso', lang);
end
hold(ax, 'off');
every = [sigma, iso(isfinite(iso))];
ylim(ax, [min(every) - 0.06 * max(every), 1.06 * max(every)]);
xlim(ax, [0.5, at(end) + 0.5]);
ticks = arrayfun(@(n, m) sprintf(gbd.ui.str('toothfea_fig_tick', lang), gbd.ui.fmt(n, lang), ...
    gbd.ui.fmt(m, lang)), levels, nodes, 'UniformOutput', false);
set(ax, 'XTick', at, 'XTickLabel', ticks);
grid(ax, 'on');
xlabel(ax, gbd.ui.str('toothfea_fig_levels', lang));
ylabel(ax, gbd.ui.str('toothfea_fig_stress', lang));
legend(ax, marks, names, 'Location', 'best');
title = gbd.ui.str('toothfea_fig_convergence', lang);
end
