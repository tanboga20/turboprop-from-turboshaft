function [h, objs] = cylinderX(ax, c, x0, x1, r, col, alpha, tag)
%CYLINDERX A closed cylinder of a 3-D view, with its axis along x.
%   [h, objs] = cylinderX(ax, c, x0, x1, r, col, alpha, tag) draws into ax the cylinder
%   with its centre c = [y z], from x0 to x1 and radius r, in the colour col with the
%   face alpha alpha; every object gets the Tag tag. h is its surface; the two ends are
%   patches; objs holds every object of the cylinder (a column: the surface, then the
%   ends).

th = linspace(0, 2 * pi, 73);
Y = c(1) + r * cos(th);
Z = c(2) + r * sin(th);
opts = [{'EdgeColor', 'none', 'FaceAlpha', alpha, 'Tag', tag}, lit()];
h = surf(ax, [x0; x1] * ones(size(th)), [Y; Y], [Z; Z], 'FaceColor', col, opts{:});
objs = [h; gobjects(2, 1)];
ends = [x0, x1];
for j = 1:2
    objs(1 + j) = patch(ax, ends(j) * ones(size(th)), Y, Z, col, opts{:});
end
end
