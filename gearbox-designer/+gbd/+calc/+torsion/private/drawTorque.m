function title = drawTorque(ax, lang, event, t, T, calm, limit)
%DRAWTORQUE The torque of the propeller shaft over time in one event.
%   title = drawTorque(ax, lang, event, t, T, calm, limit) draws into the axes ax the torque
%   T [N·m] over the time t [s] of the event 'stop' (T against the drive) or 'step', with its
%   largest value marked, and the torque without vibration, the line through the points
%   calm (times in its first row, torques in its second), whose last time ends the drawing.
%   limit is the limit [N·m] (NaN: none), a level line. Returns the title in lang 'tr' or
%   'en'. The texts are in data/strings/torsion.csv.

say = @(key) gbd.ui.str(['torsion_fig_' key], lang);
last = calm(1, end);
T = T(t <= last);
t = t(t <= last);
hold(ax, 'on');
h = plot(ax, t, T, '-', 'Color', [0.129 0.400 0.674], 'LineWidth', 1.6);
h(2) = plot(ax, calm(1, :), calm(2, :), '--', 'Color', [0.35 0.40 0.47], 'LineWidth', 1.3);
shown = {say('torque_shaft'), say('torque_calm')};
if isfinite(limit)
    h(3) = plot(ax, [0 last], [limit limit], ':', 'Color', [0.706 0.137 0.094], 'LineWidth', 1.6);
    shown{3} = say('torque_limit');
end
[~, k] = max(abs(T));
plot(ax, t(k), T(k), 'o', 'Color', [0.129 0.400 0.674], 'MarkerFaceColor', [0.129 0.400 0.674], ...
    'MarkerSize', 7, 'HandleVisibility', 'off');
text(ax, t(k), T(k), ['  ' gbd.ui.fmt(round(T(k)), lang) ' N·m'], 'FontSize', 9, ...
    'Color', [0.27 0.32 0.38], 'VerticalAlignment', 'bottom', 'Interpreter', 'none');
hold(ax, 'off');
low = min(T);
high = max([T, limit(isfinite(limit))]);
xlim(ax, [0 last]);
ylim(ax, [low - 0.05 * (high - low), high + 0.15 * (high - low)]);
ax.YAxis.Exponent = 0;
xlabel(ax, say('time'));
ylabel(ax, say(['torque_' event]));
grid(ax, 'on');
legend(ax, h, shown, 'Location', 'southoutside', 'Orientation', 'horizontal');
title = say(['torque_' event '_title']);
end
