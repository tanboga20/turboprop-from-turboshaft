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
%     edge    1xn_corner, the number of the gusset on whose sloping edge a corner node lies as far as the mesh may move it,
%             negative where other metal begins there, 0 elsewhere
%     shape   the volume of the worst element over that of a regular one with the same longest side
%   A gusset (gbd.cad.part.gussetAt) is meshed in layers no thicker than h that reach out as far as it does at
%   their ends nearer to the wall. Then the nodes above its sloping edge move down onto the edge, so the mesh has the
%   triangle itself and no steps. Metal beside it that is no gusset keeps its nodes. Where the args of a gusset
%   have the field read [mm] (gbd.calc.housingfea.ribRead), the mesh has nodes on the edge at just this distance from the
%   wall and from the nose. A layer ends halfway to the wall too: else the elements at this distance would reach into the
%   corner, and what is read there would grow with every finer mesh.
%   The features 'FlangeHoles' and 'DowelHoles' (the bolts and dowels of the joint) are left
%   out: the joint is taken as one piece. So are the straight edges of the pads under two rings
%   that lie close (PadFlat). Error gbd:calc:housingfea:section when the section cannot be meshed,
%   gbd:calc:housingfea:loose when the solid is in more than one piece, gbd:calc:housingfea:shape when an element is flat
%   or turned inside out.

if nargin < 3 || isempty(thin)
    thin = h;
end
if nargin < 4
    n_wall = 1;
end
if nargin < 5
    n_arc = 3;
end

% ---- the curves, those of the pockets first: seats keep their place where curves meet. Then the gussets: a thin one
% keeps its thickness
curves = {};
keys = {};
rank = zeros(1, 0);
sides = zeros(0, 4);                                     % the long sides of the gussets
feats = cell(1, numel(parts));
z = zeros(1, 0);
main = false(1, 0);                                      % the planes of the outlines
ribs = {};                                               % the args of the gussets
pads = cell(1, 0);                                       % those of all pads
for p = reshape(parts, 1, [])
    pads = [pads, {p.features(strcmp({p.features.type}, 'Pad')).args}]; %#ok<AGROW>
end
for i = 1:numel(parts)
    F = parts(i).features(~ismember(regexprep({parts(i).features.name}, '_\d+$', ''), {'FlangeHoles', 'DowelHoles', 'PadFlat'}));
    list = struct('pad', {}, 'curves', {}, 'z', {}, 'rib', {});
    for f = stepped(reshape(F, 1, []), h, min(h / 9, thin / 4), pads)
        a = f.args;
        rib = 0;
        if isfield(a, 'gusset')
            rib = find(cellfun(@(q) isequal(q, a.gusset), ribs), 1);
            if isempty(rib)
                ribs{end + 1} = a.gusset; %#ok<AGROW>
                rib = numel(ribs);
            end
        end
        own = {};
        if ~isempty(a.outline)
            own = {a.outline};
        end
        if rib > 0
            sides = [sides; reshape(a.outline(1).p.', 1, 4); reshape(a.outline(3).p.', 1, 4)]; %#ok<AGROW>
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
                rank(end + 1) = 2 - (isempty(a.outline) && strcmp(f.type, 'Pocket')) - (rib > 0) / 2; %#ok<AGROW>
                j = numel(keys);
            end
            at(k) = j;
        end
        list(end + 1) = struct('pad', strcmp(f.type, 'Pad'), 'curves', at, 'z', [a.z0 a.z1], 'rib', rib); %#ok<AGROW>
        z = [z, a.z0, a.z1]; %#ok<AGROW>
        main = [main, repmat(~isempty(a.outline), 1, 2)]; %#ok<AGROW>
    end
    feats{i} = list;
end
[~, order] = sort(rank);
place(order) = 1:numel(order);
S = gbd.calc.housingfea.sectionMesh(curves(order), h, thin, n_arc, sides);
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
cells = zeros(0, 3);                                     % triangle, layer, the gusset that alone fills it (0: other metal)
planes = z(1);
for k = 1:numel(z) - 1
    mid = (z(k) + z(k + 1)) / 2;
    [full, cast] = deal(false(size(S.T, 1), 1));         % with the gussets, without them
    rib = zeros(size(full));
    for i = 1:numel(feats)
        [own, bare] = deal(false(size(full)));
        for f = feats{i}
            if f.z(1) < mid && f.z(2) > mid
                in = any(S.inside(:, place(f.curves)), 2);
                own = f.pad & (own | in) | ~f.pad & own & ~in;
                if f.rib == 0
                    bare = f.pad & (bare | in) | ~f.pad & bare & ~in;
                else
                    rib(in) = f.rib;
                end
            end
        end
        full = full | own;
        cast = cast | bare;
    end
    rib(cast) = 0;
    n = max(n_wall, ceil((z(k + 1) - z(k)) / h - 0.01));
    t = find(full);
    for j = 1:n
        cells = [cells; t, repmat(numel(planes), numel(t), 1), rib(t)]; %#ok<AGROW>
        planes(end + 1) = z(k) + j * (z(k + 1) - z(k)) / n; %#ok<AGROW>
    end
end

FLAT = 1e-6;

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
side = sign(signedVolume(X, E));
[X, E, kept, m.edge] = sloped(X, E, repmat(cells(:, 3), 3, 1), ribs, planes, m.merged, m.moved);
V = signedVolume(X, E);
long = 0;
for q = nchoosek(1:4, 2).'
    long = max(long, vecnorm(X(E(:, q(1)), :) - X(E(:, q(2)), :), 2, 2));
end
shape = 6 * sqrt(2) * V .* side(kept) ./ long .^ 3;
m.shape = min(shape);
if m.shape < FLAT
    error('gbd:calc:housingfea:shape', '%d elements of the mesh are flat or turned inside out.', nnz(shape < FLAT));
end
flip = V < 0;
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

function F = stepped(F, h, near, all)
% The features with the gussets as pads, each as long as the gusset at its end nearer to the wall. They end where the
% stress of the gusset is read (sloped cuts them to its edge). Lines of the section closer than near would push each
% other aside. So where a steep edge has hardly moved, one of two lines goes. Where that would be a line between the foot
% of the edge and the reading point, the pads there end at the line of the foot, as drawn, and sloped leans them onto the
% edge (args.lean: the z of the reading point). Where the edge leaves other metal, the pads with the args all, or runs
% into it, a line marks the place (crossings): there a gap between the two begins or ends (parted).
for k = numel(F):-1:1
    if ~isfield(F(k).args, 'angle')
        continue
    end
    a = F(k).args;
    [stops, line, foot] = deal(zeros(1, 0), zeros(1, 0), NaN);
    if isfield(a, 'read')
        stops = a.z(1) + sign(diff(a.z)) * a.read * [0.5, 1];
        line = a.r(3) + a.read(a.read < a.r(2) - a.r(3));
        foot = stops(2);
        if foot > a.z0 && foot < a.z1 && abs((foot - a.z(1)) / 2 * diff(a.r(2:3)) / diff(a.z)) < near
            a.lean = foot;
        end
    end
    stops = [a.z0, sort(stops(stops > a.z0 + 1 & stops < a.z1 - 1)), a.z1];
    z = a.z0;
    for j = 1:numel(stops) - 1
        n = max(1, ceil((stops(j + 1) - stops(j)) / h - 0.01));
        next = linspace(stops(j), stops(j + 1), n + 1);
        z = [z, next(2:end)]; %#ok<AGROW>
    end
    ends = [interp1(a.z, a.r(2:3), z(z >= min(a.z) & z <= max(a.z))), line];
    for r = crossings(a, all)
        if min(abs(r - ends)) >= near
            line(end + 1) = r; %#ok<AGROW>
        end
    end
    pads = repmat(F(k), 1, numel(z) - 1);
    for j = 1:numel(pads)
        ends = z(j + (0:1));
        to = ends(1 + (diff(a.z) < 0));
        if abs((to - foot) * diff(a.r(2:3)) / diff(a.z)) < near
            to = foot;
        end
        if isfield(a, 'lean') && (to == foot || abs(to - a.z(1)) < abs(foot - a.z(1)))
            to = a.z(1);
        end
        pads(j).args = struct('outline', gbd.cad.part.gussetAt(a, to), 'circles', [], ...
            'z0', ends(1), 'z1', ends(2), 'gusset', a);
    end
    for r = line                                         % within the layer at the wall: only a line of the section
        pads(end + 1) = pads(1 + (diff(a.z) < 0) * (numel(z) - 2)); %#ok<AGROW>
        pads(end).args.outline = gbd.cad.part.gussetAt(a, interp1(a.r(2:3), a.z, r));
    end
    F = [F(1:k - 1), pads, F(k + 1:end)];
end
end

function r = crossings(a, all)
% How far from the axis the sloping edge of the gusset a passes a face of other metal that goes on further out than the
% edge. all: the args of the pads.
r = zeros(1, 0);
out = [cosd(a.angle), sind(a.angle)];
for f = [all, all; num2cell(repelem([0 1], numel(all)))]
    b = f{1};
    z = b.(sprintf('z%d', f{2}));
    if isfield(b, 'angle') || z < a.z0 + 1 || z > a.z1 - 1
        continue
    end
    s = interp1(a.z, a.r(2:3), z);
    p = (s + 1) * out;
    q = zeros(0, 2);
    for e = reshape(b.outline, 1, [])
        q(end + 1, :) = e.p(1, :); %#ok<AGROW>
        if strcmp(e.type, 'arc')
            v = e.p - e.c;
            t = atan2d(v(:, 2), v(:, 1));
            turn = mod((2 * e.ccw - 1) * diff(t) - 1e-9, 360) + 1e-9;
            t = t(1) + (2 * e.ccw - 1) * turn * (1:15).' / 16;
            q = [q; e.c + norm(v(1, :)) * [cosd(t), sind(t)]]; %#ok<AGROW>
        end
    end
    c = reshape(b.circles, [], 3);
    if any(vecnorm(c(:, 1:2) - p, 2, 2) < c(:, 3) / 2) || size(q, 1) > 2 && inpolygon(p(1), p(2), q(:, 1), q(:, 2))
        r(end + 1) = s; %#ok<AGROW>
    end
end
r = unique(r);
end

function [X, E, kept, line] = sloped(X, E, of, ribs, planes, near, moved)
% The nodes above the sloping edge of a gusset, moved along z onto it. A node of a plane that the edge passes closer than
% near goes with them, so the edge stays straight. of is the gusset that alone fills an element, 0 for other metal, whose
% nodes stay: an edge that passes closer than near to such a node goes through it. Where no
% height is left two nodes become one, and the elements between them go. The outer nodes of a gusset with the field lean
% move level instead, towards the nose: its edge is so steep that the way along z would be long. So the edge runs straight
% from its foot to the reading point; what stands above that point outside it becomes one with it. An element that has only
% such nodes is flat and lies on the edge: it goes. Where the edge runs on under a face of other metal, along a plate or a
% flange, the gusset gets nodes of its own there, on the edge: the gap between the two stays open.
% kept are the elements that stay, line is the field edge of the mesh.
kept = (1:size(E, 1)).';
line = zeros(1, size(X, 1));
if isempty(ribs)
    return
end
[X, E] = parted(X, E, of, ribs, near);
line = zeros(1, size(X, 1));
who = repmat(of, 1, 4);
[least, most] = deal(accumarray(E(:), who(:), [], @min), accumarray(E(:), who(:), [], @max));
flat = false(size(kept));
for k = 1:numel(ribs)
    a = ribs{k};
    at = find(least == k & most == k);
    if isempty(at) || a.r(2) - a.r(3) < near
        continue
    end
    out = [cosd(a.angle); sind(a.angle)];
    up = sign(diff(a.z));
    s = X(at, 1:2) * out;
    mine = find(most == k);                              % with its feet, where the nodes belong to other metal too
    foot = mine(least(mine) ~= k);
    if isfield(a, 'lean')
        z = min(max(X(at, 3), min(a.z(1), a.lean)), max(a.z(1), a.lean));
        in = interp1(a.z, a.r(2:3), z);
        j = s > in;
        X(at(j), :) = round([X(at(j), 1:2) + (in(j) - s(j)) * out.', z(j)], 9);
        s = min(s, in);
    end
    edge = min(max(interp1(a.r(2:3), a.z, s, 'linear', 'extrap'), a.z0), a.z1);
    edge = up * max(up * edge, below(X, at, foot, up));
    drop = diff(a.z) / diff(a.r(2:3));
    [off, j] = min(abs(edge - planes(:).'), [], 2);
    level = reshape(planes(j), [], 1);
    foot = ismember(round([X(at, 1:2), level], 6), round(X(foot, :), 6), 'rows');
    edge(foot & off <= near) = level(foot & off <= near);
    above = up * (X(at, 3) - edge) > 0;
    joins = ~foot & off <= near & up * (X(at, 3) - level) > -1e-6;
    X(at(above | joins), 3) = edge(above | joins);
    s = X(mine, 1:2) * out;
    off = abs(X(mine, 3) - a.z(1) - (s - a.r(2)) * drop) / hypot(1, drop);
    on = off < max(near, moved) + 1e-6;                  % the mesh may have moved a node by so much
    line(mine(on)) = k * (2 * (least(mine(on)) == k) - 1);
    there = false(size(X, 1), 1);
    there(mine(off < 1e-6)) = true;
    flat = flat | all(there(E), 2);
end
[X, ~, j] = unique(X, 'rows');
line = accumarray(j, line(:), [], @min).';               % a node on a foot is one of the foot
E = reshape(j(E), [], 4);
kept = find(all(diff(sort(E, 2), 1, 2) > 0, 2) & ~flat);
E = E(kept, :);
[used, ~, j] = unique(E(:));
X = X(used, :);
line = line(used);
E = reshape(j, [], 4);
end

function z = below(X, at, foot, up)
% How high each node of at may come down: to the next of the nodes foot straight below it, where other metal begins.
% Both heights count along up; -Inf without such a node.
z = -Inf(numel(at) + numel(foot), 1);
X = X([at; foot], :);
[~, ~, column] = unique(round(X(:, 1:2), 6), 'rows');
[~, order] = sortrows([column, round(up * X(:, 3), 6), (1:size(X, 1)).' <= numel(at)]);
last = cummax((order > numel(at)) .* (1:numel(order)).');
found = last > 0;
found(found) = column(order(last(found))) == column(order(found));
z(order(found)) = up * X(order(last(found)), 3);
z = z(1:numel(at));
end

function [X, E] = parted(X, E, of, ribs, near)
% A gusset and other metal share the nodes of a face. Where the sloping edge has left this face by more than near, and the
% other metal lies on its far side alone, the gusset gets a second node there, which can move down onto the edge.
z = reshape(X(E, 3), [], 4);
for k = 1:numel(ribs)
    a = ribs{k};
    up = sign(diff(a.z));
    [mine, cast] = deal(of == k, of == 0);
    both = intersect(E(mine, :), E(cast, :));
    if isempty(both) || a.r(2) - a.r(3) < near
        continue
    end
    lowest = accumarray(reshape(E(cast, :), [], 1), repmat(min(up * z(cast, :), [], 2), 4, 1), [size(X, 1), 1], @min);
    s = X(both, 1:2) * [cosd(a.angle); sind(a.angle)];
    past = up * (X(both, 3) - interp1(a.r(2:3), a.z, s, 'linear', 'extrap'));
    both = both(past > near & s < a.r(2) & lowest(both) > up * X(both, 3) - 1e-6);
    new = (1:size(X, 1)).';
    new(both) = size(X, 1) + (1:numel(both));
    E(mine, :) = new(E(mine, :));
    X = [X; X(both, :)]; %#ok<AGROW>
end
end

function V = signedVolume(X, E)
a = X(E(:, 2), :) - X(E(:, 1), :);
b = X(E(:, 3), :) - X(E(:, 1), :);
c = X(E(:, 4), :) - X(E(:, 1), :);
V = sum(cross(a, b, 2) .* c, 2) / 6;
end
