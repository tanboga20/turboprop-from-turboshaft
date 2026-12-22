function title = drawHousing(ax, lang, m, A, what)
%DRAWHOUSING The drawing of the housing: deformed by the loads, or its first mode.
%   title = drawHousing(ax, lang, m, A, what) draws one half of the housing, cut along the
%   plane of its axes, from the mesh m (gbd.calc.housingfea.solidMesh) into the axes ax, the
%   propeller axis across and the input axis above it, for what
%     'load'   the half with the larger stress that can be read, with the displacements A.U,
%              coloured by the von Mises stress A.stress [MPa]; the scale ends at that
%              stress, A.sigma
%     'mode'   the first natural mode A.shape, coloured by its displacement (largest = 1)
%   The displacements are enlarged by a round number, given in the title. Returns the title
%   in lang 'tr' or 'en'; the texts come from data/strings/housingfea.csv.

side = 1;
key = 'housingfea_fig_mode';
if strcmp(what, 'load')
    key = 'housingfea_fig_load';
    side = A.worst;
    U = A.U{side};
    color = A.stress{side};
else
    U = A.shape;
end
n = m.n_corner;
U = reshape(double(U), [], 3).';
U = U(:, 1:n);
if strcmp(what, 'mode')
    color = vecnorm(U).' / max(vecnorm(U));
end
X = m.X(:, 1:n);
big = 1;
if any(U(:))
    big = 0.05 * max(max(X, [], 2) - min(X, [], 2)) / max(vecnorm(U));
    digit = 10^floor(log10(big));
    big = floor(big / digit) * digit;
end
V = (X + big * U).';
V(:, 1) = V(:, 1) * (3 - 2 * side);              % the other half is the mirror image
hold(ax, 'on');
% z, the axis of the propeller, is drawn across, y upwards, the cut towards the viewer
patch(ax, 'Faces', [m.F(1:3, :), m.cut(1:3, :)].', 'Vertices', V(:, [3 1 2]), 'FaceVertexCData', color, ...
    'FaceColor', 'interp', 'EdgeColor', 'none', 'FaceLighting', 'flat', 'AmbientStrength', 0.75, ...
    'DiffuseStrength', 0.35, 'SpecularStrength', 0, 'BackFaceLighting', 'reverselit');
hold(ax, 'off');
axis(ax, 'equal', 'off');
view(ax, [90 - (3 - 2 * side) * 125, 18]);
camlight(ax, 'headlight');
colormap(ax, parula);
bar = colorbar(ax);
bar.Label.Interpreter = 'none';
bar.Label.String = gbd.ui.str([key '_scale'], lang);
if strcmp(what, 'load')
    if A.sigma > 0
        clim(ax, [0 A.sigma]);
    end
    title = sprintf(gbd.ui.str([key '_title'], lang), gbd.ui.fmt(big, lang));
else
    title = sprintf(gbd.ui.str([key '_title'], lang), gbd.ui.fmt(A.f(1), lang, 'Significant', 3));
end
end
