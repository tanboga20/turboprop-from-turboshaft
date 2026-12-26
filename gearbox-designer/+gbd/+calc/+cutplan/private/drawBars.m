function title = drawBars(ax, lang, G, Lbar, trim, kerf, page)
%DRAWBARS The bars of one diameter as strips, cut as the plan says.
%   title = drawBars(ax, lang, G, Lbar, trim, kerf, page) draws into the axes ax a strip for
%   each set of bars cut alike (G.cuts, all lengths in 0.01 mm): the blanks from the left in
%   the order of the cuts, then the length left over and the end trim. A blank length keeps
%   its color in every strip and drawing of the diameter (G.lengths); its number stands in
%   the blank where it has room, and in the legend. From the ninth length on they share one
%   gray. page is the number of this drawing and of all drawings of the diameter. Returns
%   its title in lang 'tr' or 'en'.

COLORS = [37 125 224; 244 114 48; 0 184 148; 242 166 0; 238 127 172; 0 138 23; 106 76 226; 236 70 71] / 255;
OTHER = [0.45 0.51 0.58];
REST = [0.90 0.92 0.94];
TRIM = [0.25 0.29 0.34];
INK = [0.11 0.15 0.20];

n = numel(G.cuts);
boxes = cell(1, numel(G.lengths));                  % the ends of the blanks, by length
[rest, last] = deal(zeros(4, 0));
labels = cell(1, n);
hold(ax, 'on');
for k = 1:n
    c = G.cuts(k);
    at = cumsum([0, c.l + kerf]);
    for j = 1:numel(c.l)
        i = find(G.lengths == c.l(j));
        boxes{i} = [boxes{i}, [at(j); at(j) + c.l(j); k; 0]];
    end
    if c.rest > 0
        rest(:, end + 1) = [Lbar - trim - c.rest; Lbar - trim; k; c.rest]; %#ok<AGROW>
    end
    last(:, end + 1) = [Lbar - trim; Lbar; k; 0]; %#ok<AGROW>
    if c.to > c.from
        labels{k} = sprintf(gbd.ui.str('cutplan_fig_many', lang), c.from, c.to, c.to - c.from + 1);
    else
        labels{k} = sprintf(gbd.ui.str('cutplan_fig_one', lang), c.from);
    end
end

h = gobjects(1, 0);
names = {};
shared = false;
for i = find(~cellfun(@isempty, boxes))
    color = OTHER;
    if i <= size(COLORS, 1)
        color = COLORS(i, :);
    end
    p = strips(ax, boxes{i}, color);
    name = gbd.ui.fmt(G.lengths(i) / 100, lang, 'Significant', 9);
    if i <= size(COLORS, 1)
        h(end + 1) = p; %#ok<AGROW>
        names{end + 1} = [name ' mm']; %#ok<AGROW>
    elseif ~shared
        shared = true;
        h(end + 1) = p; %#ok<AGROW>
        names{end + 1} = gbd.ui.str('cutplan_fig_other', lang); %#ok<AGROW>
    end
    inside(ax, boxes{i}, name, inkOn(color, INK), Lbar);
end
if ~isempty(rest)
    h(end + 1) = strips(ax, rest, REST);
    names{end + 1} = gbd.ui.str('cutplan_fig_rest', lang);
    for r = rest
        inside(ax, r, gbd.ui.fmt(r(4) / 100, lang, 'Significant', 9), INK, Lbar);
    end
end
if trim > 0
    h(end + 1) = strips(ax, last, TRIM);
    names{end + 1} = gbd.ui.str('cutplan_fig_trim', lang);
end
hold(ax, 'off');

xlim(ax, [0, Lbar / 100]);
set(ax, 'YDir', 'reverse', 'YLim', [0.4, max(n, 4) + 0.6], 'YTick', 1:n, 'YTickLabel', labels, ...
    'TickLabelInterpreter', 'none', 'TickLength', [0 0], 'Box', 'off', 'Layer', 'top');
x = get(ax, 'XTick');
set(ax, 'XTick', x, 'XTickLabel', arrayfun(@(v) gbd.ui.fmt(v, lang), x, 'UniformOutput', false));
xlabel(ax, gbd.ui.str('cutplan_fig_axis', lang));
legend(ax, h, names, 'Location', 'southoutside', 'NumColumns', 5, 'Interpreter', 'none', 'Box', 'off');
title = sprintf(gbd.ui.str('cutplan_fig_title', lang), gbd.ui.fmt(G.D / 100, lang, 'Significant', 9));
if page(2) > 1
    title = sprintf('%s (%d/%d)', title, page);
end
end

function p = strips(ax, B, color)
% The boxes B (a column each: from, to [0.01 mm], strip) in one color, a white line between
% two of them.
p = patch(ax, 'XData', B([1 2 2 1], :) / 100, 'YData', B([3 3 3 3], :) + 0.38 * [-1; -1; 1; 1], ...
    'FaceColor', color, 'EdgeColor', 'w', 'LineWidth', 1);
end

function inside(ax, B, name, color, Lbar)
% The name in the middle of each box of B with room for it: a character takes about 1.2 %
% of the narrowest drawing of the app.
B = B(:, (B(2, :) - B(1, :)) / Lbar > 0.012 * numel(name) + 0.012);
if ~isempty(B)
    text(ax, (B(1, :) + B(2, :)) / 200, B(3, :), name, 'Color', color, 'FontSize', 9, ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', 'Interpreter', 'none');
end
end

function c = inkOn(color, dark)
% White or dark, the one that stands out more on color (contrast ratio of WCAG 2).
c = dark;
if 1.05 / (light(color) + 0.05) > (light(color) + 0.05) / (light(dark) + 0.05)
    c = [1 1 1];
end
end

function y = light(rgb)
% The relative luminance of an sRGB color.
low = rgb <= 0.04045;
x = ((rgb + 0.055) / 1.055).^2.4;
x(low) = rgb(low) / 12.92;
y = x * [0.2126; 0.7152; 0.0722];
end
