function title = drawTorque(ax, lang, M, share, fit)
%DRAWTORQUE The noise index against the torque at the same speeds.
%   title = drawTorque(ax, lang, M, share, fit) draws into the axes ax the index of the meshes M
%   (gbd.calc.noise.index) from a tenth to six fifths of the maximum continuous torque, with marks
%   at the cruise (share) and at the whole. Returns the title in lang 'tr' or 'en'. The texts are
%   in data/strings/noise.csv.

say = @(key) gbd.ui.str(['noise_fig_' key], lang);
s = unique([0.1:0.05:1.2, share, 1]);
at = @(x) gbd.calc.noise.index(M, x, fit);
hold(ax, 'on');
plot(ax, 100 * s, arrayfun(at, s), '-', 'Color', [0.35 0.35 0.35], 'LineWidth', 1.5, 'HandleVisibility', 'off');
plot(ax, 100 * share, at(share), 'o', 'MarkerFaceColor', [0.129 0.400 0.674], 'MarkerEdgeColor', 'none', 'MarkerSize', 9);
plot(ax, 100, at(1), 's', 'MarkerFaceColor', [0.902 0.624 0], 'MarkerEdgeColor', 'none', 'MarkerSize', 9);
hold(ax, 'off');
grid(ax, 'on');
xlabel(ax, say('torque_x'), 'Interpreter', 'none');
ylabel(ax, say('torque_y'), 'Interpreter', 'none');
legend(ax, {say('cruise'), say('max')}, 'Location', 'best', 'Interpreter', 'none');
title = say('torque_title');
end
