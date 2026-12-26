function title = drawBlade(ax, lang, s)
%DRAWBLADE The blade from the front and its sections, all to one scale.
%   title = drawBlade(ax, lang, s) draws into the axes ax the blade s.P.B of
%   gbd.calc.blade.solve laid flat, with its round shank from s.P.body.root, and under it five
%   sections at the angle they have in cruise, each below its radius. The centroid of every
%   section lies on the axis of the blade. Returns the title in lang 'tr' or 'en'. The texts are
%   in data/strings/blade.csv.

say = @(key) gbd.ui.str(['blade_fig_' key], lang);
[B, G] = deal(s.P.B, s.P.body);
mm = @(x) 1000 * x;
n = numel(B.r);
xc = zeros(n, 1);
for k = 1:n
    [~, ~, g] = gbd.blade.outline(B.family, B.tc(k), B.cld(k));
    xc(k) = g.xc;
end
blue = [0.129 0.400 0.674];
hold(ax, 'on');
front = mm(xc .* B.c);
back = mm((xc - 1) .* B.c);
patch(ax, mm([G.root G.root B.r(1) B.r(1)]), mm(G.shank) / 2 * [-1 1 1 -1], [0.75 0.75 0.75], 'EdgeColor', [0.3 0.3 0.3]);
patch(ax, mm([B.r(:); flipud(B.r(:))]), [front; flipud(back)], [0.80 0.87 0.94], 'EdgeColor', blue, 'LineWidth', 1.4);
plot(ax, mm([0, B.D / 2]), [0 0], '-.', 'Color', [0.4 0.4 0.4]);
turn = s.P.R(strcmp({s.points.id}, 'cruise')).turn;
low = min(back) - 1.1 * mm(max(B.c));
for x = [0.2 0.4 0.6 0.8 0.95]
    [~, k] = min(abs(B.r / (B.D / 2) - x));
    [u, w, g] = gbd.blade.outline(B.family, B.tc(k), B.cld(k));
    c = mm(B.c(k));
    b = (B.beta(k) + turn) * pi / 180;
    [u, w] = deal((u(:) - g.xc) * c, (w(:) - g.yc) * c);
    patch(ax, mm(B.r(k)) - u * cos(b) - w * sin(b), low + w * cos(b) - u * sin(b), [0.80 0.87 0.94], ...
        'EdgeColor', blue, 'LineWidth', 1.1);
    plot(ax, mm(B.r(k)) * [1 1], [low + 0.55 * mm(max(B.c)), back(k)], ':', 'Color', [0.5 0.5 0.5]);
    text(ax, mm(B.r(k)), low - 0.62 * mm(max(B.c)), [gbd.ui.fmt(B.beta(k) + turn, lang, 'Significant', 3) '°'], ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'top', 'FontSize', 9, 'Interpreter', 'none');
end
hold(ax, 'off');
axis(ax, 'equal');
set(ax, 'XLim', mm([0, 1.02 * B.D / 2]), 'YLim', [low - 1.1 * mm(max(B.c)), max(front) + 0.25 * mm(max(B.c))]);
grid(ax, 'on');
xlabel(ax, say('blade_x'), 'Interpreter', 'none');
ylabel(ax, 'mm', 'Interpreter', 'none');
title = say('blade_title');
end
