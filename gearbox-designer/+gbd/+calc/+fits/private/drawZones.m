function title = drawZones(ax, lang, z)
%DRAWZONES The drawing of the fits calculator: the tolerance zones on the zero line.
%   title = drawZones(ax, lang, z) draws into the axes ax, on one scale in µm with the
%   nominal size as the zero line, the tolerance zone of the hole and of the shaft at
%   20 °C and beside them the range of the clearance, its part above the zero line a
%   clearance, below it an interference; each limit is written at its edge. z has the
%   fields
%     names        {hole {tr, en}, shaft {tr, en}}; ' | ' in a name starts its second line
%     hole, shaft  the limit deviations [lower upper] [µm]
%     cold, hot    the clearance [smallest largest] at 20 °C and in operation [µm]
%     isHot        whether the range in operation is drawn (it differs from that at 20 °C)
%   Returns its title in lang 'tr' or 'en'; its texts come from data/strings/fits.csv.

HOLE = [0.20 0.45 0.70];
SHAFT = [0.55 0.55 0.58];
PLAY = [0.30 0.65 0.40];
TIGHT = [0.80 0.35 0.25];
str = @(key) gbd.ui.str(key, lang);
j = 1 + strcmp(lang, 'en');

bands = [z.hole; z.shaft; z.cold];
names = {z.names{1}{j}, z.names{2}{j}, str('fits_fig_cold')};
if z.isHot
    bands(4, :) = z.hot;
    names{4} = str('fits_fig_hot');
end
n = size(bands, 1);
hold(ax, 'on');
box(1, bands(1, :), HOLE);
box(2, bands(2, :), SHAFT);
for k = 3:n
    b = bands(k, :);
    if b(1) < 0 && b(2) > 0
        box(k, [b(1) 0], TIGHT);
        box(k, [0 b(2)], PLAY);
    elseif b(2) <= 0
        box(k, b, TIGHT);
    else
        box(k, b, PLAY);
    end
end
plot(ax, [0.4, n + 1], [0 0], '-', 'Color', [0.1 0.1 0.1], 'LineWidth', 1.2);
span = max([bands(:); 0]) - min([bands(:); 0]);
for k = 1:n
    note(k, bands(k, 2), 'bottom', 0.02 * span);
    note(k, bands(k, 1), 'top', -0.02 * span);
end
hold(ax, 'off');
% the colours of the range, named beside the zero line
text(ax, n + 0.95, 0.02 * span, str('fits_fig_play'), 'Color', PLAY * 0.75, 'FontSize', 10, ...
    'HorizontalAlignment', 'right', 'VerticalAlignment', 'bottom');
text(ax, n + 0.95, -0.02 * span, str('fits_fig_tight'), 'Color', TIGHT * 0.85, 'FontSize', 10, ...
    'HorizontalAlignment', 'right', 'VerticalAlignment', 'top');
xlim(ax, [0.4, n + 1]);
ylim(ax, [min([bands(:); 0]) - 0.16 * span, max([bands(:); 0]) + 0.16 * span]);
xticks(ax, 1:n);
xticklabels(ax, strrep(names, ' | ', '\newline'));
xtickangle(ax, 0);
ax.TickLabelInterpreter = 'tex';
ylabel(ax, str('fits_fig_y'));
ax.YGrid = 'on';
title = str('fits_fig_title');

    function box(x, b, color)
        patch(ax, x + 0.28 * [-1 1 1 -1], b([1 1 2 2]), color, 'FaceAlpha', 0.75, 'EdgeColor', color * 0.7);
    end

    function note(x, y, side, off)
        % a limit with its sign, off the edge of its zone and over the zero line
        s = gbd.ui.fmt(y, lang);
        if y > 0
            s = ['+' s];
        end
        text(ax, x, y + off, s, 'HorizontalAlignment', 'center', 'VerticalAlignment', side, 'FontSize', 11, ...
            'BackgroundColor', 'w', 'Margin', 0.5);
    end
end
