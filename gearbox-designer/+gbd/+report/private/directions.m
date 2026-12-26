function phi = directions(part, turned)
%DIRECTIONS The directions [rad] of the upper and the lower half of a section.
%   One runs through an off-axis hole or seat, the other opposite; that of a carrier through a
%   post. turned: the part is the same all round.

phi = [pi / 2, -pi / 2];
if turned
    return
end
c = reshape([part.surfaces.center], 2, []).';
for f = reshape(part.features, 1, [])
    if isfield(f.args, 'circles') && ~isempty(f.args.circles) && ~strcmp(f.name, 'FlangeHoles')
        c = [c; f.args.circles(:, 1:2)]; %#ok<AGROW>
    end
end
c = c(hypot(c(:, 1), c(:, 2)) > 1e-6, :);
if isempty(c)
    return
end
phi(1) = atan2(c(1, 2), c(1, 1));
post = part.features(strcmp({part.features.name}, 'Post'));
if ~isempty(post)
    p = cat(1, post.args.outline.p);
    phi(2) = atan2(mean(p(:, 2)), mean(p(:, 1)));
elseif sin(phi(1)) < 0
    phi = [phi(1) + pi, phi(1)];
else
    phi(2) = phi(1) + pi;
end
end
