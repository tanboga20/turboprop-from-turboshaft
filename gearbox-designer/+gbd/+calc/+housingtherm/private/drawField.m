function title = drawField(ax, lang, A)
%DRAWFIELD One half of the warm housing, in the colour of its temperature and enlarged in its growth.
%   title = drawField(ax, lang, A) draws the solution A of gbd.calc.housingtherm.warmHousing into
%   the axes ax: the half housing cut along the plane of its axes, darker where it is hotter,
%   with its even growth taken off, so that only the bending of the walls is seen, enlarged by
%   a round number given in the title. Returns the title in lang 'tr' or 'en'. The texts are in
%   data/strings/housingtherm.csv.

m = A.mesh;
n = m.n_corner;
X = m.X(:, 1:n);
U = reshape(A.u, [], 3).';
U = U(:, 1:n);
c = mean(X, 2);
d = X - c;
v = U - mean(U, 2);
v = v - d * (sum(d(:) .* v(:)) / sum(d(:).^2));         % less the even growth
big = 1;
if any(v(:))
    big = 0.04 * max(max(X, [], 2) - min(X, [], 2)) / max(vecnorm(v));
    digit = 10^floor(log10(big));
    big = floor(big / digit) * digit;
end
V = (X + big * v).';
patch(ax, 'Faces', [m.F(1:3, :), m.cut(1:3, :)].', 'Vertices', V(:, [3 1 2]), 'FaceVertexCData', A.T(1:n), ...
    'FaceColor', 'interp', 'EdgeColor', 'none', 'FaceLighting', 'flat', 'AmbientStrength', 0.8, 'DiffuseStrength', 0.3, ...
    'SpecularStrength', 0, 'BackFaceLighting', 'reverselit');
axis(ax, 'equal', 'off');
view(ax, [-35, 18]);
% MATLAB leaves room to turn the drawing; it stands still here, so the housing may fill it
s = max(V) - min(V);
s = s([3 1 2]);                                         % along the axes of the drawing
[turn, tilt] = deal(sind(35), sind(18));
high = s(3) * cosd(18) + tilt * (s(1) * turn + s(2) * cosd(35));
wide = s(1) * cosd(35) + s(2) * turn;
s = norm(s);
camzoom(ax, min(1.6, max(1, 1.1 * s / max(high, wide / 1.4))));
camlight(ax, 'headlight');
light = [1 0.96 0.88; 0.99 0.80 0.52; 0.93 0.55 0.27; 0.76 0.28 0.12; 0.42 0.08 0.05];
colormap(ax, interp1(linspace(0, 1, 5), light, linspace(0, 1, 64)));
bar = colorbar(ax, 'Location', 'east', 'AxisLocation', 'in');      % inside, where the page cannot cut its label
bar.Label.Interpreter = 'none';
bar.Label.String = gbd.ui.str('housingtherm_fig_field_bar', lang);
title = sprintf(gbd.ui.str('housingtherm_fig_field_title', lang), gbd.ui.fmt(big, lang));
end
