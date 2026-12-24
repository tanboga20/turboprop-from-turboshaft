function title = drawStrength(ax, lang, dry)
%DRAWSTRENGTH What the heat takes from the strength of the teeth after the oil is gone.
%   title = drawStrength(ax, lang, dry) draws into the axes ax the smallest static safety factors of
%   the teeth against pitting and against breakage over the time after the loss of oil, middle run
%   of gbd.calc.special.oilLoss, and the line of 1, below which the hot teeth no longer carry the
%   torque. A curve ends where the softening of the steel is not measured. Without the static
%   safety factors of the teeth the axes say so. Returns the title in lang 'tr' or 'en'.
%   Texts: data/strings/special.csv.

say = @(key) gbd.ui.str(['special_fig_' key], lang);
last = shown(dry);
in = dry.t <= last;
[H, F] = deal(dry.SH(in), dry.SF(in));
[H(H == 0), F(F == 0)] = deal(NaN);
t = dry.t(in);
if ~any(isfinite([H; F]))
    text(ax, 0.5, 0.5, say('no_teeth'), 'Units', 'normalized', 'HorizontalAlignment', 'center', 'Interpreter', 'none');
    title = say('strength_title');
    return
end
hold(ax, 'on');
h = plot(ax, t, F, '-', 'Color', [0.129 0.400 0.674], 'LineWidth', 1.8);
h(2) = plot(ax, t, H, '-', 'Color', [0.20 0.55 0.35], 'LineWidth', 1.8);
h(3) = plot(ax, [0 last], [1 1], '--', 'Color', [0.706 0.137 0.094], 'LineWidth', 1.4);
hold(ax, 'off');
xlim(ax, [0 last]);
ylim(ax, [0, 1.1 * max([H; F])]);
xlabel(ax, say('time'));
ylabel(ax, say('safety'));
grid(ax, 'on');
legend(ax, h, {say('SF'), say('SH'), say('one')}, 'Location', 'southoutside', 'Orientation', 'horizontal');
title = say('strength_title');
end
