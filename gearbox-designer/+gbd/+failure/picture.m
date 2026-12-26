function file = picture(file, T, lang)
%PICTURE The chain of causes as a PNG file, for the report of a design.
%   file = gbd.failure.picture(file, T, lang) draws T (gbd.failure.tree) without a window and writes it.

fig = figure('Visible', 'off', 'Color', 'w', 'Units', 'pixels', 'Position', [100 100 960 540]);
done = onCleanup(@() delete(fig));
ax = axes(fig, 'Units', 'normalized', 'Position', [0.01 0.01 0.98 0.98]);
gbd.failure.drawTree(ax, T, lang);
exportgraphics(ax, file, 'Resolution', 150);
clear done
end
