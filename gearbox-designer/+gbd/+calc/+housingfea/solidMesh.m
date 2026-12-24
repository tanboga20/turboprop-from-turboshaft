function m = solidMesh(parts, h, thin, n_wall, n_arc)
%SOLIDMESH Quadratic tetrahedra of the half x >= 0 of cast parts, layer by layer.
%   m = gbd.calc.housingfea.solidMesh(parts, h) meshes the solids that the features of
%   parts, a struct array of gbd.cad.newPart parts in one frame, build together: pads and
%   pockets along z, bounded by outlines (gbd.cad.hullOutline) and circles [x y d]. All
%   curves of all features are laid into one triangulation of the section
%   (gbd.calc.housingfea.sectionMesh, side h [mm]); between two neighbouring z of the
%   features it is repeated in layers no thicker than h, the cells without material left
%   out, and each prism is cut into three tetrahedra. A wall thinner than h has one element
%   through its thickness. m = solidMesh(parts, h, thin) names the thinnest wall [mm], within
%   a quarter of which curves and planes that nearly meet are made one (default h);
%   m = solidMesh(parts, h, thin, n_wall) puts at least n_wall layers between two z of the
%   features, m = solidMesh(parts, h, thin, n_wall, n_arc) at least n_arc sides on a quarter of a
%   circle (default 3). m has the fields
%     X       3xK nodes [mm], the corners first; n_corner of them
%     E       10xM elements: the corners, then the middles of the edges 1-2, 2-3, 1-3, 1-4,
%             2-4, 3-4
%     F       6xL faces of the surface: three corners, seen from outside anticlockwise, and
%             the middles of the edges 1-2, 2-3, 3-1
%     cut     the faces on the cut x = 0, which is no surface, alike
%     volume  of the whole solid, both halves [mm³]
%     merged  how far a plane of the features may have moved [mm]. Where planes are made one,
%             that of an outline (shell, wall, flange) stays and that of a circle (the boss
%             and the bore of a seat) moves: walls keep their thickness, the ends their place
%     moved   how far a line of the section may have moved [mm], where it gave way to another one
%   A gusset (gbd.cad.part.gussetAt) becomes steps along z no longer than h, each as high as
%   the gusset is at its middle.
%   The features 'FlangeHoles' and 'DowelHoles' (the bolts and dowels of the joint) are left
%   out: the joint is taken as one piece. So are the straight edges of the pads under two rings
%   that lie close (PadFlat). Error gbd:calc:housingfea:section when the section cannot be meshed,
%   gbd:calc:housingfea:loose when the solid is in more than one piece.

if nargin < 3 || isempty(thin)
    thin = h;
end
if nargin < 4
    n_wall = 1;
end
if nargin < 5
    n_arc = 3;
end

% ---- the curves, those of the pockets first: seats keep their place where curves meet
curves = {};
keys = {};
rank = zeros(1, 0);
feats = cell(1, numel(parts));
z = zeros(1, 0);
main = false(1, 0);                                      % the planes of the outlines
for i = 1:numel(parts)
    F = parts(i).features(~ismember(regexprep({parts(i).features.name}, '_\d+$', ''), {'FlangeHoles', 'DowelHoles', 'PadFlat'}));
    list = struct('pad', {}, 'curves', {}, 'z', {});
    for f = stepped(reshape(F, 1, []), h)
        a = f.args;
        own = {};
        if ~isempty(a.outline)
            own = {a.outline};
        end
        for q = a.circles.'
            own{end + 1} = gbd.cad.hullOutline(q.'); %#ok<AGROW>
        end
        at = zeros(1, numel(own));
        for k = 1:numel(own)
            key = sprintf('%.4f ', own{k}.p, own{k}.c);
            j = find(strcmp(keys, key), 1);
            if isempty(j)
                curves{end + 1} = own{k}; %#ok<AGROW>
                keys{end + 1} = key; %#ok<AGROW>
                rank(end + 1) = 2 - (isempty(a.outline) && strcmp(f.type, 'Pocket')); %#ok<AGROW>
                j = numel(keys);
            end
            at(k) = j;
        end
        list(end + 1) = struct('pad', strcmp(f.type, 'Pad'), 'curves', at, 'z', [a.z0 a.z1]); %#ok<AGROW>
        z = [z, a.z0, a.z1]; %#ok<AGROW>
        main = [main, repmat(~isempty(a.outline), 1, 2)]; %#ok<AGROW>
    end
    feats{i} = list;
end
[~, order] = sort(rank);
place(order) = 1:numel(order);
S = gbd.calc.housingfea.sectionMesh(curves(order), h, thin, n_arc);
m.moved = min(h / 9, thin / 4);                          % see there

% ---- the layers
[z, order] = sort(z);
m.merged = min(0.05 * h, thin / 4);
keep = zeros(1, 0);                                      % planes a hair apart are one, those of the outlines stay
for p = [z(main(order)), z(~main(order))]                % and none moves further than that, in a row of them neither
    if isempty(keep) || min(abs(keep - p)) > m.merged
        keep(end + 1) = p; %#ok<AGROW>
    end
end
z = sort(keep);
cells = zeros(0, 2);                                     % triangle, layer
planes = z(1);
for k = 1:numel(z) - 1
    mid = (z(k) + z(k + 1)) / 2;
    full = false(size(S.T, 1), 1);
    for i = 1:numel(feats)
        own = false(size(full));
        for f = feats{i}
            if f.z(1) < mid && f.z(2) > mid
                in = any(S.inside(:, place(f.curves)), 2);
                own = f.pad & (own | in) | ~f.pad & own & ~in;
            end
        end
        full = full | own;
    end
    n = max(n_wall, ceil((z(k + 1) - z(k)) / h - 0.01));
    t = find(full);
    for j = 1:n
        cells = [cells; t, repmat(numel(planes), numel(t), 1)]; %#ok<AGROW>
        planes(end + 1) = z(k) + j * (z(k + 1) - z(k)) / n; %#ok<AGROW>
    end
end

% ---- prisms into tetrahedra; the diagonals run from the lower point number below to the
% higher one above, so that neighbours agree
nv = size(S.P, 1);
t = sort(S.T(cells(:, 1), :), 2);
lo = t + (cells(:, 2) - 1) * nv;
hi = lo + nv;
E = [lo(:, [1 2 3]), hi(:, 3); lo(:, [1 2]), hi(:, [3 2]); lo(:, 1), hi(:, [2 3 1])];
X = [repmat(S.P, numel(planes), 1), repelem(planes(:), nv)];
[used, ~, j] = unique(E(:));
X = X(used, :);
E = reshape(j, [], 4);
flip = signedVolume(X, E) < 0;
E(flip, [3 4]) = E(flip, [4 3]);
n = size(X, 1);
pieces = conncomp(graph(repmat(E(:, 1), 3, 1), reshape(E(:, 2:4), [], 1), [], n));
if max(pieces) > 1
    error('gbd:calc:housingfea:loose', 'The solid is in %d pieces.', max(pieces));
end
m.volume = 2 * sum(signedVolume(X, E));

% ---- the middles of the edges
pairs = [1 2; 2 3; 1 3; 1 4; 2 4; 3 4];
ends = sort([reshape(E(:, pairs(:, 1)), [], 1), reshape(E(:, pairs(:, 2)), [], 1)], 2);
[~, first, j] = unique(ends(:, 1) + n * (ends(:, 2) - 1));
ends = ends(first, :);
m.X = [X; (X(ends(:, 1), :) + X(ends(:, 2), :)) / 2].';
m.E = [E, reshape(n + j, [], 6)].';
m.n_corner = n;

% ---- the surface: faces of one element only
sides = [1 3 2 7 6 5; 1 2 4 5 9 8; 2 3 4 6 10 9; 1 4 3 8 10 7];
F = zeros(6, 0);
for k = 1:4
    F = [F, m.E(sides(k, :), :)]; %#ok<AGROW>
end
c = sort(F(1:3, :));
[~, ~, j] = unique(c(1, :) + n * (c(2, :) - 1) + n^2 * (c(3, :) - 1));
count = accumarray(j(:), 1);
F = F(:, count(j) == 1);
cut = all(reshape(m.X(1, F(1:3, :)), 3, []) < 1e-9);
m.F = F(:, ~cut);
m.cut = F(:, cut);
end

function F = stepped(F, h)
% The features with the gussets as pads.
for k = numel(F):-1:1
    if ~isfield(F(k).args, 'angle')
        continue
    end
    a = F(k).args;
    n = max(2, ceil((a.z1 - a.z0) / h - 0.01));
    z = a.z0 + (0:n) * (a.z1 - a.z0) / n;
    pads = repmat(F(k), 1, n);
    for j = 1:n
        pads(j).args = struct('outline', gbd.cad.part.gussetAt(a, (z(j) + z(j + 1)) / 2), 'circles', [], ...
            'z0', z(j), 'z1', z(j + 1));
    end
    F = [F(1:k - 1), pads, F(k + 1:end)];
end
end

function V = signedVolume(X, E)
a = X(E(:, 2), :) - X(E(:, 1), :);
b = X(E(:, 3), :) - X(E(:, 1), :);
c = X(E(:, 4), :) - X(E(:, 1), :);
V = sum(cross(a, b, 2) .* c, 2) / 6;
end
