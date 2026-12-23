function h = drawFront(ax, B, Y, lang)
%DRAWFRONT The accessory gearbox seen from the front, along the propeller axis.
%   h = gbd.agb.drawFront(ax, B, Y, lang) draws into the axes ax the result B of gbd.agb.run
%   on the site Y = gbd.agb.site(res), its words in lang ('tr' or 'en'). x is to the right, y
%   up, in mm, in the frame of the part plan; the propeller is in front of the picture.
%     the housing     the outline around gears, bearing seats and pads
%     the gears       their pitch circles, a colour for each plane, with their teeth; the arrow
%                     shows how a shaft turns
%     the shafts      black
%     the accessories their envelopes, dashed, with the name; one that faces the front has the
%                     mark ●, one that faces the rear ○
%     the reducer     its outline in grey, with the circle that has to stay free in red
%   h is a struct with the handles housing, gears, shafts, accessories and keep. Where the
%   direction of the engine is not known the arrows show how the shafts turn beside each other,
%   for an engine that turns clockwise seen from behind.

cla(ax);
hold(ax, 'on');
axis(ax, 'equal');
col = [0 0.447 0.741; 0.851 0.325 0.098; 0.294 0.545 0.196];
W = B.W;
grey = [0.72 0.75 0.79];
th = linspace(0, 2 * pi, 121);
ring = @(c, R, varargin) plot(ax, c(1) + R * cos(th), c(2) + R * sin(th), varargin{:});
[~, k] = unique(Y.outline, 'rows');
for c = Y.outline(k, :).'
    ring(c(1:2), c(3) / 2, 'Color', grey, 'LineWidth', 1);
end
% the housing, filled
p = pathOf(gbd.cad.hullOutline(B.housing.circles));
h.housing = patch(ax, p(:, 1), p(:, 2), [0.93 0.95 0.98], 'FaceAlpha', 0.6, 'EdgeColor', [0.35 0.40 0.46], 'LineWidth', 1.4);
h.keep = gobjects(1, 0);
for c = Y.keep(strcmp({Y.keep.side}, B.takeoff.side))
    h.keep(end + 1) = ring(c.xy, c.r, 'Color', [0.706 0.137 0.094], 'LineStyle', ':', 'LineWidth', 1.2);
end
h.accessories = gobjects(1, 0);
for s = W.shafts([W.shafts.acc] > 0)
    a = B.duties(s.acc);
    h.accessories(end + 1) = ring(s.xy, a.D / 2, 'Color', [0.45 0.50 0.56], 'LineStyle', '--');
end
h.gears = gobjects(1, 0);
for g = W.gears
    c = W.shafts(g.shaft);
    R = g.z * g.mn / 2;
    h.gears(end + 1) = ring(c.xy, R, 'Color', col(g.plane, :), 'LineWidth', 1.6);
    text(ax, c.xy(1), c.xy(2) + R, sprintf('%d', g.z), 'Color', col(g.plane, :), 'FontSize', 8, ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'top', 'Clipping', 'on');
end
h.shafts = gobjects(1, 0);
turning = 1 - 2 * (W.sense < 0);
for s = W.shafts
    h.shafts(end + 1) = patch(ax, s.xy(1) + s.d / 2 * cos(th), s.xy(2) + s.d / 2 * sin(th), [0.20 0.24 0.29], 'EdgeColor', 'none');
    arrow(ax, s.xy, max(s.d / 2 + 5, 9), s.rot * turning);
end
mark = {'●', '○'};
for s = W.shafts([W.shafts.acc] > 0)
    a = B.duties(s.acc);
    text(ax, s.xy(1), s.xy(2) - a.D / 2 + 3, sprintf('%s %s', mark{1 + (s.side > 0)}, a.(['name_' lang])), ...
        'FontSize', 8.5, 'FontWeight', 'bold', 'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', ...
        'Color', [0.114 0.153 0.200], 'BackgroundColor', [1 1 1 0.75], 'Margin', 1, 'Clipping', 'on');
end
hold(ax, 'off');
box(ax, 'on');
xlabel(ax, 'x (mm)');
ylabel(ax, 'y (mm)');
all_ = [p; Y.outline(:, 1:2) + Y.outline(:, 3) / 2; Y.outline(:, 1:2) - Y.outline(:, 3) / 2];
for s = W.shafts([W.shafts.acc] > 0)
    R = B.duties(s.acc).D / 2;
    all_ = [all_; s.xy + R; s.xy - R]; %#ok<AGROW>
end
pad = 12;
xlim(ax, [min(all_(:, 1)) - pad, max(all_(:, 1)) + pad]);
ylim(ax, [min(all_(:, 2)) - pad, max(all_(:, 2)) + pad]);
end

function p = pathOf(seg)
% The points of an outline in lines and arcs.
p = zeros(0, 2);
for s = reshape(seg, 1, [])
    if strcmp(s.type, 'line')
        p = [p; s.p]; %#ok<AGROW>
        continue
    end
    a = atan2(s.p(:, 2) - s.c(2), s.p(:, 1) - s.c(1));
    if a(2) <= a(1) + 1e-9
        a(2) = a(2) + 2 * pi;
    end
    t = linspace(a(1), a(2), max(3, ceil((a(2) - a(1)) / 0.08))).';
    p = [p; s.c + norm(s.p(1, :) - s.c) * [cos(t), sin(t)]]; %#ok<AGROW>
end
end

function arrow(ax, c, R, turn)
% Three quarters of a circle about c with a head, counter-clockwise for turn 1.
t = linspace(0.3, 0.3 + 1.4 * pi, 30) * turn;
q = c + R * [cos(t.'), sin(t.')];
plot(ax, q(:, 1), q(:, 2), 'Color', [0.35 0.40 0.46], 'LineWidth', 0.9);
u = q(end, :) - q(end - 1, :);
u = u / norm(u);
v = [-u(2), u(1)];
e = q(end, :) + 1.5 * u;
patch(ax, [e(1), e(1) - 4 * u(1) + 2 * v(1), e(1) - 4 * u(1) - 2 * v(1)], ...
    [e(2), e(2) - 4 * u(2) + 2 * v(2), e(2) - 4 * u(2) - 2 * v(2)], [0.35 0.40 0.46], 'EdgeColor', 'none');
end
