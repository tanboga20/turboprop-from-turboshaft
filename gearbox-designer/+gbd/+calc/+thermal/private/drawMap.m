function title = drawMap(ax, lang, M, A)
%DRAWMAP The section through the gearbox, every part in the colour of its temperature.
%   title = drawMap(ax, lang, M, A) draws into the axes ax the parts of M
%   (gbd.calc.thermal.readTables) that have a place, at the first operating point of A
%   (analyse), each above and below its axis. Darker is hotter. The temperature stands on the
%   teeth, on the hottest bearing of each shaft and on the housing, where there is room; on
%   teeth the range the coefficients leave it stands below.
%   Returns the title in lang 'tr' or 'en'. The texts are in data/strings/thermal.csv.

s = A.steady(1);
box = M.place;
drawn = find(all(isfinite(box), 2)).';
layer = struct('case', 1, 'shaft', 2, 'gear', 3, 'ring', 3, 'bearing', 4, 'oil', 5, 'air', 5, 'engine', 5);
[~, order] = sort(cellfun(@(g) layer.(g), M.group(drawn)));
drawn = drawn(order);
hold(ax, 'on');
for k = drawn
    b = box(k, :);
    wide = max(b(5) - b(4), 1);
    for up = [1, -1]
        y = b(1) + sort(up * b(2:3));
        if b(2) == 0
            y = b(1) + [-1 1] * b(3);       % one piece across the axis
            if up < 0
                continue
            end
        end
        patch(ax, b(4) + [0 1 1 0] * wide, y([1 1 2 2]), s.mid(k) * [1 1 1 1], 'EdgeColor', [0.45 0.45 0.45], 'LineWidth', 0.3);
    end
end
% numbers where a reader looks first
teeth = find(strcmp(M.spot, 'teeth') & all(isfinite(box), 2)).';
mark = teeth;
rings = find(strcmp(M.group, 'bearing') & all(isfinite(box), 2)).';
shaft = regexprep(M.part(rings), '^(brg_[a-z]+|planet_rollers\d?).*$', '$1');
for name = unique(shaft, 'stable').'
    of = rings(strcmp(shaft, name{1}));
    [~, k] = max(s.mid(of));
    mark(end + 1) = of(k); %#ok<AGROW>
end
x = [min(box(drawn, 4)), max(box(drawn, 5))];
y = [min(box(drawn, 1) - box(drawn, 3)), max(box(drawn, 1) + box(drawn, 3))];
walls = find(ismember(M.part, {'case_rear', 'case_front'})).';
[~, order] = sort(s.mid(mark), 'descend');
dot = max(1.06 * diff(x) / 700, 1.18 * diff(y) / 280);          % mm per pixel, about
at = zeros(0, 4);
for k = [mark(order), walls]                % the hottest first; one that would cover another is left out
    b = box(k, :);
    [h, side] = deal(b(1) + b(3), 'bottom');
    if any(k == walls)                      % below, clear of the bearings
        [h, side] = deal(b(1) - b(3), 'top');
    end
    number = @(T) gbd.ui.fmt(round(T), lang);
    label = {number(s.mid(k))};
    size = [26 13];                         % of the text, about [pixel]
    if any(k == teeth)
        label = {number(s.mid(k)), [number(s.lo(k)) '–' number(s.hi(k))]};
        size = [44 26];
    end
    here = [(b(4) + b(5)) / 2, h + (1 - 2 * strcmp(side, 'top')) * size(2) / 2 * dot, size * dot];
    if any(abs(at(:, 1) - here(1)) < (at(:, 3) + here(3)) / 2 & abs(at(:, 2) - here(2)) < (at(:, 4) + here(4)) / 2)
        continue
    end
    at(end + 1, :) = here; %#ok<AGROW>
    text(ax, here(1), h, label, 'FontSize', 8, 'FontWeight', 'bold', ...
        'Color', [0.11 0.14 0.18], 'BackgroundColor', 'w', 'Margin', 1, 'HorizontalAlignment', 'center', 'VerticalAlignment', side, 'Interpreter', 'none');
end
hold(ax, 'off');
set(ax, 'DataAspectRatio', [1 1 1], 'XLim', x + [-0.03 0.03] * diff(x), 'YLim', y + [-0.1 0.08] * diff(y));
T = s.mid(drawn);
clim(ax, [floor(min(T) / 5), ceil(max(T) / 5)] * 5 + [0, 5 * (max(T) - min(T) < 1)]);
light = [1 0.96 0.88; 0.99 0.80 0.52; 0.93 0.55 0.27; 0.76 0.28 0.12; 0.42 0.08 0.05];
colormap(ax, interp1(linspace(0, 1, 5), light, linspace(0, 1, 64)));
bar = colorbar(ax);
bar.Label.String = gbd.ui.str('thermal_fig_map_bar', lang);
bar.Label.Interpreter = 'none';
xlabel(ax, gbd.ui.str('thermal_fig_map_x', lang), 'Interpreter', 'none');
ylabel(ax, gbd.ui.str('thermal_fig_map_y', lang), 'Interpreter', 'none');
j = 1 + strcmp(lang, 'en');
title = sprintf(gbd.ui.str('thermal_fig_map_title', lang), s.name{j});
end
