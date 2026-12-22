function [svg, marks] = partSvg(part, lang)
%PARTSVG The drawing of a part on its production sheet: a section and a view along the axis.
%   [svg, marks] = partSvg(part, lang) draws the features of part (gbd.cad.newPart) as an
%   SVG picture for an HTML page, both views at one scale, sizes in mm, texts in lang ('tr'
%   or 'en'). The axis lies horizontal, z grows to the right.
%     gear, ring, shaft, pin, bearing   the upper half cut, the lower half from outside;
%                                       gears and rings also seen along the axis with their teeth
%     carrier, housing                  the section through the axis and an off-axis hole or
%                                       seat, and the view along the axis from the open side
%   The teeth are not hatched, their pitch line is a chain line. The length over all and the
%   outer diameter are dimensioned. svg is '' for a part without features (one entered by
%   its sizes).
%   marks lists the surfaces of the part, those of the same size at several places as one:
%   no (its number in the section, NaN when it is not seen there), ids, type, d, from and to
%   [mm from the left end of the part], count.

marks = surfacesOf(part);
svg = '';
if isempty(part.features)
    return
end
off = warning('off', 'MATLAB:polyshape:repairedBySimplify');
restore = onCleanup(@() warning(off));
t = @(id, varargin) sprintf(gbd.ui.str(['prodsheet_drawing_' id], lang), varargin{:});
turned = ~any(strcmp(part.kind, {'carrier', 'housing'}));
phi = directions(part, turned);
H = {halfSection(part, phi(1)), halfSection(part, phi(2))};
[zb, rb] = deal(zeros(1, 0));
for k = 1:2
    [a, b] = boundingbox(H{k});
    zb = [zb, a]; %#ok<AGROW>
    rb = [rb, b]; %#ok<AGROW>
end
[z0, z1] = deal(min(zb), max(zb));
R = rb([2 4]);                             % the reach of the section above and below the axis
face = ~any(strcmp(part.kind, {'shaft', 'pin', 'bearing'}));
[F, box] = deal([], zeros(1, 4));          % the view along the axis and how far it reaches
if face
    [F, box, side] = faceView(part);
end
reach = max(R, [box(4), -box(3)]);

% ---- the scale and the places of the views on a sheet 700 px wide
[W, left, gap, top] = deal(700, 52, 46, 12 + 28 * ~isempty(marks));
wide = z1 - z0 + box(2) - box(1);
s = min([3.2, 230 / sum(reach), (W - left - 14 - gap * face) / wide]);
x0 = left + (W - left - 14 - gap * face - s * wide) / 2;
cy = top + s * reach(1);
X = @(z) x0 + s * (z - z0);
out = cell(1, 0);

% ---- the section
if turned
    skin = outsideOf(H{1});
    d = pathData(X(skin(:, 1)), cy + s * skin(:, 2));
    lower = sprintf('<path class="solid" d="%s"/>\n', d(1:end - 1));   % open along the axis
    edges = lineEdges(part, H{1});
    for e = edges.'
        lower = [lower, edge(X(e(1)), cy, X(e(1)), cy + s * e(2), 'thin')]; %#ok<AGROW>
    end
    out{end + 1} = [lower, helixLines(part, X, cy, s)];
    out{end + 1} = cut(H{1}, part, X, cy, -s, 1);
else
    out{end + 1} = cut(H{1}, part, X, cy, -s, 1);
    out{end + 1} = cut(H{2}, part, X, cy, s, 2);
end
for k = 1:(2 - turned)
    out{end + 1} = seenBehind(part, H{k}, phi(k), X, cy, (2 * k - 3) * s); %#ok<AGROW>
end
if ~isempty(part.gear)
    g = part.gear;
    tooth = part.surfaces(strcmp({part.surfaces.type}, 'gear_teeth'));
    for k = [-1, 1]
        if k < 0 || ~g.internal
            out{end + 1} = edge(X(tooth.z0) - 4, cy + k * s * g.d / 2, X(tooth.z1) + 4, cy + k * s * g.d / 2, 'axis'); %#ok<AGROW>
        end
    end
end
out{end + 1} = edge(X(z0) - 12, cy, X(z1) + 12, cy, 'axis');

% ---- the numbers of the surfaces, above the section and, for those only in the lower half, below
seen = NaN(numel(marks), 3);               % z, r and half (1 upper, 2 lower)
offset = cellfun(@(c) any(abs(c) > 1e-6), {part.surfaces.center});
twoAxes = strcmp(part.kind, 'housing') && any(offset);
for k = 1:numel(marks)
    m = part.surfaces(strcmp({part.surfaces.id}, marks(k).ids{1}));
    halves = 1:2 - turned;
    if twoAxes && ~isnan(m.d) && all(abs(m.center) < 1e-6)
        halves = [2 1];                    % the bores of the output axis from below
    end
    for h = halves
        at = anchor(m, H{h}, phi(h));
        if ~isempty(at) && isnan(seen(k, 1))
            seen(k, :) = [at, h];
        end
    end
end
n = 0;
[~, order] = sort(seen(:, 3) * 1e6 + seen(:, 1));
for k = order.'
    if ~isnan(seen(k, 1))
        n = n + 1;
        marks(k).no = n;
    end
end
[~, order] = sort([marks.no]);
marks = marks(order);
seen = seen(order, :);
base = cy + s * reach(2);
for h = 1:2
    on = find(seen(:, 3) == h);
    if isempty(on)
        continue
    end
    x = spread(X(seen(on, 1)), 20, X(z0) - 20, X(z1) + 20);
    y = cy + (2 * h - 3) * (s * R(h) + 20);
    for k = 1:numel(on)
        ya = cy + (2 * h - 3) * s * seen(on(k), 2);
        out{end + 1} = sprintf(['<line class="lead" x1="%.1f" y1="%.1f" x2="%.1f" y2="%.1f"/>' ...
            '<circle class="dot" cx="%.1f" cy="%.1f" r="1.8"/><circle class="ball" cx="%.1f" cy="%.1f" r="8"/>' ...
            '<text class="ballno" x="%.1f" y="%.1f">%d</text>\n'], x(k), y + (3 - 2 * h) * 8, X(seen(on(k), 1)), ya, ...
            X(seen(on(k), 1)), ya, x(k), y, x(k), y + 3.6, marks(on(k)).no); %#ok<AGROW>
    end
end

% ---- the length and the outer diameter
low = any(seen(:, 3) == 2);
y = cy + s * R(2) + 18 + 28 * low;
base = max(base, y);
from = cy + s * R(2) * 0.8;
out{end + 1} = [edge(X(z0), from, X(z0), y + 4, 'ext'), edge(X(z1), from, X(z1), y + 4, 'ext'), ...
    dimension(X(z0), y, X(z1), y), sprintf('<text class="dim" x="%.1f" y="%.1f">%s</text>\n', ...
    (X(z0) + X(z1)) / 2, y - 3, sizeText(z1 - z0, lang))];
E = gbd.prod.envelope(part);
if abs(R(1) - R(2)) < 1e-3
    x = X(z0) - 30;
    [~, ka] = max(abs(H{1}.Vertices(:, 2)));
    za = X(H{1}.Vertices(ka, 1));
    out{end + 1} = [edge(x - 4, cy - s * E.D / 2, za, cy - s * E.D / 2, 'ext'), ...
        edge(x - 4, cy + s * E.D / 2, za, cy + s * E.D / 2, 'ext'), ...
        dimension(x, cy - s * E.D / 2, x, cy + s * E.D / 2), ...
        sprintf('<text class="dim" transform="translate(%.1f %.1f) rotate(-90)">Ø%s</text>\n', x - 3, cy, sizeText(E.D, lang))];
end

% ---- the view along the axis
if turned
    words = t('half');
elseif strcmp(part.kind, 'carrier') && any(strcmp({part.features.name}, 'Post'))
    words = t('carrier');
else
    words = t('section');
end
base = base + 18;
out{end + 1} = sprintf('<text class="cap" x="%.1f" y="%.1f">%s</text>\n', max((X(z0) + X(z1)) / 2, 118), base, esc(words));
if face
    cx = X(z1) + gap - s * box(1);
    out{end + 1} = [drawFace(F, cx, cy, s), edge(cx + s * box(1) - 6, cy, cx + s * box(2) + 6, cy, 'axis'), ...
        edge(cx, cy - s * box(4) - 6, cx, cy - s * box(3) + 6, 'axis')];
    out{end + 1} = sprintf('<text class="cap" x="%.1f" y="%.1f">%s</text>\n', cx + s * sum(box(1:2)) / 2, base, esc(t(side)));
end
svg = sprintf(['<svg class="part" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %d %.0f" role="img" ' ...
    'aria-label="%s">\n%s</svg>\n'], W, base + 8, esc(part.(['name_' lang])), [out{:}]);
end

% ---------------------------------------------------------------- the section

function phi = directions(part, turned)
% The directions [rad] of the upper and the lower half of the section: one through an
% off-axis hole or seat, the other opposite; that of a carrier through a post.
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

function P = halfSection(part, phi)
% The body in the half-plane at the angle phi: a polyshape in z and the distance r from the
% axis, the teeth of a gear as a full ring.
P = polyshape();
made = struct();
for f = reshape(part.features, 1, [])
    a = f.args;
    switch f.type
        case 'Shaft'
            q = pointsOf(a.profile);
            P = union(P, polyshape(q(:, 2), q(:, 1)));
        case {'Pad', 'Pocket'}
            if ~isfield(a, 'points')
                made.(f.name) = f;
                P = carried(P, f.type, a, phi);
            end
        case 'CircPattern'
            if isfield(made, a.of)
                for k = 1:f.count - 1
                    P = carried(P, made.(a.of).type, made.(a.of).args, phi - k * a.step * pi / 180);
                end
            end
    end
end
end

function P = carried(P, type, a, phi)
% P with a pad added or a pocket cut out.
for w = spans(a, phi).'
    box = polyshape([a.z0 a.z1 a.z1 a.z0], [w(1) w(1) w(2) w(2)]);
    if strcmp(type, 'Pad')
        P = union(P, box);
    else
        P = subtract(P, box);
    end
end
end

function w = spans(a, phi)
% Where the ray at the angle phi runs inside the outline or the circles of a feature.
w = zeros(0, 2);
if isfield(a, 'outline') && ~isempty(a.outline)
    q = pointsOf(a.outline) * [cos(phi), -sin(phi); sin(phi), cos(phi)];   % the ray on +x
    n = circshift(q, -1);
    on = (q(:, 2) > 0) ~= (n(:, 2) > 0);
    r = q(on, 1) - q(on, 2) .* (n(on, 1) - q(on, 1)) ./ (n(on, 2) - q(on, 2));
    r = sort(r(r > 0));
    if mod(numel(r), 2) == 1
        r = [0; r];
    end
    w = reshape(r, 2, []).';
else
    for c = a.circles.'
        along = c(1) * cos(phi) + c(2) * sin(phi);
        beside = -c(1) * sin(phi) + c(2) * cos(phi);
        if abs(beside) < c(3) / 2
            half = sqrt(c(3)^2 / 4 - beside^2);
            if along + half > 0
                w(end + 1, :) = [max(along - half, 0), along + half]; %#ok<AGROW>
            end
        end
    end
end
end

function q = pointsOf(seg)
% The points of a path of lines and arcs, an arc in steps of at most 3 degrees.
q = zeros(0, 2);
for e = reshape(seg, 1, [])
    q(end + 1, :) = e.p(1, :); %#ok<AGROW>
    if strcmp(e.type, 'arc')
        v = e.p - e.c;
        t = atan2(v(:, 2), v(:, 1));
        turn = mod(t(2) - t(1), 2 * pi);
        if turn < 1e-9
            turn = 2 * pi;
        end
        if ~e.ccw
            turn = turn - 2 * pi * (turn < 2 * pi);
        end
        n = max(2, ceil(abs(turn) / (pi / 60)));
        t = t(1) + turn * (1:n - 1).' / n;
        q = [q; e.c + hypot(v(1, 1), v(1, 2)) * [cos(t), sin(t)]]; %#ok<AGROW>
    end
end
end

function s = cut(P, part, X, cy, k, half)
% The cut faces of a half: outlined and hatched, the teeth outlined only; k is the scale,
% below zero for the upper half.
[solid, teeth] = deal(P, polyshape());
if ~isempty(part.gear)
    g = part.gear;
    t = part.surfaces(strcmp({part.surfaces.type}, 'gear_teeth'));
    r = sort([g.da, g.df]) / 2;
    box = polyshape([t.z0 t.z1 t.z1 t.z0], [r(1) r(1) r(2) r(2)]);
    solid = subtract(P, box);
    teeth = intersect(P, box);
end
[x, y] = boundary(solid);
d = pathData(X(x), cy + k * y);
[a, b] = boundingbox(solid);
name = sprintf('cut%d', half);
lines = '';
px = [X(a(1)), X(a(2))];
py = sort(cy + k * b);
for c = px(1) - py(2):6:px(2) - py(1)          % lines at 45 degrees, 6 px apart
    lines = [lines, sprintf('M%.1f %.1fL%.1f %.1f', c + py(1), py(1), c + py(2), py(2))]; %#ok<AGROW>
end
s = sprintf(['<clipPath id="%s"><path clip-rule="evenodd" d="%s"/></clipPath>' ...
    '<path class="metal" d="%s"/><path class="hatch" clip-path="url(#%s)" d="%s"/>' ...
    '<path class="solid" d="%s"/>\n'], name, d, d, name, lines, d);
if teeth.NumRegions > 0
    [x, y] = boundary(teeth);
    s = [s, path(X(x), cy + k * y, 'teeth')];
end
end

function s = seenBehind(part, P, phi, X, cy, k)
% The edges seen in the openings of a section: the ends of bores, cavities and hubs.
E = zeros(0, 3);                           % z, r from, r to
for f = reshape(part.features, 1, [])
    a = f.args;
    if strcmp(f.type, 'Shaft')
        for r = cornersOf(a.profile).'
            E(end + 1, :) = [r(2), 0, r(1)]; %#ok<AGROW>
        end
    elseif any(strcmp(f.type, {'Pad', 'Pocket'})) && ~isfield(a, 'points')
        for w = spans(a, phi).'
            E = [E; a.z0, w.'; a.z1, w.']; %#ok<AGROW>
        end
    end
end
[~, top] = boundingbox(P);
step = top(2) / 500;
s = '';
for e = E.'
    r = (e(2) + step / 2:step:e(3)).';
    if isempty(r)
        continue
    end
    open = ~isinterior(P, repmat(e(1) - 1e-3, size(r)), r) & ~isinterior(P, repmat(e(1) + 1e-3, size(r)), r);
    ends = diff([false; open; false]);
    from = r(ends(1:end - 1) == 1) - step / 2;
    to = r(ends(2:end) == -1) + step / 2;
    for i = find(abs(to - e(3)) <= 2 * step).'       % an opening of the size of the edge
        s = [s, edge(X(e(1)), cy + k * from(i), X(e(1)), cy + k * e(3), 'thin')]; %#ok<AGROW>
    end
end
end

function c = cornersOf(seg)
% The corners [r z] of a path where two straight edges meet.
c = zeros(0, 2);
for k = 1:numel(seg)
    before = seg(mod(k - 2, numel(seg)) + 1);
    if strcmp(seg(k).type, 'line') && strcmp(before.type, 'line')
        c(end + 1, :) = seg(k).p(1, :); %#ok<AGROW>
    end
end
end

function q = outsideOf(P)
% The outline of a turned part from outside: z and the largest radius, closed at the axis.
V = P.Vertices;
V = V(~isnan(V(:, 1)), :);
z = uniquetol(sort(V(:, 1)), 1e-9);
q = [z(1), 0];
for k = 1:numel(z) - 1
    e = [1e-6, 1 - 1e-6];
    at = z(k) + e * (z(k + 1) - z(k));
    q = [q; at(1), largest(P, at(1)); at(2), largest(P, at(2))]; %#ok<AGROW>
end
q(end + 1, :) = [z(end), 0];
end

function r = largest(P, z)
% The largest radius of the polygon at z.
[x, y] = boundary(P);
r = 0;
a = [x, y];
b = [a(2:end, :); NaN NaN];
on = (a(:, 1) - z) .* (b(:, 1) - z) <= 0 & a(:, 1) ~= b(:, 1);
if any(on)
    r = max(a(on, 2) + (z - a(on, 1)) .* (b(on, 2) - a(on, 2)) ./ (b(on, 1) - a(on, 1)));
end
end

function E = lineEdges(part, P)
% The edges [z r] of a turned part that are seen from outside.
E = zeros(0, 2);
for f = reshape(part.features(strcmp({part.features.type}, 'Shaft')), 1, [])
    for c = cornersOf(f.args.profile).'
        r = [largest(P, c(2) - 1e-4), largest(P, c(2) + 1e-4)];
        if any(abs(r - c(1)) < 1e-2) && c(1) >= max(r) - 1e-2
            E(end + 1, :) = [c(2), c(1)]; %#ok<AGROW>
        end
    end
end
E = uniquetol(E, 1e-6, 'ByRows', true);
end

function s = helixLines(part, X, cy, k)
% Three thin lines along the teeth of a helical gear, as its hand leans; k is the scale.
s = '';
g = part.gear;
if isempty(g) || g.beta == 0 || g.internal
    return
end
t = part.surfaces(strcmp({part.surfaces.type}, 'gear_teeth'));
z = (t.z0 + t.z1) / 2;
half = 0.3 * (t.z1 - t.z0);
lean = tand(g.beta) * (1 - 2 * strcmp(g.hand, 'left'));
for j = -1:1
    r = 0.5 * g.da / 2 + j * 2.5 * g.mn;
    s = [s, edge(X(z - half), cy + k * (r - lean * half), X(z + half), cy + k * (r + lean * half), 'thin')]; %#ok<AGROW>
end
end

% ---------------------------------------------------------------- the view along the axis

function [F, box, side] = faceView(part)
% The outlines of the view along the axis, from far to near: a struct array with x, y, class
% and round, [x y d] for a circle and [] otherwise. box is [xmin xmax ymin ymax] of all of
% them. side is 'right' (seen from larger z) or 'left', where the picture is mirrored.
F = struct('x', {}, 'y', {}, 'class', {}, 'round', {});
side = 'right';
f = reshape(part.features, 1, []);
named = @(name) f(strcmp({f.name}, name));
if ~isempty(part.gear)
    [x, y] = teeth(part.gear);
    E = gbd.prod.envelope(part);
    if part.gear.internal
        ring([0 0 E.D], 'metal solid');
        add([x, y], 'void solid');
    else
        add([x, y], 'metal solid');
        tooth = part.surfaces(strcmp({part.surfaces.type}, 'gear_teeth'));
        r = cornersOf(named('Blank').args.profile);
        r = r(r(:, 2) > (tooth.z0 + tooth.z1) / 2, 1);   % what lies on the side of the view
        for q = flipud(unique(round(r(r < part.gear.df / 2 - 1e-6 & r > 0), 6))).'
            ring([0 0 2 * q], 'thin');
        end
        if E.d > 0
            ring([0 0 E.d], 'void solid');
        end
    end
    ring([0 0 part.gear.d], 'axis');
elseif strcmp(part.kind, 'carrier')
    plate = named('PlateB');
    r = cornersOf(plate.args.profile);
    ring([0 0 2 * max(r(:, 1))], 'metal solid');
    post = named('Post');
    if ~isempty(post)
        pattern = named('PostPattern');
        for i = 0:pattern.count - 1
            add(pointsOf(post.args.outline) * turn(i * pattern.args.step), 'hidden');
        end
    end
    pin = named('PinHole').args.circles;
    pattern = named('PinHolePattern');
    for i = 0:pattern.count - 1
        ring([pin(1:2) * turn(i * pattern.args.step), pin(3)], 'void solid');
    end
    ring([0 0 2 * hypot(pin(1), pin(2))], 'axis');
    for q = flipud(unique(r(r(:, 1) < max(r(:, 1)), 1))).'
        class = 'solid';
        if q == min(r(:, 1))
            class = 'void solid';
        end
        ring([0 0 2 * q], class);
    end
else
    joint = part.surfaces(strcmp({part.surfaces.type}, 'joint_face')).z0;
    flange = named('Flange');
    middle = (flange.args.z0 + flange.args.z1) / 2;
    if joint < middle
        side = 'left';
    end
    add(pointsOf(flange.args.outline), 'metal solid');
    for k = find(startsWith({f.name}, 'Cavity'))
        if abs(f(k).args.z0 - joint) < 1e-6 || abs(f(k).args.z1 - joint) < 1e-6
            add(pointsOf(f(k).args.outline), 'void solid');
        end
    end
    for k = find(startsWith({f.name}, 'Boss_'))
        ring(f(k).args.circles, 'metal solid');
    end
    for k = find(startsWith({f.name}, 'Bore_'))
        ring(f(k).args.circles, 'void solid');
    end
    for c = named('FlangeHoles').args.circles.'
        ring(c.', 'void thin');
    end
end
if strcmp(side, 'left')
    for k = 1:numel(F)
        F(k).x = -F(k).x;
        if ~isempty(F(k).round)
            F(k).round(1) = -F(k).round(1);
        end
    end
end
box = [Inf -Inf Inf -Inf];
for q = F
    [x, y] = deal(q.x, q.y);
    if ~isempty(q.round)
        y = q.round(2) + q.round(3) / 2 * [-1; 1];
    end
    box = [min(box(1), min(x)), max(box(2), max(x)), min(box(3), min(y)), max(box(4), max(y))];
end

    function add(q, class)
        F(end + 1) = struct('x', q(:, 1), 'y', q(:, 2), 'class', class, 'round', []);
    end

    function ring(c, class)
        F(end + 1) = struct('x', c(1) + c(3) / 2 * [-1; 1], 'y', c(2) * [1; 1], 'class', class, 'round', c);
    end
end

function M = turn(c)
% The matrix that turns rows [x y] by c degrees anticlockwise.
M = [cosd(c), sind(c); -sind(c), cosd(c)];
end

function [x, y] = teeth(g)
% The outline of all teeth of a gear in the transverse plane.
G = gbd.cad.gearData(g.z, g.mn, g.beta, g.alpha_n, g.x, g.internal, g.da);
q = gbd.cad.toothSpace(G, g.z, 6).flank;   % the right flank, from the root to the tip
root = q(1, :) / norm(q(1, :)) * G.rf;     % down to the root circle below the base circle
right = [flipud(q); root];
one = [right; flipud(right .* [-1 1])];    % anticlockwise over the space at +Y
whole = cell(g.z, 1);
for k = 0:g.z - 1
    c = 360 * k / g.z;
    whole{k + 1} = one * turn(c);
end
whole = cell2mat(whole);
[x, y] = deal(whole(:, 1), whole(:, 2));
end

function s = drawFace(F, cx, cy, k)
s = '';
for f = F
    if ~isempty(f.round)
        s = [s, sprintf('<circle class="%s" cx="%.1f" cy="%.1f" r="%.2f"/>\n', f.class, cx + k * f.round(1), ...
            cy - k * f.round(2), k * f.round(3) / 2)]; %#ok<AGROW>
    else
        s = [s, path(cx + k * f.x, cy - k * f.y, f.class)]; %#ok<AGROW>
    end
end
end

% ---------------------------------------------------------------- surfaces and numbers

function M = surfacesOf(part)
% The surfaces of the part, those of one type and size at several places together.
M = struct('no', {}, 'ids', {}, 'type', {}, 'd', {}, 'from', {}, 'to', {}, 'count', {});
if isempty(part.surfaces)
    return
end
E = 0;
if ~isempty(part.features)
    E = min(zOf(part));
end
for s = reshape(part.surfaces, 1, [])
    same = false;
    for k = 1:numel(M)
        if strcmp(M(k).type, s.type) && isequaln([M(k).d, M(k).from, M(k).to], [s.d, s.z0 - E, s.z1 - E])
            M(k).ids{end + 1} = s.id;
            M(k).count = M(k).count + 1;
            same = true;
        end
    end
    if ~same
        M(end + 1) = struct('no', NaN, 'ids', {{s.id}}, 'type', s.type, 'd', s.d, 'from', s.z0 - E, ...
            'to', s.z1 - E, 'count', 1); %#ok<AGROW>
    end
end
end

function z = zOf(part)
% The heights of the features of a part.
z = [];
for f = reshape(part.features, 1, [])
    if isfield(f.args, 'profile')
        q = cat(1, f.args.profile.p);
        z = [z; q(:, 2)]; %#ok<AGROW>
    elseif isfield(f.args, 'z0') && strcmp(f.type, 'Pad')
        z = [z; f.args.z0; f.args.z1]; %#ok<AGROW>
    end
end
end

function at = anchor(s, P, phi)
% A point [z r] of the surface s on the outline of the half section P, [] where it is not
% cut: the middle of its longest piece, on the wall farther from the axis.
at = [];
along = s.center(1) * cos(phi) + s.center(2) * sin(phi);
beside = -s.center(1) * sin(phi) + s.center(2) * cos(phi);
[~, top] = boundingbox(P);
e = 2e-3;
if s.z1 - s.z0 > 1e-6
    if abs(beside) > 1e-3
        return
    end
    z = linspace(s.z0, s.z1, 203).';
    z = z(2:end - 1);
    for r = along + [1, -1] * s.d / 2
        if r <= 0
            continue
        end
        k = middleOf(isinterior(P, z, repmat(r + e, size(z))) ~= isinterior(P, z, repmat(r - e, size(z))));
        if ~isempty(k)
            at = [z(k), r];
            return
        end
    end
else
    r = linspace(0, top(2), 402).';
    r = r(2:end - 1);
    k = middleOf(isinterior(P, repmat(s.z0 + e, size(r)), r) ~= isinterior(P, repmat(s.z0 - e, size(r)), r));
    if ~isempty(k)
        at = [s.z0, r(k)];
    end
end
end

function k = middleOf(on)
% The middle of the longest run of true, [] without one.
k = [];
ends = diff([false; on; false]);
from = find(ends == 1);
to = find(ends == -1) - 1;
if ~isempty(from)
    [~, i] = max(to - from);
    k = round((from(i) + to(i)) / 2);
end
end

function x = spread(x, gap, lo, hi)
% The places x, rising, moved apart to at least gap, inside lo to hi where there is room.
x = reshape(x, 1, []);
[want, order] = sort(x);
n = numel(want);
at = want;
for k = 2:n
    at(k) = max(at(k), at(k - 1) + gap);
end
over = max(0, at(n) - max(hi, lo + gap * (n - 1)));
at(n) = at(n) - over;
for k = n - 1:-1:1
    at(k) = min(at(k), at(k + 1) - gap);
end
x(order) = at;
end

% ---------------------------------------------------------------- SVG

function s = sizeText(x, lang)
s = gbd.ui.fmt(round(x, 3), lang, 'Significant', 7);
end

function s = path(x, y, class)
s = sprintf('<path class="%s" d="%s"/>\n', class, pathData(x, y));
end

function d = pathData(x, y)
% Closed loops, separated by NaN, as the data of a path.
d = '';
x = [reshape(x, [], 1); NaN];
y = [reshape(y, [], 1); NaN];
from = 1;
for k = find(isnan(x)).'
    if k > from
        q = [x(from:k - 1), y(from:k - 1)].';
        d = [d, 'M', strtrim(sprintf('%.2f %.2f ', q)), 'Z']; %#ok<AGROW>
    end
    from = k + 1;
end
end

function s = edge(x1, y1, x2, y2, class)
s = sprintf('<line class="%s" x1="%.1f" y1="%.1f" x2="%.1f" y2="%.1f"/>\n', class, x1, y1, x2, y2);
end

function s = dimension(x1, y1, x2, y2)
% A dimension line with an arrow at each end.
u = [x2 - x1, y2 - y1] / hypot(x2 - x1, y2 - y1);
n = [-u(2), u(1)];
s = edge(x1, y1, x2, y2, 'ext');
for e = [x1 y1 1; x2 y2 -1].'
    p = [e(1:2).'; e(1:2).' + 7 * e(3) * u + 2 * n; e(1:2).' + 7 * e(3) * u - 2 * n];
    s = [s, path(p(:, 1), p(:, 2), 'arrow')]; %#ok<AGROW>
end
end
