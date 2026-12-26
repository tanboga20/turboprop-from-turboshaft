function title = drawMeasured(ax, lang, family)
%DRAWMEASURED The efficiency calculated beside the one measured in the wind tunnel.
%   title = drawMeasured(ax, lang, family) draws into the axes ax the efficiency of the NACA
%   propeller with the sections family (gbd.blade.accuracy) over the advance ratio: a line per
%   blade angle as measured, points as calculated at the same power. Returns the title in lang
%   'tr' or 'en'. The texts are in data/strings/blade.csv.

say = @(key) gbd.ui.str(['blade_fig_' key], lang);
A = gbd.blade.accuracy(family);
T = A.T;
blue = [0.129 0.400 0.674];
hold(ax, 'on');
for b = unique(T.beta75_deg)'
    t = sortrows(T(T.beta75_deg == b, :), 'J');
    h = plot(ax, t.J, 100 * t.eta, '-', 'Color', blue, 'LineWidth', 1.8);
    text(ax, t.J(end), 100 * t.eta(end), [' ' gbd.ui.fmt(b, lang) '°'], 'Color', blue, 'Interpreter', 'none');
end
g = plot(ax, T.J, 100 * T.eta_calc, 'o', 'Color', [0.75 0.1 0.1], 'LineWidth', 1.3);
hold(ax, 'off');
grid(ax, 'on');
set(ax, 'XLim', [0, 1.1 * max(T.J)], 'YLim', [0 100]);
xlabel(ax, say('measured_x'), 'Interpreter', 'none');
ylabel(ax, say('measured_y'), 'Interpreter', 'none');
legend(ax, [h, g], {say(['measured_' family]), say('calculated')}, 'Location', 'southeast', 'Interpreter', 'none');
title = say('measured_title');
end
