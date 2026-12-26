function title = drawSector(ax, lang, s)
%DRAWSECTOR The drawing of the planet carrier tool: the deformed sector.
%   title = drawSector(ax, lang, s) draws into the axes ax the outside s of the modelled
%   sector (gbd.calc.carrierfea.carrierFea, surface) and its mirror image on the other side
%   of the pin's middle plane, so that the pin is whole, seen from outside through the window
%   of the planet: the displacements enlarged by a round number so that the largest is up to
%   8 % of the sector's size, coloured by the tangential displacement [µm], the undeformed
%   shape as a thin grey shell, and the names of the two plates. It returns its title in lang
%   'tr' or 'en', with the enlargement. Its texts come from data/strings/carrierfea.csv.

big = 0.08 * max(max(s.X, [], 2) - min(s.X, [], 2)) / max(vecnorm(s.U));
digit = 10^floor(log10(big));
big = floor(big / digit) * digit;
% mirrored at y = 0 the tangential displacement stays, the other two change their sign
flip = [1; -1; 1];
tri = s.tri(:, any(abs(reshape(s.X(2, s.tri), 3, [])) > 1e-6 * max(s.X(1, :)), 1));  % without the cut at y = 0
X = [s.X, flip .* s.X];
U = [s.U, -flip .* s.U];
T = [tri, tri + size(s.X, 2)]';
Y = (X + big * U)';
hold(ax, 'on');
patch(ax, 'Faces', T, 'Vertices', X', 'FaceColor', [0.6 0.6 0.6], 'EdgeColor', 'none', 'FaceAlpha', 0.12);
patch(ax, 'Faces', T, 'Vertices', Y, 'FaceVertexCData', [s.ut_um, s.ut_um]', 'FaceColor', 'interp', ...
    'EdgeColor', 'none', 'FaceLighting', 'flat', 'AmbientStrength', 0.75, 'DiffuseStrength', 0.35, ...
    'SpecularStrength', 0, 'BackFaceLighting', 'reverselit');
E = sharpEdges(T, X);
line = @(j) reshape([Y(E(:, 1), j), Y(E(:, 2), j), nan(size(E, 1), 1)]', 1, []);
plot3(ax, line(1), line(2), line(3), '-', 'Color', [0.2 0.2 0.2], 'LineWidth', 0.5);
% the names: A below the near edge, B above the far edge
x = [min(X(1, :)), max(X(1, :))];
z = [min(X(3, :)), max(X(3, :))];
off = 0.07 * x(2);
text(ax, x(2), 0, z(1) - off, gbd.ui.str('carrierfea_fig_plate_a', lang), 'Interpreter', 'none', ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'top');
text(ax, x(1), 0, z(2) + off, gbd.ui.str('carrierfea_fig_plate_b', lang), 'Interpreter', 'none', ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom');
hold(ax, 'off');
axis(ax, 'equal', 'off');
view(ax, [118 28]);
camzoom(ax, 1.4);
camlight(ax, 'headlight');
colormap(ax, parula);
bar = colorbar(ax);
bar.Label.Interpreter = 'none';
bar.Label.String = gbd.ui.str('carrierfea_fig_ut', lang);
title = sprintf(gbd.ui.str('carrierfea_fig_sector_title', lang), gbd.ui.fmt(big, lang));
end

function E = sharpEdges(T, X)
% The edges (Kx2) where two triangles of T meet at more than 35 degrees; the triangles are
% not all wound the same way, so the sign of their normals is left out.
n = cross(X(:, T(:, 2)) - X(:, T(:, 1)), X(:, T(:, 3)) - X(:, T(:, 1)));
n = n ./ vecnorm(n);
E = sort([T(:, [1 2]); T(:, [2 3]); T(:, [3 1])], 2);
of = repmat((1:size(T, 1))', 3, 1);
[E, order] = sortrows(E);
of = of(order);
k = find(all(E(1:end - 1, :) == E(2:end, :), 2));
k = k(abs(sum(n(:, of(k)) .* n(:, of(k + 1)), 1)) < cosd(35));
E = E(k, :);
end
