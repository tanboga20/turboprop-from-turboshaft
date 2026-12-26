function title = drawLayout(ax, lang, zs, zp, zr, N, m, gap)
%DRAWLAYOUT The drawing of the planetary stage calculator: the layout of the stage.
%   title = drawLayout(ax, lang, zs, zp, zr, N, m, gap) draws into the axes ax the sun,
%   the N planets and the ring of module m [mm] in the transverse plane: each
%   reference circle solid, each tip circle dashed (the ring's inside its reference
%   circle, d_r − 2m), the planets evenly spaced at the centre distance m (z_s + z_p)/2
%   from the top, and the clearance gap [mm] between the tip circles of the first two
%   planets as a line with its value. It returns its title in lang 'tr' or 'en'. Its
%   texts come from data/strings/planetary.csv.

colours = [0.00 0.45 0.74; 0.85 0.33 0.10; 0.47 0.67 0.19];
th = linspace(0, 2 * pi, 361);
a = m * (zs + zp) / 2;
hold(ax, 'on');
h = gobjects(1, 3);
h(1) = circle(ax, [0, 0], zs * m, '-', colours(1, :), th);
circle(ax, [0, 0], (zs + 2) * m, '--', colours(1, :), th);
centres = zeros(N, 2);
for k = 1:N
    phi = pi / 2 + 2 * pi * (k - 1) / N;
    centres(k, :) = a * [cos(phi), sin(phi)];
    h(2) = circle(ax, centres(k, :), zp * m, '-', colours(2, :), th);
    circle(ax, centres(k, :), (zp + 2) * m, '--', colours(2, :), th);
end
h(3) = circle(ax, [0, 0], zr * m, '-', colours(3, :), th);
circle(ax, [0, 0], (zr - 2) * m, '--', colours(3, :), th);

% the clearance between the tip circles of planets 1 and 2, on the line of their centres
u = centres(2, :) - centres(1, :);
u = u / norm(u);
tip = (zp + 2) * m / 2;
ends = [centres(1, :) + tip * u; centres(2, :) - tip * u];
plot(ax, ends(:, 1), ends(:, 2), 'k-', 'LineWidth', 1.5);
middle = mean(ends, 1);
text(ax, middle(1), middle(2), ['  ' sprintf(gbd.ui.str('planetary_fig_gap', lang), gbd.ui.fmt(gap, lang))], ...
    'Interpreter', 'none', 'VerticalAlignment', 'bottom');
hold(ax, 'off');
axis(ax, 'equal');
legend(ax, h, {gbd.ui.str('planetary_fig_sun', lang), gbd.ui.str('planetary_fig_planet', lang), ...
    gbd.ui.str('planetary_fig_ring', lang)}, 'Location', 'northeastoutside');
xlabel(ax, gbd.ui.str('planetary_fig_xlabel', lang), 'Interpreter', 'none');
title = gbd.ui.str('planetary_fig_title', lang);
end

function h = circle(ax, centre, d, style, colour, th)
% A circle of diameter d about centre.
h = plot(ax, centre(1) + d / 2 * cos(th), centre(2) + d / 2 * sin(th), style, 'Color', colour, ...
    'LineWidth', 1);
end
