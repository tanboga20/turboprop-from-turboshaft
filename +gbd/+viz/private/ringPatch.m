function h = ringPatch(ax, x0, r, m, z, b, rOut, col, tag)
%RINGPATCH A transparent internal gear of a 3-D view, on the x axis.
%   h = ringPatch(ax, x0, r, m, z, b, rOut, col, tag) draws into ax the ring with pitch
%   radius r and z teeth of module m, face width b from x0 and outer radius rOut, in the
%   colour col and transparent; every object gets the Tag tag. h is its outer surface;
%   the inner (toothed) surface and the two faces are drawn too.

th = linspace(0, 2 * pi, max(720, 16 * z));
rIn = r - m * tanh(3 * sin(z * th));
X = [x0; x0 + b] * ones(size(th));
alpha = 0.22;
opts = [{'EdgeColor', 'none', 'FaceAlpha', alpha, 'Tag', tag}, lit()];
h = surf(ax, X, [1; 1] * (rOut * cos(th)), [1; 1] * (rOut * sin(th)), 'FaceColor', col, opts{:});
surf(ax, X, [1; 1] * (rIn .* cos(th)), [1; 1] * (rIn .* sin(th)), 'FaceColor', col, opts{:});
for xx = [x0, x0 + b]
    patch(ax, xx * ones(1, 2 * numel(th)), [rOut * cos(th), fliplr(rIn .* cos(th))], ...
        [rOut * sin(th), fliplr(rIn .* sin(th))], col, opts{:});
end
end
