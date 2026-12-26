function title = drawDry(ax, lang, dry, M)
%DRAWDRY The temperatures of a gearbox after its oil is gone.
%   title = drawDry(ax, lang, dry, M) draws into the axes ax the hottest tooth, bearing and wall of
%   the housing over the time after the loss of oil, for the result dry of
%   gbd.calc.special.oilLoss and its network M: the middle run as a line, the range of the hottest
%   tooth between the slow and the fast run as an area, and the ends of the middle and of the slow
%   run, which is the longest. Above 600 °C the drawing is cut off: no gear steel works there.
%   Returns the title in lang 'tr' or 'en'. Texts: data/strings/special.csv.

say = @(key) gbd.ui.str(['special_fig_' key], lang);
GROUP = {'gear', 'bearing', 'case'};
COLOR = [0.706 0.137 0.094; 0.129 0.400 0.674; 0.35 0.40 0.47];
last = shown(dry);
in = dry.t <= last;
t = dry.t(in);
hot = @(T, g) max(T(in, strcmp(M.group, g)), [], 2);
hold(ax, 'on');
[lo, hi] = deal(hot(dry.T_slow, 'gear'), hot(dry.T_fast, 'gear'));
top = min(600, 1.15 * max(max(hot(dry.T, 'gear')), 200));
fill(ax, [t; flipud(t)], [min(lo, top); flipud(min(hi, top))], COLOR(1, :), 'FaceAlpha', 0.13, 'EdgeColor', 'none', 'HandleVisibility', 'off');
h = gobjects(1, 3);
for k = 1:3
    h(k) = plot(ax, t, hot(dry.T, GROUP{k}), '-', 'Color', COLOR(k, :), 'LineWidth', 1.8);
end
names = {say('teeth'), say('bearings'), say('case')};
KEY = {'end', 'most'};
LINE = {'--', ':'};
for k = 1:2
    m = dry.minutes(k + 1);
    if isfinite(m)
        h(end + 1) = plot(ax, [m m], [0 top], LINE{k}, 'Color', [0.27 0.32 0.38], 'LineWidth', 1.4); %#ok<AGROW>
        names{end + 1} = say(KEY{k}); %#ok<AGROW>
    end
end
hold(ax, 'off');
xlim(ax, [0 last]);
ylim(ax, [min(dry.start) - 5, top]);
xlabel(ax, say('time'));
ylabel(ax, say('temperature'));
grid(ax, 'on');
legend(ax, h, names, 'Location', 'southoutside', 'NumColumns', 3);
title = say('dry_title');
end
