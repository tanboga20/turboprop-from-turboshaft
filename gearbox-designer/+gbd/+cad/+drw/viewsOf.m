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
%     'section_B'  carriers with posts: the section between the plates, turned so that a post
%                  points up; housing halves with bores beside the plane of the main section: a
%                  partial section along the axis through them ('section_C' for the next ones)
%   Coordinates of a view are [h v] in mm of the part, the origin on its axis at z = 0.
%   Fields:
%     name, label_tr, label_en ('A-A', '' for the end view), main (true for one)
%     type     'front' (the end view) or 'section'; hv [Hx Hy Hz Vx Vy Vz], the directions of
%              h and v in the part
%     parent   the view a section is cut in, '' for none
%     offset   the distance [mm] of a cut along the axis from the axis, in the direction in which
%              the section is seen
%     clip     [v0 v1], the heights between which a partial section is drawn, [] for the others
%     at       the height [mm] of a cut across the axis, NaN for the others
%     cut      the line of the cut in the parent, filled when the sheet is laid out
%     side     'right' or 'left' of the main view, 'free' for a view that need not line up
%     turn     deg by which a free view is turned against its place
%     outline  elements of gbd.cad.drw.prim with a field style: 'visible', 'thin' or 'centre'
%     hatch    cut faces, a cell of closed polygons [h v]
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
rz = polygonOf(seg);
G = part.gear;
flat = rz;                                 % the cut face: up to the root circle in the teeth
teeth = [];
if ~isempty(G)
    s = part.surfaces(strcmp({part.surfaces.type}, 'gear_teeth'));
    teeth = [s.z0, s.z1];
    in = flat(:, 2) > teeth(1) - 1e-6 & flat(:, 2) < teeth(2) + 1e-6;
    if G.internal
        flat(in, 1) = max(flat(in, 1), G.df / 2);
    else
        flat(in, 1) = min(flat(in, 1), G.df / 2);
    end
end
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
ri = min(rz(:, 1));
if ri > 1e-9                               % the edges of the bore behind the cut
    for e = seg
        if abs(e.p(1, 2) - e.p(2, 2)) < 1e-9 && min(e.p(:, 1)) < ri + 1e-9
            lines = [lines, prim('line', [e.p(1, 2), -ri; e.p(1, 2), ri])]; %#ok<AGROW>
        end
    end
end
section = styled(lines, 'visible');
if ~isempty(G)
    for r = [-1 1] / 2
        section = [section, styled(prim('line', [teeth.', [1; 1] * r * G.df]), 'visible'), ...
            styled(prim('line', [teeth.', [1; 1] * r * G.d]), 'centre')]; %#ok<AGROW>
    end
end
section = [section, styled(prim('line', [z.', [0; 0]]), 'centre')];

A = view('section_A', 'A-A', 'section', [0 0 1 0 1 0], 'main');
A.main = true;
A.parent = 'end';
A.outline = section;
A.hatch = {fliplr(flat), fliplr(flat) .* [1 -1]};
steps = outerSteps(rz);
A.mask = [steps(:, 1), -steps(:, 3), steps(:, 2), steps(:, 3)];
for s = part.surfaces(isfinite([part.surfaces.d]))
    for q = [s.z0, s.z1]
        k = find(steps(:, 1) < q - 1.5 & steps(:, 2) > q + 1.5, 1);
        if ~isempty(k) && ~any(abs(A.limits(:, 1) - q) < 1e-6) && steps(k, 3) > s.d / 2 - 1e-6
            A.limits = [A.limits; q, ri, q, steps(k, 3); q, -ri, q, -steps(k, 3)];
        end
    end
end

from = -1;
if any(strcmp({part.surfaces.type}, 'flange_face'))
    f = part.surfaces(strcmp({part.surfaces.type}, 'flange_face'));
    from = 1 - 2 * (f(1).z0 < mean(z));
end
E = view('end', '', 'front', [from 0 0 0 1 0], sideOf(from));
E.outline = styled(prim(), 'visible');
R = max(rz(:, 1));
for r = seenRadii(rz, from)
    E.outline = [E.outline, styled(prim('circle', [0 0], r), 'visible')];
end
if ~isempty(G)
    E.outline = [E.outline, styled(prim('circle', [0 0], G.d / 2), 'centre')];
end
E.outline = [E.outline, crossAt([0 0], R)];
E.mask = [-R -R R R];
V = [A, E];
end

function rz = polygonOf(seg)
% The corners of a profile, its arcs in steps of 15°.
rz = zeros(0, 2);
for e = seg
    rz(end + 1, :) = e.p(1, :); %#ok<AGROW>
    if strcmp(e.type, 'arc')
        v = e.p - reshape(e.c, 1, []);
        a = atan2d(v(:, 2), v(:, 1));
        sweep = mod(a(2) - a(1), 360);
        if ~e.ccw
            sweep = sweep - 360;
        end
        n = ceil(abs(sweep) / 15);
        t = a(1) + sweep * (1:n - 1).' / n;
        rz = [rz; reshape(e.c, 1, []) + hypot(v(1, 1), v(1, 2)) * [cosd(t), sind(t)]]; %#ok<AGROW>
    end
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
    seats = S(isfinite([S.d]));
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

E = view('end', '', 'front', [from * cosd(turn), -from * sind(turn), 0, sind(turn), cosd(turn), 0], sideOf(from));
E.outline = styled(mirrored(faceLines(solid, from), from), 'visible');
box = gbd.cad.drw.bounds(E.outline);
E.mask = box;
if isCarrier
    a = hypot(pins(1, 1), pins(1, 2));
    E.outline = [E.outline, styled(prim('circle', [0 0], a), 'centre')];
end
for k = 1:size(axes, 1)
    r = d(k) / 2;
    if isCarrier && hypot(axes(k, 1), axes(k, 2)) < 1e-6
        r = box(3);
    end
    E.outline = [E.outline, crossAt(axes(k, :) .* [from 1], r)];
end
V = [A, E];
if ~isCarrier                              % the bores beside the plane of the main section
    off = uniquetol(abs(axes(abs(axes(:, 1)) > 1e-6, 1)), 1e-6);
    for k = 1:numel(off)
        x = off(k) * (1 - 2 * ~any(abs(axes(:, 1) - off(k)) < 1e-5));
        letter = char('A' + k);
        V = [V, lengthwise(['section_' letter], [letter '-' letter], x)]; %#ok<AGROW>
    end
end

post = part.features(strcmp({part.features.name}, 'Post'));
if ~isempty(post)
    p = vertcat(post.args.outline.p);
    c = mean([min(p); max(p)]);
    b = turn + 90 - atan2d(c * Q(:, 2), c * Q(:, 1));
    solid = solidOf(part, b);
    zm = (post.args.z0 + post.args.z1) / 2;
    B = view('section_B', 'B-B', 'section', [cosd(b), -sind(b), 0, sind(b), cosd(b), 0], 'free');
    B.parent = 'section_A';
    B.turn = mod(b - turn + 180, 360) - 180;
    B.at = zm;
    B.outline = styled(faceLines(solid, 1, zm), 'visible');
    B.mask = gbd.cad.drw.bounds(B.outline);
    B.hatch = {};
    for s = solid(startsWith({solid.of}, 'Post'))
        B.hatch{end + 1} = polygonOf(reshape(s.path, 1, []));
    end
    B.outline = [B.outline, styled(prim('circle', [0 0], hypot(c(1), c(2))), 'centre'), crossAt([0 0], B.mask(3))];
    V = [V, B];
end

    function L = lengthwise(name, label, x)
        % the section along the axis at the distance x beside it
        L = view(name, label, 'section', [0 0 1 sind(turn) cosd(turn) 0], 'free');
        L.parent = 'end';
        L.offset = x;
        [edges, cells] = axialCut(aside(solid, x));
        z = [min([solid.z0]), max([solid.z1])];
        torn = styled(prim(), 'thin');
        if x ~= 0                          % a part of the section: the bores with some wall round them
            in = abs(axes(:, 1) - x) < 1e-5;
            reach = d(in) / 2 + part.params(strcmp({part.params.name}, 'wall')).value + BESIDE;
            L.clip = [min(axes(in, 2) - reach), max(axes(in, 2) + reach)];
            [edges, cells, torn] = clipped(edges, cells, L.clip);
        end
        L.outline = [styled(linesOf(edges), 'visible'), torn];
        for y = axes(abs(axes(:, 1) - x) < 1e-5, 2).'
            L.outline = [L.outline, styled(prim('line', [z(1) y; z(2) y]), 'centre')];
        end
        L.hatch = cell(1, size(cells, 1));
        for i = 1:size(cells, 1)
            q = cells(i, :);
            L.hatch{i} = q([1 2; 3 2; 3 4; 1 4]);
        end
        cuts = uniquetol(sort(reshape(edges(:, [1 3]), 1, [])), 1e-9);
        for i = 1:numel(cuts) - 1
            m = (cuts(i) + cuts(i + 1)) / 2;
            in = edges(edges(:, 1) < m & edges(:, 3) > m, [2 4]);
            if ~isempty(in)
                L.mask(end + 1, :) = [cuts(i), min(in(:)), cuts(i + 1), max(in(:))];
            end
        end
        if isCarrier
            return
        elseif x ~= 0
            L.mask = [z(1), L.clip(1), z(2), L.clip(2)];
        end
        w = part.params(strcmp({part.params.name}, 'wall')).value;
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

function [E, C, torn] = clipped(E, C, y)
% The edges E and cut faces C of a section between the heights y, and the thin broken lines
% where it is torn off.
torn = styled(gbd.cad.drw.prim(), 'thin');
for side = 1:2
    for q = C(C(:, 2) < y(side) & C(:, 4) > y(side), :).'
        w = q(3) - q(1);
        t = [-0.3 0.2 0.4 0.6 0.8 1.3].';
        torn = [torn, styled(gbd.cad.drw.prim('line', [q(1) + t * min(w, 30) + (t > 0.5) * max(w - 30, 0), ...
            y(side) + min(w, 30) * [0 0 0.12 -0.12 0 0].']), 'thin')]; %#ok<AGROW>
    end
end
E(:, [2 4]) = min(max(E(:, [2 4]), y(1)), y(2));
E = E(abs(E(:, 2) - E(:, 4)) > 1e-9 | E(:, 2) > y(1) + 1e-9 & E(:, 2) < y(2) - 1e-9, :);
C(:, [2 4]) = min(max(C(:, [2 4]), y(1)), y(2));
C = C(C(:, 4) - C(:, 2) > 1e-9, :);
end

function S = aside(S, x)
% The solid moved by -x, so that the plane at x becomes that of the axis.
if x == 0
    return
end
for k = 1:numel(S)
    if ~isempty(S(k).discs)
        S(k).discs(:, 1) = S(k).discs(:, 1) - x;
    end
    for i = 1:numel(S(k).path)
        S(k).path(i).p(:, 1) = S(k).path(i).p(:, 1) - x;
        if strcmp(S(k).path(i).type, 'arc')
            S(k).path(i).c(1) = S(k).path(i).c(1) - x;
        end
    end
end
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

% ---------------------------------------------------------------- small helpers

function v = view(name, label, type, hv, side)
v = struct('name', name, 'label_tr', label, 'label_en', label, 'type', type, 'main', false, 'hv', hv, ...
    'parent', '', 'cut', [], 'side', side, 'turn', 0, 'offset', 0, 'clip', [], 'at', NaN, 'outline', [], 'hatch', {{}}, ...
    'mask', zeros(0, 4), 'limits', zeros(0, 4), 'scale', NaN, 'origin', [NaN NaN], 'box', []);
end

function s = sideOf(from)
sides = {'right', 'left'};
s = sides{1 + (from > 0)};
end

function p = styled(p, style)
if isempty(p)
    names = [fieldnames(gbd.cad.drw.prim()); {'style'}];
    p = cell2struct(cell(numel(names), 1, 0), names, 1);
    return
end
[p.style] = deal(style);
end

function p = crossAt(c, r)
% The centre lines of a circle of the radius r about c.
p = styled([gbd.cad.drw.prim('line', c + [-r 0; r 0]), gbd.cad.drw.prim('line', c + [0 -r; 0 r])], 'centre');
end
