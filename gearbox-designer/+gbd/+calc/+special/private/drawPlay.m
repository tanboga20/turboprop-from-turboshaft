function title = drawPlay(ax, lang, dry)
%DRAWPLAY The clearance of the bearings after the oil is gone.
%   title = drawPlay(ax, lang, dry) draws into the axes ax the clearance of each bearing over the
%   time after the loss of oil, middle run of gbd.calc.special.oilLoss. The three that close first
%   are named, the others are thin lines; at the line of 0 a bearing begins to jam. Without a
%   clearance class the axes say so. Returns the title in lang 'tr' or 'en'. Texts:
%   data/strings/special.csv.

say = @(key) gbd.ui.str(['special_fig_' key], lang);
j = 1 + strcmp(lang, 'en');
last = shown(dry);
in = dry.t <= last;
t = dry.t(in);
known = find(all(isfinite(dry.play), 1));
if isempty(known)
    text(ax, 0.5, 0.5, say('no_play'), 'Units', 'normalized', 'HorizontalAlignment', 'center', 'Interpreter', 'none');
    title = say('play_title');
    return
end
P = dry.play(in, known);
[~, order] = sort(min(P, [], 1));
COLOR = [0.706 0.137 0.094; 0.129 0.400 0.674; 0.20 0.55 0.35];
hold(ax, 'on');
others = plot(ax, t, P(:, order(4:end)), '-', 'Color', [0.75 0.79 0.84], 'LineWidth', 1);
h = gobjects(1, 0);
names = {};
for k = 1:min(3, numel(order))
    h(k) = plot(ax, t, P(:, order(k)), '-', 'Color', COLOR(k, :), 'LineWidth', 1.8);
    names{k} = dry.play_name{known(order(k)), j}; %#ok<AGROW>
end
if ~isempty(others)
    h(end + 1) = others(1);
    names{end + 1} = say('others');
end
h(end + 1) = plot(ax, [0 last], [0 0], '--', 'Color', [0.35 0.40 0.47], 'LineWidth', 1.4);
names{end + 1} = say('jams');
hold(ax, 'off');
xlim(ax, [0 last]);
high = max(P(:));
low = min(max(min(P(:)), -0.5 * max(high, 1)), 0);       % far below 0 the bearing has jammed long ago
ylim(ax, [low - 0.08 * (high - low), high + 0.08 * (high - low)]);
xlabel(ax, say('time'));
ylabel(ax, say('clearance'));
grid(ax, 'on');
legend(ax, h, names, 'Location', 'southoutside', 'Interpreter', 'none');
title = say('play_title');
end
