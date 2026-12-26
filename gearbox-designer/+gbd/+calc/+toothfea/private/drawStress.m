function title = drawStress(ax, lang, r, sigma)
%DRAWSTRESS The stress map of the tooth root calculator.
%   title = drawStress(ax, lang, r, sigma) draws into the axes ax the first principal stress
%   of the result r of gbd.calc.toothfea.rootFea at the stress sigma = F_t/(b m_n) [MPa] on the
%   loaded tooth, its load, the point of the largest stress and ISO 6336-3's critical
%   section, between the two 30 degree tangents; the colours run from 0 to that largest
%   stress. It returns its title in lang 'tr' or 'en'. Its texts come from
%   data/strings/toothfea.csv.

p = r.outline;
mn = p.m_n;
e = r.mesh.elements;
tri = [e([1 4 6], :), e([4 2 5], :), e([6 5 3], :), e([4 5 6], :)].';
patch(ax, 'Faces', tri, 'Vertices', r.mesh.nodes.', 'FaceVertexCData', sigma * r.s1, ...
    'FaceColor', 'interp', 'EdgeColor', 'none');
hold(ax, 'on');
plot(ax, [-p.P(1, :), fliplr(p.P(1, :))], [p.P(2, :), fliplr(p.P(2, :))], 'Color', [0.25 0.25 0.25], ...
    'LineWidth', 0.8);
marks = gobjects(1, 0);
names = {};
on = ~isnan(p.tangent);
[t, i] = unique(p.tangent(on));
Q = p.P(:, on);
if t(1) < 30 && t(end) > 30
    q = interp1(t, Q(:, i).', 30);
    marks(end + 1) = plot(ax, [-q(1), q(1)], [q(2), q(2)], 'w--', 'LineWidth', 1.6);
    names{end + 1} = gbd.ui.str('toothfea_fig_section', lang);
end
marks(end + 1) = plot(ax, r.at(1), r.at(2), 'o', 'LineStyle', 'none', 'MarkerSize', 9, 'LineWidth', 1.8, ...
    'MarkerEdgeColor', [0.85 0.1 0.1]);
names{end + 1} = gbd.ui.str('toothfea_fig_max', lang);
from = r.load - 1.1 * mn * r.toward;
marks(end + 1) = quiver(ax, from(1), from(2), 1.1 * mn * r.toward(1), 1.1 * mn * r.toward(2), 'off', ...
    'Color', [0.1 0.1 0.1], 'LineWidth', 1.8, 'MaxHeadSize', 0.8);
names{end + 1} = gbd.ui.str('toothfea_fig_load', lang);
hold(ax, 'off');
axis(ax, 'equal');
xlim(ax, 2.6 * mn * [-1 1]);
ylim(ax, [p.r_root - 1.2 * mn, p.r_tip + 0.4 * mn]);
box(ax, 'on');
set(ax, 'Color', [0.93 0.93 0.93]);
colormap(ax, parula(256));
clim(ax, [0, sigma * r.Y]);
bar = colorbar(ax);
bar.Label.String = gbd.ui.str('toothfea_fig_color', lang);
xlabel(ax, 'mm');
ylabel(ax, 'mm');
h = legend(ax, marks, names, 'Location', 'southoutside', 'NumColumns', 3);
h.Color = [0.75 0.75 0.75];
title = gbd.ui.str('toothfea_fig_map', lang);
end
