function title = drawCampbell(ax, lang, f, x, p, near)
%DRAWCAMPBELL The Campbell diagram: natural frequencies and excitations against the speed.
%   title = drawCampbell(ax, lang, f, x, p, near) draws into the axes ax, over the speed of
%   the turbine from 0 to 110 %: the natural frequencies f [Hz] as level lines, those
%   marked in near red; the excitations x (excitations) as lines through zero; the steady
%   speed range p(1) to p(2) [%] as a grey band, and in it, for every excitation, the box of
%   frequencies nearer than p(3) [%] to its band. Modes above the highest box are not
%   drawn. Returns the title in lang 'tr' or 'en'. The texts are in data/strings/torsion.csv.

BLUE = [0.129 0.400 0.674];
RED = [0.706 0.137 0.094];
INK = [0.27 0.32 0.38];
colors = struct('propeller', [0.850 0.450 0], 'turbine', [0 0.550 0.400]);
top = 1.12 * max([x.hi]) * (1 + p(3) / 100);
say = @(key) gbd.ui.str(['torsion_fig_' key], lang);
hold(ax, 'on');
band = patch(ax, p([1 2 2 1]), [0 0 top top], [0.55 0.60 0.67], 'FaceAlpha', 0.16, 'EdgeColor', 'none');
h = gobjects(1, 0);
shown = {};
for from = {'propeller', 'turbine'}
    for e = x(strcmp({x.from}, from{1}))
        col = colors.(from{1});
        patch(ax, p([1 2 2 1]), [e.lo e.lo e.hi e.hi] .* (1 + [-1 -1 1 1] * p(3) / 100), col, ...
            'FaceAlpha', 0.28, 'EdgeColor', 'none');
        line = plot(ax, [0 110], [0 1.1 * e.f], '-', 'Color', col, 'LineWidth', 1.4);
        text(ax, 111, 1.1 * e.f, e.short{1 + strcmp(lang, 'en')}, 'Color', INK, 'FontSize', 9, ...
            'VerticalAlignment', 'middle', 'Interpreter', 'none', 'Clipping', 'on');
    end
    h(end + 1) = line; %#ok<AGROW>
    shown{end + 1} = say(from{1}); %#ok<AGROW>
end
last = -Inf;
for k = find(f(:)' < top)
    col = BLUE;
    if near(k)
        col = RED;
    end
    plot(ax, [0 110], f([k k]), '--', 'Color', col, 'LineWidth', 1.6);
    place = max(f(k), last + 0.045 * top);          % names of close modes one above the other
    text(ax, 1, place, sprintf('%d: %s Hz', k, gbd.ui.fmt(f(k), lang, 'Significant', 3)), 'Color', INK, ...
        'FontSize', 9, 'VerticalAlignment', 'bottom', 'Interpreter', 'none');
    last = place;
end
if any(near)
    h = [plot(ax, NaN, NaN, '--', 'Color', RED, 'LineWidth', 1.6), h];
    shown = [{say('mode_near')}, shown];
end
h = [plot(ax, NaN, NaN, '--', 'Color', BLUE, 'LineWidth', 1.6), h];
shown = [{say('mode')}, shown];
hold(ax, 'off');
xlim(ax, [0 130]);
ylim(ax, [0 top]);
xticks(ax, 0:20:100);
xlabel(ax, say('speed'));
ylabel(ax, say('frequency'));
grid(ax, 'on');
legend(ax, [h, band], [shown, {say('range')}], 'Location', 'southoutside', 'Orientation', 'horizontal', ...
    'NumColumns', 3);
title = say('campbell_title');
end
