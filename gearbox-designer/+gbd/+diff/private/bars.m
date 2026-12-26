function bars(ax, value, names, last, lang)
%BARS One horizontal bar per value [kg], from 0 to either side, its number at its end.
%   The bar of index last is the total and has a colour of its own (0 for none); the first
%   value is at the top. Shared by gbd.diff.massChart and shareChart.

HEAVIER = [0.835 0.369 0];                  % heavier and lighter tell apart without colour
LIGHTER = [0 0.447 0.698];                  % too: they go to the other side
TOTAL = [0.357 0.400 0.459];
INK = gbd.tools.Page.INK;
n = numel(value);
reach = [min([0, value]), max([0, value])];
if diff(reach) == 0
    reach = [-1 1];
end
width = diff(reach);
cla(ax);
hold(ax, 'on');
for k = 1:n
    v = value(k);
    color = HEAVIER;
    if k == last
        color = TOTAL;
    elseif v < 0
        color = LIGHTER;
    end
    if v ~= 0
        barh(ax, k, v, 0.62, 'FaceColor', color, 'EdgeColor', 'none', 'Tag', sprintf('bar%d', k));
    end
    text_ = '0 kg';
    if abs(v) >= 5e-3
        s = signed(v);
        text_ = [s{1 + strcmp(lang, 'en')} ' kg'];
    end
    [x, align] = deal(v + 0.012 * width, 'left');
    if v < 0
        [x, align] = deal(v - 0.012 * width, 'right');
    end
    text(ax, x, k, text_, 'HorizontalAlignment', align, 'VerticalAlignment', 'middle', 'FontSize', 10, ...
        'Color', INK, 'Interpreter', 'none', 'Tag', sprintf('value%d', k));
end
xline(ax, 0, 'Color', INK);
if last > 1
    yline(ax, last - 0.5, 'Color', [0.80 0.83 0.87]);
end
hold(ax, 'off');
set(ax, 'YDir', 'reverse', 'YLim', [0.4, n + 0.6], 'YTick', 1:n, 'YTickLabel', names, 'TickLabelInterpreter', ...
    'none', 'FontSize', 10, 'XGrid', 'on', 'YGrid', 'off', 'Box', 'on', 'Color', 'w', ...
    'XLim', [reach(1) - 0.16 * width * (reach(1) < 0) - 0.02 * width, reach(2) + 0.16 * width]);
xlabel(ax, gbd.ui.str('diff_fig_xlabel', lang), 'Interpreter', 'none');
end
