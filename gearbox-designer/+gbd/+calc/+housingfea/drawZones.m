function drawZones(ax, H)
%DRAWZONES The housing cut open along its axes, each zone in its colour and with its number.
%   gbd.calc.housingfea.drawZones(ax, H): H of gbd.calc.housingfea.designHousing. The propeller axis runs across, the
%   propeller is on the right. The numbers are those of gbd.calc.housingfea.zoneNames, the colours those of
%   gbd.calc.housingfea.zoneColors.

s = gbd.calc.housingfea.sectionOf(H);
cla(ax);
hold(ax, 'on');
for z = unique(s.zone).'
    b = s.box(s.zone == z, :);
    n = size(b, 1);
    V = [b(:, [1 3]); b(:, [2 3]); b(:, [2 4]); b(:, [1 4])];
    patch(ax, 'Faces', (1:n).' + (0:3) * n, 'Vertices', V, 'FaceColor', gbd.calc.housingfea.zoneColors(z), 'EdgeColor', 'none');
end
b = round(s.box, 3);
[x, y] = boundary(union(arrayfun(@(k) polyshape(b(k, [1 2 2 1]), b(k, [3 3 4 4])), find(b(:, 2) > b(:, 1) & b(:, 4) > b(:, 3)))));
plot(ax, x, y, 'Color', [0.2 0.2 0.2], 'LineWidth', 0.75);
at = places(s, unique(s.zone).');
for k = 1:size(at, 1)
    text(ax, at(k, 1), at(k, 2), sprintf('%d', at(k, 3)), 'FontSize', 10, 'FontWeight', 'bold', ...
        'HorizontalAlignment', 'center', 'BackgroundColor', 'w', 'Margin', 1, 'EdgeColor', [0.4 0.4 0.4]);
end
plot(ax, [min(s.box(:, 1)), max(s.box(:, 2))] + [-15 15], [0 0], '-.', 'Color', [0.35 0.35 0.35], 'LineWidth', 0.5);
hold(ax, 'off');
axis(ax, 'equal', 'off');
xlim(ax, [min(s.box(:, 1)), max(s.box(:, 2))] + [-20 20]);
ylim(ax, [min(s.box(:, 3)), max(s.box(:, 4))] + [-10 10]);
end

function at = places(s, zones)
% Where the numbers of the zones stand, rows [x y zone]: in the middle of a large box of the zone, away from the
% numbers that stand already. The zones with the fewest boxes choose first.
at = zeros(0, 3);
[~, order] = sort(arrayfun(@(z) nnz(s.zone == z), zones));
room = 0.1 * max(max(s.box(:, 2)) - min(s.box(:, 1)), max(s.box(:, 4)) - min(s.box(:, 3)));
for z = zones(order)
    b = s.box(s.zone == z, :);
    [~, k] = sort((b(:, 2) - b(:, 1)) .* (b(:, 4) - b(:, 3)) .* (1 + 0.2 * (b(:, 4) > 0)), 'descend');
    c = [mean(b(k, 1:2), 2), mean(b(k, 3:4), 2)];
    free = inf(size(c, 1), 1);
    for j = 1:size(at, 1)
        free = min(free, hypot(c(:, 1) - at(j, 1), c(:, 2) - at(j, 2)));
    end
    [~, k] = max(min(free, room));                   % the largest box with room enough, or the one with the most
    at(end + 1, :) = [c(k, :), z]; %#ok<AGROW>
end
end
