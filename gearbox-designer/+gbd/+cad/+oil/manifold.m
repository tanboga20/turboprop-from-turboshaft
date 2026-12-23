function p = manifold(M)
%MANIFOLD The block that spreads the oil over the tubes, with its galleries and holes.
%   p = gbd.cad.oil.manifold(M), a part of gbd.cad.newPart with its one instance in place, for
%   the manifold M of gbd.cad.oil.system. Lengths in mm.
%
%   Frame of the part: Z runs along the housing with z = 0 the rear face, X points away from
%   the housing, x = y = 0 is the axis of the main gallery. A bar of the width W across and
%   the height H:
%     Main     the main gallery d_main from the front face to one wall short of the rear one;
%              its open end is closed by a plug (not modelled)
%     Raw      the second gallery beside it, for the oil from the pump: from the rear face to
%              the outlet to the cooler. A plug under the filter parts it in two
%     Out_k    the outlet to a tube, from a side face to the axis of the main gallery
%     Top_k    the holes of the filter, the valves and the cooler, from the outer face to the
%              axis of the gallery they belong to
%   Volume in closed form but for one integral: a hole that ends on the axis of a gallery
%   takes away pi/4 d² h less what lies in the gallery already (private/saddle).
%   Error gbd:cad:oil:manifold for a hole wider than its gallery.

w = gbd.cad.rule('housing_wall');
L = M.z1 - M.z0;
dm = M.d_main;
if any([M.outlets(:, 3); M.tops(:, 2)] > dm + 1e-9)
    error('gbd:cad:oil:manifold', 'A hole of the manifold is wider than its gallery of %.4g mm.', dm);
end
p = oilPart('oil_manifold', 'block', 'al6061', 'cad_part_oil_manifold');
xy = [M.inner, -M.W / 2; M.outer, -M.W / 2; M.outer, M.W / 2; M.inner, M.W / 2];
rawL = M.raw_end - M.z0 + dm / 2;
feats = {'Body', 'Pad', struct('outline', turned(xy), 'circles', [], 'z0', 0, 'z1', L)
    'Main', 'Pocket', struct('outline', [], 'circles', [0 0 dm], 'z0', w, 'z1', L)
    'Raw', 'Pocket', struct('outline', [], 'circles', [M.raw 0 dm], 'z0', 0, 'z1', rawL)};
V = M.W * M.H * L - pi / 4 * dm^2 * (L - w + rawL);
faces = {'main', 'oil_gallery', dm, w, L, [0 0]; 'raw', 'oil_gallery', dm, 0, rawL, [M.raw 0]; ...
    'mount', 'flange_face', NaN, 0, L, [M.inner 0]};
for k = 1:size(M.outlets, 1)
    [z, side, d] = deal(M.outlets(k, 1) - M.z0, M.outlets(k, 2), M.outlets(k, 3));
    feats(end + 1, :) = {sprintf('Out_%d', k), 'Drill', struct('from', [0, side * M.W / 2, z], 'to', [0 0 z], 'd', d)}; %#ok<AGROW>
    faces(end + 1, :) = {sprintf('out_%d', k), 'oil_port', d, z, z, [0, side * M.W / 2]}; %#ok<AGROW>
    V = V - pi / 4 * d^2 * M.W / 2 + saddle(d / 2, dm / 2);
end
for k = 1:size(M.tops, 1)
    [z, d] = deal(M.tops(k, 1) - M.z0, M.tops(k, 2));
    x = M.raw * M.tops(k, 3);
    feats(end + 1, :) = {sprintf('Top_%d', k), 'Drill', struct('from', [M.outer, 0, z], 'to', [x 0 z], 'd', d)}; %#ok<AGROW>
    faces(end + 1, :) = {sprintf('top_%d', k), 'oil_port', d, z, z, [M.outer 0]}; %#ok<AGROW>
    V = V - pi / 4 * d^2 * (M.outer - x) + saddle(d / 2, dm / 2);
end
p = made(p, {'length', L, 'mm', 'layout'; 'width', M.W, 'mm', 'rule:manifold_width'; 'height', M.H, 'mm', ...
    'rule:housing_wall'; 'd_main', dm, 'mm', 'calc:gbd.cad.oil.routes'; 'n_outlets', size(M.outlets, 1), '–', ...
    'layout'}, faces, feats, V);
p.instances = struct('name', 'oil_manifold.1', 'R', frameOf([0 0 1], [M.n, 0]), 't', [M.at(1:2), M.z0], ...
    'explode', [0 0 0], 'phase', 0);
end
