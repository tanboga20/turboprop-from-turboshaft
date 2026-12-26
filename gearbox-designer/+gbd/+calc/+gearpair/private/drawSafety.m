function title = drawSafety(ax, lang, ratios)
%DRAWSAFETY The drawing of the gear pair calculator: its six safety ratios.
%   title = drawSafety(ax, lang, ratios) draws into the axes ax the bars of the six
%   ratios S/S_min (S_H, S_F1, S_F2 and the three of the static check, from the top;
%   a ratio not evaluated, NaN, has no bar), each named in words with its symbol, and the
%   line of 1, the least ratio accepted, and returns its title in lang 'tr' or 'en'. Its
%   texts come from data/strings/gearpair.csv.

symbols = {'S_H', 'S_{F1}', 'S_{F2}', 'S_{H,st}', 'S_{F1,st}', 'S_{F2,st}'};
names = cellfun(@(id, symbol) [gbd.ui.str(['gearpair_fig_' id], lang) ' ' symbol], ...
    {'S_H', 'S_F1', 'S_F2', 'S_H_st', 'S_F1_st', 'S_F2_st'}, symbols, 'UniformOutput', false);
barh(ax, 1:6, ratios, 0.6);
hold(ax, 'on');
xline(ax, 1, '--', gbd.ui.str('gearpair_fig_limit', lang), 'LineWidth', 1.2, ...
    'LabelVerticalAlignment', 'bottom', 'LabelOrientation', 'horizontal');
hold(ax, 'off');
set(ax, 'YTick', 1:6, 'YTickLabel', names, 'YDir', 'reverse', 'TickLabelInterpreter', 'tex');
ylim(ax, [0.4, 7.1]);                                % room for the word of the line under the bars
xlabel(ax, gbd.ui.str('gearpair_fig_ylabel', lang), 'Interpreter', 'tex');
title = gbd.ui.str('gearpair_fig_title', lang);
end
