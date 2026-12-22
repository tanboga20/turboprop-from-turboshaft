function title = drawSafety(ax, lang, ratios)
%DRAWSAFETY The drawing of the gear pair calculator: its six safety ratios.
%   title = drawSafety(ax, lang, ratios) draws into the axes ax the bars of the six
%   ratios S/S_min (S_H, S_F1, S_F2 and the three of the static check, in this order;
%   a ratio not evaluated, NaN, has no bar) and the line of 1, the least ratio
%   accepted, and returns its title in lang 'tr' or 'en'. Its texts come from
%   data/strings/gearpair.csv.

names = {'S_H', 'S_{F1}', 'S_{F2}', 'S_{H,st}', 'S_{F1,st}', 'S_{F2,st}'};
bar(ax, 1:6, ratios, 0.6);
hold(ax, 'on');
yline(ax, 1, '--', 'LineWidth', 1.2);
hold(ax, 'off');
set(ax, 'XTick', 1:6, 'XTickLabel', names, 'TickLabelInterpreter', 'tex');
xlim(ax, [0.4, 6.6]);
ylabel(ax, gbd.ui.str('gearpair_fig_ylabel', lang), 'Interpreter', 'tex');
title = gbd.ui.str('gearpair_fig_title', lang);
end
