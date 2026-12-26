function title = drawBacklash(ax, lang, e, yield)
%DRAWBACKLASH The torque of the propeller shaft in the sudden stop, with and without backlash.
%   title = drawBacklash(ax, lang, e, yield) draws into the axes ax both runs e
%   (simscapeCompare, the event 'stop') over the time, the torque [N·m] positive in the
%   sense of the drive, and the torque at yield (NaN: none) on the side of the larger
%   torque, unless it is more than twice as far away. Returns the title in lang 'tr' or 'en'. The texts are in data/strings/torsion.csv.

say = @(key) gbd.ui.str(['torsion_fig_' key], lang);
hold(ax, 'on');
plot(ax, [0 e.t_end], [0 0], '-', 'Color', [0.7 0.74 0.8], 'HandleVisibility', 'off');
h = plot(ax, e.calmt, e.calmT, '--', 'Color', [0.35 0.40 0.47], 'LineWidth', 1.4);
h(2) = plot(ax, e.t, e.T, '-', 'Color', [0.850 0.450 0], 'LineWidth', 1.6);
shown = {say('gap_none'), say('gap_with')};
all = [e.calmT, e.T];
[most, k] = max(abs(all));
if yield < 2 * most
    y = sign(all(k)) * yield;
    h(3) = plot(ax, [0 e.t_end], [y y], ':', 'Color', [0.706 0.137 0.094], 'LineWidth', 1.6);
    shown{3} = say('gap_yield');
    all(end + 1) = y;
end
hold(ax, 'off');
xlim(ax, [0 e.t_end]);
span = max(max(all) - min(all), eps(max(abs(all))) + 1e-9);
ylim(ax, [min(all) - 0.08 * span, max(all) + 0.08 * span]);
xlabel(ax, say('time'));
ylabel(ax, say('torque_step'));
grid(ax, 'on');
legend(ax, h, shown, 'Location', 'southoutside', 'Orientation', 'horizontal');
title = say('gap_title');
end
