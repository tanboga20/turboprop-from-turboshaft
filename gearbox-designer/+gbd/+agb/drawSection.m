function h = drawSection(ax, B, lang)
%DRAWSECTION The accessory gearbox cut open: its shafts one above the other along their axes.
%   h = gbd.agb.drawSection(ax, B, lang) draws the result B of gbd.agb.run into the axes ax, its
%   words in lang. Every shaft stands on a line of its own, so the picture shows what sits on
%   each shaft and in which plane, not the distances between the shafts; those are in
%   gbd.agb.drawFront. Along the box, in mm from its wall on the side of the reducer, everything
%   is to scale. Each line has the shaft, its two bearings (grey), its gears with their teeth in
%   the colour of their plane, and the name of what it turns. h is a struct with the handles
%   gears, shafts and bearings.

cla(ax);
hold(ax, 'on');
col = [0 0.447 0.741; 0.851 0.325 0.098; 0.294 0.545 0.196];
W = B.W;
n = numel(W.shafts);
edge = (B.depth - B.L) / 2;
H = max([W.gears.z] .* [W.gears.mn]);
row = 1.15;
box_ = @(x, y, w, t, c, varargin) patch(ax, x + w / 2 * [-1 1 1 -1], y + t / 2 * [-1 -1 1 1], c, 'EdgeColor', ...
    [0.25 0.29 0.34], varargin{:});
[h.gears, h.shafts, h.bearings] = deal(gobjects(1, 0));
names = cell(1, n);
for j = 1:n
    y = -(j - 1) * row;
    s = W.shafts(j);
    d = min(s.d / H, 0.5);
    h.shafts(end + 1) = box_(B.depth / 2, y, B.depth + 16, d, [0.80 0.83 0.87]);
    if B.shafts(j).own
        for k = 1:2
            b = B.shafts(j).b.brg(k);
            h.bearings(end + 1) = box_(edge + (k - 1) * B.L, y, b.B, min(b.D / H, 0.95), [0.55 0.60 0.66]);
        end
    end
    for g = W.gears([W.gears.shaft] == j)
        x = edge + B.planes.x(g.plane);
        t = max(g.z * g.mn / H, 0.12);
        h.gears(end + 1) = box_(x, y, g.b, t, col(g.plane, :), 'FaceAlpha', 0.85);
        text(ax, x, y + t / 2, sprintf('%d', g.z), 'FontSize', 8, 'HorizontalAlignment', 'center', ...
            'VerticalAlignment', 'bottom', 'Color', col(g.plane, :));
    end
    names{j} = nameOf(s, B, lang);
end
plot(ax, [0 0], [row / 2, -(n - 1) * row - row / 2], 'Color', [0.35 0.40 0.46], 'LineWidth', 1.4);
plot(ax, B.depth * [1 1], [row / 2, -(n - 1) * row - row / 2], 'Color', [0.35 0.40 0.46], 'LineWidth', 1.4);
hold(ax, 'off');
box(ax, 'on');
xlim(ax, [-14, B.depth + 14]);
ylim(ax, [-(n - 1) * row - 0.75, 0.85]);
ax.YTick = fliplr(-(0:n - 1) * row);
ax.YTickLabel = fliplr(names);
ax.TickLabelInterpreter = 'none';
xlabel(ax, gbd.ui.str('agbpage_axis_depth', lang));
end

function t = nameOf(s, B, lang)
if s.acc > 0
    t = B.duties(s.acc).(['name_' lang]);
    if strcmp(s.name, 'drive')
        t = [gbd.ui.str('agbstep_drive', lang) ', ' t];
    end
elseif strcmp(s.name, 'drive')
    t = gbd.ui.str('agbstep_drive', lang);
else
    t = [gbd.ui.str('agbstep_idler', lang) ' ' extractAfter(s.name, 'idler_')];
end
end
