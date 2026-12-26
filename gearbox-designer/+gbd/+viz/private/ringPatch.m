function [h, objs] = ringPatch(ax, x0, r, m, z, b, rOut, col, tag)
%RINGPATCH A transparent internal gear of a 3-D view, on the x axis.
%   [h, objs] = ringPatch(ax, x0, r, m, z, b, rOut, col, tag) draws into ax the ring
%   with pitch radius r and z teeth of module m, face width b from x0 and outer radius
%   rOut, in the colour col and transparent; every object gets the Tag tag. h is its
%   outer surface; the inner (toothed) surface and the two faces are drawn too; objs
%   holds every object of the ring (a column: the outer and inner surfaces, then the
%   faces).

th = linspace(0, 2 * pi, max(720, 16 * z));
rIn = r - m * tanh(3 * sin(z * th));
X = [x0; x0 + b] * ones(size(th));
alpha = 0.22;
opts = [{'EdgeColor', 'none', 'FaceAlpha', alpha, 'Tag', tag}, lit()];
h = surf(ax, X, [1; 1] * (rOut * cos(th)), [1; 1] * (rOut * sin(th)), 'FaceColor', col, opts{:});
objs = [h; surf(ax, X, [1; 1] * (rIn .* cos(th)), [1; 1] * (rIn .* sin(th)), 'FaceColor', col, ...
    opts{:}); gobjects(2, 1)];
faces = [x0, x0 + b];
for j = 1:2
    objs(2 + j) = patch(ax, faces(j) * ones(1, 2 * numel(th)), [rOut * cos(th), fliplr(rIn .* cos(th))], ...
        [rOut * sin(th), fliplr(rIn .* sin(th))], col, opts{:});
end
end
