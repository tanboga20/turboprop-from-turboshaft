function title = drawZone(ax, lang, characteristic, zone, t, E, offset)
%DRAWZONE The second drawing of the geometric tolerance calculator: the tolerance zone.
%   title = drawZone(ax, lang, characteristic, zone, t, E, offset) draws into the axes ax
%   the zone of the tolerance t [mm] (dashed), that of the allowed deviation E.allowed
%   with the bonus (filled) and the measured deviation E.deviation in them
%   (gbd.calc.gdt.evaluate); returns its title in lang 'tr' or 'en'. A 'dia' zone is a
%   circle with the measured axis at offset [x y] (half the deviation to the right when
%   it is []); circularity, cylindricity and the run-outs are a ring with the outline of
%   the part; any other 'width' zone is a band. The zone and the deviation are to scale
%   with each other, the part is not. Its texts come from data/strings/gdt.csv.

fill0 = [0.80 0.89 0.98];
edge = [0.15 0.42 0.72];
ink = [0.10 0.50 0.25];
if ~E.ok
    ink = [0.78 0.15 0.12];
end
dev = E.deviation;
big = max([E.allowed, t, dev, 1e-6]);
a = linspace(0, 2 * pi, 361);
hold(ax, 'on');
if strcmp(zone, 'dia')
    zoneH = fill(ax, E.allowed / 2 * cos(a), E.allowed / 2 * sin(a), fill0, 'EdgeColor', edge);
    frameH = plot(ax, t / 2 * cos(a), t / 2 * sin(a), '--', 'Color', edge, 'LineWidth', 1.2);
    r = 0.62 * big;
    plot(ax, [-r, r], [0, 0], 'k-.', [0, 0], [-r, r], 'k-.', 'LineWidth', 0.5);
    if isempty(offset)
        offset = [dev / 2, 0];
    end
    plot(ax, [0, offset(1)], [0, offset(2)], '-', 'Color', ink, 'LineWidth', 1.2);
    devH = plot(ax, offset(1), offset(2), 'o', 'Color', ink, 'MarkerFaceColor', ink, 'MarkerSize', 7);
    axis(ax, 'equal');
    xlim(ax, [-1.1, 1.1] * r);
    ylim(ax, [-1.1, 1.1] * r);
elseif any(strcmp(characteristic, {'circularity', 'cylindricity', 'circular_runout', 'total_runout'}))
    inner = 2.2 * big;                  % the radius of the part, not to scale
    zoneH = fill(ax, (inner + E.allowed) * cos(a), (inner + E.allowed) * sin(a), fill0, 'EdgeColor', edge);
    fill(ax, inner * cos(a), inner * sin(a), 'w', 'EdgeColor', edge);
    frameH = plot(ax, (inner + t) * cos(a), (inner + t) * sin(a), '--', 'Color', edge, 'LineWidth', 1.2);
    lobes = 3;
    if endsWith(characteristic, 'runout')
        lobes = 1;                      % a section off the datum axis
        plot(ax, 0, 0, 'k+', 'MarkerSize', 12);
    end
    r = inner + dev / 2 * (1 + cos(lobes * a));
    devH = plot(ax, r .* cos(a), r .* sin(a), '-', 'Color', ink, 'LineWidth', 1.8);
    axis(ax, 'equal');
    xlim(ax, [-1.05, 1.05] * (inner + big));
    ylim(ax, [-1.05, 1.05] * (inner + big));
else
    x = linspace(0, 1, 201);
    base = zeros(size(x));
    if startsWith(characteristic, 'profile')
        base = 1.6 * big * sin(pi * x);
    end
    zoneH = fill(ax, [x, fliplr(x)], [base + E.allowed / 2, fliplr(base - E.allowed / 2)], fill0, 'EdgeColor', edge);
    frameH = plot(ax, x, base + t / 2, '--', x, base - t / 2, '--', 'Color', edge, 'LineWidth', 1.2);
    switch characteristic
        case {'parallelism', 'perpendicularity', 'angularity'}
            shape = 2 * x - 1;          % tilted against the datum
        case {'position', 'symmetry'}
            shape = ones(size(x));      % beside its place
            if ~isempty(offset) && offset(1) < 0
                shape = -shape;
            end
        otherwise
            shape = cos(3 * pi * x);    % a wave
    end
    plot(ax, x, base, 'k-.', 'LineWidth', 0.5);
    devH = plot(ax, x, base + dev / 2 * shape, '-', 'Color', ink, 'LineWidth', 1.8);
    xlim(ax, [-0.02, 1.02]);
    ylim(ax, [-0.75 * big, max(base) + 0.75 * big]);
end
hold(ax, 'off');
ax.XTick = [];
ax.YTick = [];
box(ax, 'on');
say = @(key, v) sprintf(gbd.ui.str(key, lang), gbd.ui.fmt(v, lang));
legend(ax, [frameH(1), zoneH, devH], {say('gdt_fig_t', t), say('gdt_fig_eff', E.allowed), ...
    say('gdt_fig_dev', dev)}, 'Location', 'eastoutside', 'Interpreter', 'none', 'AutoUpdate', 'off');
xlabel(ax, gbd.ui.str('gdt_fig_scale', lang), 'Interpreter', 'none');
title = gbd.ui.str('gdt_fig_zone', lang);
end
