function [h, objs] = gearPatch(ax, c, x0, r, m, z, b, beta, col, tag)
%GEARPATCH An external gear of a 3-D view, with its axis along x.
%   [h, objs] = gearPatch(ax, c, x0, r, m, z, b, beta, col, tag) draws into ax the gear
%   with its centre c = [y z], its faces at x0 and x0 + b, pitch radius r and z teeth of
%   module m, helix angle beta (0 for spur, the sign gives the hand), in the colour col;
%   every object gets the Tag tag. The teeth are the smooth profile
%   r + m tanh(3 sin(z theta)), twisted along the face width by the helix angle. h is
%   its surface; the two faces are patches; objs holds every object of the gear (a
%   column: the surface, then the faces).

th = linspace(0, 2 * pi, max(720, 16 * z));
nx = 2 + 14 * (beta ~= 0);                  % axial sections: a helical twist needs more
x = linspace(x0, x0 + b, nx).';
R = r + m * tanh(3 * sin(z * (th - (x - x0) * tan(beta) / r)));
Y = c(1) + R .* cos(th);
Z = c(2) + R .* sin(th);
opts = lit();
h = surf(ax, repmat(x, 1, numel(th)), Y, Z, 'FaceColor', col, 'EdgeColor', 'none', ...
    'Tag', tag, opts{:});
objs = [h; gobjects(2, 1)];
faces = [1, nx];
for j = 1:2
    objs(1 + j) = patch(ax, x(faces(j)) * ones(size(th)), Y(faces(j), :), Z(faces(j), :), col, ...
        'EdgeColor', 'none', 'Tag', tag, opts{:});
end
end
