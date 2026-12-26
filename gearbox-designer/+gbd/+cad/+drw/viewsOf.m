function V = viewsOf(part)
%VIEWSOF The views a part is drawn in, with their outlines for the preview.
%   V = gbd.cad.drw.viewsOf(part), part of gbd.cad.partPlan. A row struct array, the main view
%   first:
%     'section_A'  the full section through the axis, the z axis of the part to the right: the
%                  main view. The plane goes through the first pin hole of a carrier and
%                  through the output axis and the input axis of a housing half
%     'end'        the view along the axis. Seen from the end z = 0 it stands on the right of
%                  the section, seen from the other end on its left: first angle projection.
%                  The side is the one that shows more: the joint of a housing half, the
%                  flange of a shaft, the hub of a carrier
%     'back'       housing parts: the view from the other end, on the other side of the section.
%                  It is optional: gbd.cad.drw.layoutSheet draws it where the sheet has room
%     'section_B'  carriers with posts: the section between the plates, turned so that a post
%                  points up; housing halves with bores beside the plane of the main section: a
%                  partial section along the axis through them ('section_C' for the next ones)
%     'detail_Z'   housing halves with a ring gear: the groove of its snap ring, enlarged; Z, far
%                  from the letters of the sections and datums
%   Coordinates of a view are [h v] in mm of the part, the origin on its axis at z = 0.
%   Fields:
%     name, label_tr, label_en ('A-A', '' for a view from an end), main (true for one)
%     optional  true for a view a sheet can do without
%     type     'front' (a view from an end), 'section' or 'detail'; hv [Hx Hy Hz Vx Vy Vz], the directions of
%              h and v in the part
%     parent   the view a section is cut in, '' for none
%     offset   the distance [mm] of a cut along the axis from the axis, in the direction in which
%              the section is seen
%     clip     [v0 v1], the heights between which a partial section is drawn, [] for the others
%     box2     [h0 v0 h1 v1], the part of its parent a detail shows, [] for the others; its scale
%              is the next one of the series from four times that of the sheet
%     at       the height [mm] of a cut across the axis, NaN for the others
%     cut      the line of the cut in the parent, filled when the sheet is laid out
%     side     'right' or 'left' of the main view, 'free' for a view that need not line up
%     turn     deg by which a free view is turned against its place
%     outline  elements of gbd.cad.drw.prim with a field style: 'visible', 'thin' or 'centre'
%     hatch    cut faces, a cell of closed polygons [h v]
%     added    rows [h1 v1 h2 v2], the lines of the outline that are not in the model of CATIA
%     mask     boxes [h0 v0 h1 v1] that together cover the view
%     limits   rows [h1 v1 h2 v2]: where a seat ends on a cylinder that goes on, a thin line in
%              the cut wall
%     scale, origin, box   NaN and [] until the sheet is laid out
%
%   Gears are drawn by the usual convention: tip circle thick, pitch circle a centre line, the
%   root in the section only, the teeth not hatched. Assumption of the app: ISO 2203 was not
%   read.

if strcmp(part.kind, 'carrier') || strcmp(part.kind, 'housing')
    V = prismViews(part);
else
    V = turnedViews(part);
end
end

% ---------------------------------------------------------------- parts turned about the axis

function V = turnedViews(part)
prim = @gbd.cad.drw.prim;
seg = reshape(part.profile, 1, []);
rz = profilePolygon(seg);
G = part.gear;
teeth = [];
if ~isempty(G)
    s = part.surfaces(strcmp({part.surfaces.type}, 'gear_teeth'));
    teeth = [s.z0, s.z1];
end
[faces, holes] = turnedFaces(part);
lines = prim();
for e = seg
    q = fliplr(e.p);
    if all(abs(q(:, 2)) < 1e-9)
        continue                           % the axis of a solid part
    end
    for side = [1 -1]
        w = [1 side];
        if strcmp(e.type, 'line')
            lines = [lines, prim('line', q .* w)]; %#ok<AGROW>
        else
            c = fliplr(reshape(e.c, 1, []));
            v = (q - c) .* w;
            a = atan2d(v(:, 2), v(:, 1));
            if e.ccw == (side > 0)         % h and v are z and r: the way round is the other one
                a = flipud(a);
            end
            lines = [lines, prim('arc', c .* w, hypot(v(1, 1), v(1, 2)), a(1), a(2))]; %#ok<AGROW>
        end
    end
end
z = [min(rz(:, 2)), max(rz(:, 2))];
bores = innerSteps(rz);                    % the edges of the bores behind the cut: at a step the
r = [bores(1, 3); min(bores(1:end - 1, 3), bores(2:end, 3)); bores(end, 3)];      % smaller one
at = [bores(:, 1); bores(end, 2)];
for k = find(r > 1e-9).'
    lines = [lines, prim('line', [at(k), -r(k); at(k), r(k)])]; %#ok<AGROW>
end
for q = holes.'
    lines = [lines, prim('line', q([1 3; 2 2]).'), prim('line', q([1 3; 4 4]).')]; %#ok<AGROW>
end
section = styled(lines, 'visible');
if ~isempty(G)
    for r = [-1 1] / 2
        section = [section, styled(prim('line', [teeth.', [1; 1] * r * G.df]), 'visible'), ...
            styled(prim('line', [teeth.', [1; 1] * r * G.d]), 'centre')]; %#ok<AGROW>
    end
end
section = [section, styled(prim('line', [z.', [0; 0]]), 'centre')];
for q = holes.'
    section = [section, styled(prim('line', [q([1 3]), mean(q([2 4])) * [1; 1]]), 'centre')]; %#ok<AGROW>
end

A = viewRow('section_A', 'A-A', 'section', [0 0 1 0 1 0], 'main');
A.main = true;
A.parent = 'end';
A.outline = section;
A.hatch = faces;
steps = outerSteps(rz);
A.mask = [steps(:, 1), -steps(:, 3), steps(:, 2), steps(:, 3)];
for s = part.surfaces(isfinite([part.surfaces.d]) & ~ismember({part.surfaces.type}, {'bolt_hole', 'dowel_hole'}))
    for q = [s.z0, s.z1]
        k = find(steps(:, 1) < q - 1.5 & steps(:, 2) > q + 1.5, 1);
        if ~isempty(k) && ~any(abs(A.limits(:, 1) - q) < 1e-6) && steps(k, 3) > s.d / 2 - 1e-6
            in = bores(find(bores(:, 1) <= q & bores(:, 2) >= q, 1, 'last'), 3);
            A.limits = [A.limits; q, in, q, steps(k, 3); q, -in, q, -steps(k, 3)];
        end
    end
end

from = -1;
if any(strcmp({part.surfaces.type}, 'flange_face'))
    f = part.surfaces(strcmp({part.surfaces.type}, 'flange_face'));
    from = 1 - 2 * (f(1).z0 < mean(z));
end
E = viewRow('end', '', 'front', [from 0 0 0 1 0], sideOfView(from));
E.outline = styled(prim(), 'visible');
R = max(rz(:, 1));
for r = seenRadii(rz, from)
    E.outline = [E.outline, styled(prim('circle', [0 0], r), 'visible')];
end
F = part.features(ismember({part.features.name}, {'PropellerHoles', 'ScrewHoles'}));
if ~isempty(F)                             % the holes of a flange or a retaining ring on their circle
    c = F.args.circles .* [from 1 1];
    for q = c.'
        E.outline = [E.outline, styled(prim('circle', q(1:2).', q(3) / 2), 'visible')];
    end
    E.outline = [E.outline, styled(prim('circle', [0 0], hypot(c(1, 1), c(1, 2))), 'centre')];
end
F = part.features(startsWith({part.features.name}, 'Flat'));
if ~isempty(F)                             % the outside ends at straight edges
    out = strcmp({E.outline.type}, 'circle') & abs([E.outline.r] - R) < 1e-6;
    E.outline = [E.outline(~out), styled(flattened(R, F, from), 'visible')];
end
F = part.features(strcmp({part.features.name}, 'PinGrooves'));
if ~isempty(F)                             % the outside is broken by grooves along the axis
    out = strcmp({E.outline.type}, 'circle') & abs([E.outline.r] - R) < 1e-6;
    E.outline = [E.outline(~out), styled(grooved(R, F.args.circles .* [from 1 1]), 'visible')];
end
if ~isempty(G)
    E.outline = [E.outline, styled(prim('circle', [0 0], G.d / 2), 'centre')];
end
E.mask = strips(E.outline);
E.outline = [E.outline, crossAt([0 0], R)];
V = [A, E];
end

function p = grooved(R, c)
% A circle of the radius R with grooves of the circles c, rows [x y d], whose middles lie on it.
a = sort(mod(atan2d(c(:, 2), c(:, 1)), 360));
r = c(1, 3) / 2;
half = acosd(1 - r^2 / (2 * R^2));         % where the two circles meet
p = gbd.cad.drw.prim();
for k = 1:numel(a)
    next = a(mod(k, numel(a)) + 1) + 360 * (k == numel(a));
    m = R * [cosd(a(k)), sind(a(k))];
    ends = R * [cosd(a(k) + [half; -half]), sind(a(k) + [half; -half])] - m;
    t = atan2d(ends(:, 2), ends(:, 1));
    p = [p, gbd.cad.drw.prim('arc', [0 0], R, a(k) + half, next - half), ...
        gbd.cad.drw.prim('arc', m, r, t(1), t(1) + mod(t(2) - t(1), 360))]; %#ok<AGROW>
end
end

function p = flattened(R, F, from)
% A circle of the radius R with the straight edges that the pockets F cut.
prim = @gbd.cad.drw.prim;
p = prim();
arcs = zeros(0, 2);
for f = F
    e = f.args.outline(strcmp({f.args.outline.type}, 'line')).p .* [from 1];
    m = mean(e, 1);
    a = atan2d(m(2), m(1));
    half = acosd(norm(m) / R);
    p = [p, prim('line', R * [cosd(a - half), sind(a - half); cosd(a + half), sind(a + half)])]; %#ok<AGROW>
    arcs(end + 1, :) = mod([a - half, a + half], 360); %#ok<AGROW>
end
arcs = sortrows(arcs, 2);
for k = 1:size(arcs, 1)                    % from the end of one edge to the start of the next
    next = arcs(mod(k, size(arcs, 1)) + 1, 1);
    p = [p, prim('arc', [0 0], R, arcs(k, 2), arcs(k, 2) + mod(next - arcs(k, 2), 360))]; %#ok<AGROW>
end
end

function r = seenRadii(rz, from)
% The radii of the edges seen from one end: where the surface that is seen first jumps along
% the axis, by more than the chamfers and fillets of the rules.
JUMP = 1.5;                                % mm
r = uniquetol(rz(rz(:, 1) > 1e-9, 1), 1e-7).';
next = circshift(rz, -1);
    function z = first(x)
        z = Inf;
        over = (rz(:, 1) - x) .* (next(:, 1) - x) < 0;
        if any(over)
            q = rz(over, 2) + (x - rz(over, 1)) ./ (next(over, 1) - rz(over, 1)) .* (next(over, 2) - rz(over, 2));
            z = min(-from * q);
        end
    end
keep = false(size(r));
for k = 1:numel(r)
    a = first(r(k) - 1e-4);
    b = first(r(k) + 1e-4);
    keep(k) = isinf(a) ~= isinf(b) || abs(a - b) > JUMP;
end
r = r(keep);
end

% ---------------------------------------------------------------- plates, posts and walls

function V = prismViews(part)
BESIDE = 25;                               % mm of the part beside a bore in a partial section
prim = @gbd.cad.drw.prim;
isCarrier = strcmp(part.kind, 'carrier');
S = part.surfaces;
if isCarrier
    pins = vertcat(S(strcmp({S.type}, 'pin_bore')).center);
    turn = 90 - atan2d(pins(1, 2), pins(1, 1));
    from = 1;
    axes = [0 0; pins];
    d = [0; repmat(S(find(strcmp({S.type}, 'pin_bore'), 1)).d, size(pins, 1), 1)];
else
    seats = S(isfinite([S.d]) & ~ismember({S.type}, {'bolt_hole', 'dowel_hole'}));
    turn = 0;
    joint = S(strcmp({S.type}, 'joint_face')).z0;
    from = 1 - 2 * (joint < mean([S.z0]));
    centre = vertcat(seats.center);
    axes = uniquetol([0 0; centre], 1e-6, 'ByRows', true, 'DataScale', 1);
    d = zeros(size(axes, 1), 1);
    for k = 1:numel(d)                     % a cross of 10 mm at least
        d(k) = max([10, seats(hypot(centre(:, 1) - axes(k, 1), centre(:, 2) - axes(k, 2)) < 1e-5).d]);
    end
end
solid = solidOf(part, turn);
Q = [cosd(turn), sind(turn); -sind(turn), cosd(turn)];
axes = axes * Q;

A = lengthwise('section_A', 'A-A', 0);
A.side = 'main';
A.main = true;

V = [A, seenFrom('end', from)];
if ~isCarrier
    V = [V, seenFrom('back', -from)];
    F = part.features(startsWith({part.features.name}, 'ScrewHoles'));     % only it shows the ribs
    V(3).optional = isempty(F) && ~any(startsWith({part.features.name}, 'Rib_'));   % and these holes
    for f = F
        c = f.args.circles(:, 1:2) .* [V(3).hv(1) 1];
        m = gbd.cad.holeCircle(c);
        V(3).outline = [V(3).outline, styled(prim('circle', m, norm(c(1, :) - m)), 'centre')];
    end
end
if ~isCarrier                              % the bores beside the plane of the main section
    off = uniquetol(abs(axes(abs(axes(:, 1)) > 1e-6, 1)), 1e-6);
    for k = 1:numel(off)
        x = off(k) * (1 - 2 * ~any(abs(axes(:, 1) - off(k)) < 1e-5));
        letter = char('A' + k);
        V = [V, lengthwise(['section_' letter], [letter '-' letter], x)]; %#ok<AGROW>
    end
end

groove = part.features(strcmp({part.features.name}, 'RingGroove'));
if ~isempty(groove)
    g = groove(1).args;
    r = g.circles(3) / 2;
    w = part.params(strcmp({part.params.name}, 'ring_sleeve_d')).value / 2 - r;
    V = [V, enlarged(A, 'Z', [g.z0 - 8, -r - w - 3, g.z1 + 8, -r + 7])];
end

post = part.features(strcmp({part.features.name}, 'Post'));
if ~isempty(post)
    p = vertcat(post.args.outline.p);
    c = mean([min(p); max(p)]);
    b = turn + 90 - atan2d(c * Q(:, 2), c * Q(:, 1));
    solid = solidOf(part, b);
    zm = (post.args.z0 + post.args.z1) / 2;
    B = viewRow('section_B', 'B-B', 'section', [cosd(b), -sind(b), 0, sind(b), cosd(b), 0], 'free');
    B.parent = 'section_A';
    B.turn = mod(b - turn + 180, 360) - 180;
    B.at = zm;
    B.outline = styled(faceLines(solid, 1, zm), 'visible');
    B.mask = strips(B.outline);
    B.hatch = {};
    for s = solid(startsWith({solid.of}, 'Post'))
        B.hatch{end + 1} = profilePolygon(reshape(s.path, 1, []));
    end
    B.outline = [B.outline, styled(prim('circle', [0 0], hypot(c(1), c(2))), 'centre'), crossAt([0 0], max(B.mask(:, 3)))];
    V = [V, B];
end

    function E = seenFrom(name, from)
        % the view from one end, 1 from +Z
        E = viewRow(name, '', 'front', [from * cosd(turn), -from * sind(turn), 0, sind(turn), cosd(turn), 0], sideOfView(from));
        E.outline = styled(mirrored(faceLines(solid, from), from), 'visible');
        E.mask = strips(E.outline);
        if isCarrier
            E.outline = [E.outline, styled(prim('circle', [0 0], hypot(pins(1, 1), pins(1, 2))), 'centre')];
        end
        for j = 1:size(axes, 1)
            r = d(j) / 2;
            if isCarrier && hypot(axes(j, 1), axes(j, 2)) < 1e-6
                r = max(E.mask(:, 3));
            end
            E.outline = [E.outline, crossAt(axes(j, :) .* [from 1], r)];
        end
    end

    function L = lengthwise(name, label, x)
        % the section along the axis at the distance x beside it
        L = viewRow(name, label, 'section', [0 0 1 sind(turn) cosd(turn) 0], 'free');
        L.parent = 'end';
        L.offset = x;
        % the grooves of the ring's pins and the ribs behind the plane are left out, as the notes
        % on the sheet say; a rib in the plane is not hatched
        [edges, cells] = axialCut(asideOf(solid(~strcmp({solid.of}, 'PinGrooves') & ~startsWith({solid.of}, 'Rib_')), x));
        ribs = zeros(0, 4);
        if x == 0
            ribs = inPlaneRibs(part);
        end
        z = [min([solid.z0]), max([solid.z1])];
        torn = styled(prim(), 'thin');
        if x ~= 0                          % a part of the section: the bores with some wall round them
            in = abs(axes(:, 1) - x) < 1e-5;
            reach = d(in) / 2 + part.params(strcmp({part.params.name}, 'wall')).value + BESIDE;
            L.clip = [min(axes(in, 2) - reach), max(axes(in, 2) + reach)];
            [edges, cells, torn] = clipped(edges, cells, L.clip);
        end
        L.outline = [styled(linesOf([edges; ribs]), 'visible'), torn];
        for y = axes(abs(axes(:, 1) - x) < 1e-5, 2).'
            L.outline = [L.outline, styled(prim('line', [z(1) y; z(2) y]), 'centre')];
        end
        L.hatch = cell(1, size(cells, 1));
        for i = 1:size(cells, 1)
            q = cells(i, :);
            L.hatch{i} = q([1 2; 3 2; 3 4; 1 4]);
        end
        steps = ribs(:, 1) + (ribs(:, 3) - ribs(:, 1)) .* (0:8) / 8;         % a slope in steps
        cuts = uniquetol(sort([reshape(edges(:, [1 3]), 1, []), steps(:).']), 1e-9);
        for i = 1:numel(cuts) - 1
            m = (cuts(i) + cuts(i + 1)) / 2;
            in = edges(edges(:, 1) < m & edges(:, 3) > m, [2 4]);
            for q = ribs.'
                if (m - q(1)) * (m - q(3)) < 0
                    y = q(2) + (cuts([i, i + 1]) - q(1)) / (q(3) - q(1)) * (q(4) - q(2));
                    in = [in; y]; %#ok<AGROW>
                end
            end
            if ~isempty(in)
                L.mask(end + 1, :) = [cuts(i), min(in(:)), cuts(i + 1), max(in(:))];
            end
        end
        if isCarrier
            return
        elseif x ~= 0
            q = vertcat(torn.p);           % with the kinks of the lines where it is broken off
            L.mask = [z(1), min(q(:, 2)), z(2), max(q(:, 2))];
        end
        w = part.params(find(ismember({part.params.name}, {'wall', 'boss_t'}), 1, 'last')).value;      % round the bores
        for q = seats(abs(centre(:, 1) - x) < 1e-5)    % two bearings side by side in one bore
            for o = seats(abs([seats.z0] - q.z1) < 1e-6 & abs([seats.d] - q.d) < 1e-6)
                if norm(o.center - q.center) < 1e-6
                    y = q.center(2) + [-1 -1 1 1] .* (q.d / 2 + [w 0 0 w]);
                    L.limits = [L.limits; q.z1, y(1), q.z1, y(2); q.z1, y(3), q.z1, y(4)];
                end
            end
        end
    end
end

function v = enlarged(A, letter, box)
% The box [h0 v0 h1 v1] of the view A as a view of its own.
v = viewRow(['detail_' letter], letter, 'detail', A.hv, 'free');
v.parent = A.name;
v.box2 = box;
lines = A.outline(strcmp({A.outline.type}, 'line') & strcmp({A.outline.style}, 'visible'));
for e = lines
    q = lineInBox(reshape(e.p.', 1, 4), box);
    if ~isempty(q)
        v.outline = [v.outline, styled(gbd.cad.drw.prim('line', reshape(q, 2, 2).'), 'visible')];
    end
end
v.outline = [v.outline, styled(gbd.cad.drw.prim('line', box([1 2; 3 2; 3 4; 1 4; 1 2])), 'thin')];
for k = 1:numel(A.hatch)
    q = A.hatch{k};                        % the cut faces of a housing are upright rectangles
    q = [max(min(q), box(1:2)), min(max(q), box(3:4))];
    if all(q(3:4) - q(1:2) > 1e-9)
        v.hatch{end + 1} = q([1 2; 3 2; 3 4; 1 4]);
    end
end
v.mask = box;
end

function [E, C, torn] = clipped(E, C, y)
% The edges E and cut faces C of a section between the heights y, and the thin lines with a kink
% where it is broken off.
torn = gbd.cad.drw.prim();
z = [min(E(:, [1 3]), [], 'all'), max(E(:, [1 3]), [], 'all')];
for side = 1:2
    for q = tornLine(z, y(side)).'
        torn = [torn, gbd.cad.drw.prim('line', reshape(q, 2, 2).')]; %#ok<AGROW>
    end
end
torn = styled(torn, 'thin');
E(:, [2 4]) = min(max(E(:, [2 4]), y(1)), y(2));
E = E(abs(E(:, 2) - E(:, 4)) > 1e-9 | E(:, 2) > y(1) + 1e-9 & E(:, 2) < y(2) - 1e-9, :);
C(:, [2 4]) = min(max(C(:, [2 4]), y(1)), y(2));
C = C(C(:, 4) - C(:, 2) > 1e-9, :);
end

function p = linesOf(rows)
p = gbd.cad.drw.prim();
for q = rows.'
    p = [p, gbd.cad.drw.prim('line', reshape(q, 2, 2).')]; %#ok<AGROW>
end
end

function p = mirrored(p, from)
% The elements as seen from the other end: x turned round.
if from > 0
    return
end
for k = 1:numel(p)
    p(k).p = p(k).p .* [-1 1];
    if strcmp(p(k).type, 'arc')
        [p(k).a0, p(k).a1] = deal(mod(180 - p(k).a1, 360), mod(180 - p(k).a1, 360) + p(k).a1 - p(k).a0);
    end
end
end

