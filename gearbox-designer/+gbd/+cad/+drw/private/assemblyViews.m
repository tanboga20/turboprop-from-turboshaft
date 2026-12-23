function [V, places, turned] = assemblyViews(P)
%ASSEMBLYVIEWS The views of the whole gearbox and where each part shows in them.
%   [V, places, turned] = assemblyViews(P): P the part plan of a whole design. V as
%   gbd.cad.drw.viewsOf gives the views of a part, in the coordinates of the assembly:
%     'section_A'  the plane through the output axis and the input axis (x = 0)
%     'end'        the housing and the propeller flange as the propeller sees them
%     'section_B'  part of the plane parallel to it through the axes beside it, as in M3
%   A part is drawn where a plane cuts it; what lies behind is left out, but for the bearing seats
%   that stand out of the housing there: section A has the length of the housing. places has an element
%   for each part and view: id, view and point, rows [h v] inside the part, the best one first.
%   Bolts, dowels, pins and snap rings (smallParts) have the ids of P.layout.hardware. turned: the ids of the
%   carriers whose stage is drawn turned about the axis, so that a planet stands in the plane.

prim = @gbd.cad.drw.prim;
[P.parts, turned] = turnedStages(P.parts);
places = struct('id', {}, 'view', {}, 'point', {});
A = section('section_A', 'A-A', 0, []);
A.side = 'main';
A.main = true;

% ---- the end view: the outside of the housing with the propeller shaft in front of it
solid = [];
for p = P.parts(strcmp({P.parts.kind}, 'housing') | strcmp({P.parts.id}, 'prop_shaft'))
    s = solidOf(p, 0);
    for k = 1:numel(s)
        [s(k).z0, s(k).z1] = deal(s(k).z0 + p.instances(1).t(3), s(k).z1 + p.instances(1).t(3));
    end
    solid = [solid, reshape(s, 1, [])]; %#ok<AGROW>
end
E = viewRow('end', '', 'front', [1 0 0 0 1 0], sideOfView(1));
E.outline = styled(faceLines(solid, 1), 'visible');
E.mask = strips(E.outline);
xy = uniquetol(vertcat(P.layout.axes.xy), 1e-6, 'ByRows', true, 'DataScale', 1);
rings = E.outline(strcmp({E.outline.type}, 'circle'));
for c = xy.'
    r = [0, rings(arrayfun(@(e) norm(e.p.' - c) < 1e-5, rings)).r];
    if norm(c) < 1e-6
        r = max(E.mask(:, 3));
    end
    if max(r) > 0                          % an axis no edge is seen about gets no cross
        E.outline = [E.outline, crossAt(c.', max(r))];
    end
end
V = [A, E];

% ---- the axes beside the plane: as much of a second plane as the parts on them need
off = uniquetol(xy(xy(:, 1) > 1e-6, 1), 1e-6).';
for k = 1:numel(off)
    in = abs(xy(:, 1) - off(k)) < 1e-5;
    reach = 0;
    for p = P.parts(~strcmp({P.parts.kind}, 'housing'))
        for q = reshape(p.instances, 1, [])
            if abs(q.t(1) - off(k)) < 1e-5 && any(abs(xy(in, 2) - q.t(2)) < 1e-5)
                b = gbd.cad.partBox(p);
                reach = max([reach, abs(b([1 2 4 5]))]);
            end
        end
    end
    reach = reach + 3 * gbd.cad.rule('housing_wall') + 10;
    letter = char('A' + k);
    V = [V, section(['section_' letter], [letter '-' letter], off(k), [min(xy(in, 2)) - reach, max(xy(in, 2)) + reach])]; %#ok<AGROW>
end

    function v = section(name, label, x, clip)
        % the cut faces of all parts in the plane at x, between the heights clip
        v = viewRow(name, label, 'section', [0 0 1 0 1 0], 'free');
        small = [];
        if x == 0
            small = smallParts(P);
        end
        gone = zeros(0, 4);                % where these stand in place of the parts
        if ~isempty(small)
            gone = [gone; vertcat(small([small.filled]).boxes)];
        end
        v.parent = 'end';
        v.offset = x;
        v.clip = clip;
        [lines, thin, centre] = deal(zeros(0, 4));
        axis = zeros(0, 3);                % heights of the axes with the span of their parts
        ahead = zeros(0, 4);               % boxes that together cover what is cut
        for part = P.parts
            pieces = zeros(0, 3);          % points in the part with the area they stand for
            for q = reshape(part.instances, 1, [])
                F = partSections(part, q.t, x);
                isBearing = strcmp(part.kind, 'bearing');
                for f = F
                    if ~isempty(clip)
                        f.face = band(f.face, clip);
                        f.lines = cutLines(f.lines, clip);
                    end
                    lines = [lines; f.lines]; %#ok<AGROW>
                    if isempty(f.face)
                        continue
                    end
                    if isBearing           % a box with a cross
                        b = [min(f.face), max(f.face)];
                        [c, r] = deal((b(1:2) + b(3:4)) / 2, 0.3 * min(b(3:4) - b(1:2)));
                        lines = [lines; c - [r 0], c + [r 0]; c - [0 r], c + [0 r]]; %#ok<AGROW>
                        pieces = [pieces; insideOf(f.face)]; %#ok<AGROW>
                    elseif ~f.teeth
                        for face = cutOut(f.face, gone)
                            v.hatch{end + 1} = face{1};
                            v.hatchStyle(end + 1, :) = hatchOf(part);
                            pieces = [pieces; insideOf(face{1})]; %#ok<AGROW>
                        end
                    end
                end
                if strcmp(part.kind, 'housing')
                    for f = F(~cellfun(@isempty, {F.face}))
                        ahead(end + 1, :) = [min(f.face), max(f.face)]; %#ok<AGROW>
                    end
                elseif ~isempty(F)
                    ahead = [ahead; covered(vertcat(F.lines), [])]; %#ok<AGROW>
                end
                if ~isempty(F) && ~strcmp(part.kind, 'housing') && abs(q.t(1) - x) < 1e-6
                    z = vertcat(F.face);
                    axis(end + 1, :) = [q.t(2), min(z(:, 1)), max(z(:, 1))]; %#ok<AGROW>
                    if ~isempty(part.gear)
                        s = part.surfaces(strcmp({part.surfaces.type}, 'gear_teeth'));
                        for r = [-1 1] * part.gear.d / 2
                            centre(end + 1, :) = [q.t(3) + s.z0, q.t(2) + r, q.t(3) + s.z1, q.t(2) + r]; %#ok<AGROW>
                        end
                    end
                end
            end
            if ~isempty(pieces)
                [~, order] = sort(pieces(:, 3), 'descend');
                keep = pieces(order, 3) > 0.15 * pieces(order(1), 3);
                places(end + 1) = struct('id', part.id, 'view', name, 'point', pieces(order(keep), 1:2)); %#ok<AGROW>
            end
        end
        if isempty(clip)
            lines = [lines; seatsBehind(P.parts, ahead)];
        end
        for y = uniquetol(axis(:, 1), 1e-6, 'DataScale', 1).'
            on = abs(axis(:, 1) - y) < 1e-5;
            centre(end + 1, :) = [min(axis(on, 2)), y, max(axis(on, 3)), y]; %#ok<AGROW>
        end
        for box = gone.'
            lines = outside(lines, box.');
        end
        model = size(lines, 1);
        for q = reshape(small, 1, [])
            for box = q.boxes.'
                lines = [lines; box([1 2 3 2]).'; box([3 2 3 4]).'; box([3 4 1 4]).'; box([1 4 1 2]).']; %#ok<AGROW>
            end
            c = (q.boxes(:, 1:2) + q.boxes(:, 3:4)) / 2;
            if q.filled                    % the thicker end of a bolt, the middle of a pin
                c = c(1, :);
            end
            places(end + 1) = struct('id', q.id, 'view', name, 'point', c); %#ok<AGROW>
        end
        v.added = lines(model + 1:end, :);
        z = [min(lines(:, [1 3]), [], 'all'), max(lines(:, [1 3]), [], 'all')];
        if ~isempty(clip)                  % where the rest is broken off
            centre = cutLines(centre, clip);
            for y = clip
                thin = [thin; tornLine(z, y)]; %#ok<AGROW>
            end
        end
        v.outline = [styled(linePrims(lines), 'visible'), styled(linePrims(thin), 'thin'), styled(linePrims(centre), 'centre')];
        v.mask = covered(lines, thin);
    end

    function p = linePrims(q)
        p = prim();
        for row = q.'
            p = [p, prim('line', reshape(row, 2, 2).')]; %#ok<AGROW>
        end
    end
end

% ---------------------------------------------------------------- stages and hatches

function [parts, turned] = turnedStages(parts)
% The planets, pins, rollers and the carrier of a stage without a planet above or below the
% axis, turned together until one stands there.
turned = {};
for k = find(strcmp({parts.kind}, 'carrier'))
    tag = parts(k).id(numel('carrier') + 1:end);
    group = find(ismember({parts.id}, strcat({'planet', 'planet_pin', 'planet_rollers'}, tag)));
    if isempty(group)
        continue
    end
    t = vertcat(parts(group(1)).instances.t);
    a = atan2d(t(:, 2), t(:, 1));
    need = mod([90 - a; -90 - a] + 180, 360) - 180;
    [~, i] = min(abs(need));
    if abs(need(i)) < 1e-6
        continue
    end
    turned{end + 1} = parts(k).id; %#ok<AGROW>
    Q = [cosd(need(i)), sind(need(i)); -sind(need(i)), cosd(need(i))];
    for g = group
        for j = 1:numel(parts(g).instances)
            parts(g).instances(j).t(1:2) = parts(g).instances(j).t(1:2) * Q;
        end
    end
    for j = 1:numel(parts(k).features)
        parts(k).features(j) = turnedFeature(parts(k).features(j), Q);
    end
end
end

function f = turnedFeature(f, Q)
if isfield(f.args, 'circles') && ~isempty(f.args.circles)
    f.args.circles(:, 1:2) = f.args.circles(:, 1:2) * Q;
end
if isfield(f.args, 'outline')
    for i = 1:numel(f.args.outline)
        f.args.outline(i).p = f.args.outline(i).p * Q;
        if strcmp(f.args.outline(i).type, 'arc')
            f.args.outline(i).c = reshape(f.args.outline(i).c, 1, []) * Q;
        end
    end
end
end

function h = hatchOf(part)
% The hatch [angle gap] of a part, so that parts that touch differ.
C = {'housing_rear', 45, 3.5; 'housing_mid', 135, 2.2; 'housing_front', 135, 3.5; 'ring', 45, 2; ...
    'carrier', 135, 2.6; 'planet', 45, 1.8; 'planet_pin', 135, 1.6; 'sun', 45, 1.8; 'pinion', 45, 2; ...
    'gear', 135, 2; 'idler_gear', 135, 2; 'idler_pinion', 45, 2; 'shaft', 45, 2.4};
k = strcmp(C(:, 1), regexprep(part.id, '\d$', ''));
if ~any(k)
    k = strcmp(C(:, 1), part.kind);
end
h = [135, 1.8];
if any(k)
    h = [C{find(k, 1), 2:3}];
end
end

% ---------------------------------------------------------------- polygons and lines

function q = band(q, y)
% The part of a polygon between two heights.
for side = 1:2
    sign = 3 - 2 * side;                   % above the first, below the second one
    d = sign * (q(:, 2) - y(side));
    n = size(q, 1);
    out = zeros(0, 2);
    for k = 1:n
        j = mod(k, n) + 1;
        if d(k) >= 0
            out(end + 1, :) = q(k, :); %#ok<AGROW>
        end
        if d(k) * d(j) < 0
            out(end + 1, :) = q(k, :) + d(k) / (d(k) - d(j)) * (q(j, :) - q(k, :)); %#ok<AGROW>
        end
    end
    q = out;
end
if size(q, 1) < 3 || polyarea(q(:, 1), q(:, 2)) < 1e-6
    q = [];
end
end

function L = outside(L, box)
% Lines along the axes [h1 v1 h2 v2] without what lies inside a box.
out = zeros(0, 4);
for q = L.'
    k = 1 + (abs(q(1) - q(3)) < 1e-9);     % the direction it runs in, and its place across that
    at = q(3 - k);
    if abs(q(3 - k) - q(5 - k)) > 1e-9 || at <= box(3 - k) + 1e-6 || at >= box(5 - k) - 1e-6
        out(end + 1, :) = q; %#ok<AGROW>
        continue
    end
    s = sort(q([k, k + 2])).';
    for t = [s(1), min(s(2), box(k)); max(s(1), box(k + 2)), s(2)].'
        if t(2) - t(1) > 1e-9
            row = [at at at at];
            row([k, k + 2]) = t;
            out(end + 1, :) = row; %#ok<AGROW>
        end
    end
end
L = out;
end

function L = seatsBehind(parts, ahead)
% The edges [h1 v1 h2 v2] of the bearing seats behind the plane x = 0, as far as they stand out of
% the housing and nothing in the boxes ahead hides them. The seats before the plane are cut away.
L = zeros(0, 4);
[shell, seats] = deal(zeros(0, 2), zeros(0, 4));
for p = parts(strcmp({parts.kind}, 'housing'))
    z = p.instances(1).t(3);
    for s = solidOf(p, 0)
        if startsWith(s.of, 'Shell')
            shell(end + 1, :) = z + [s.z0, s.z1]; %#ok<AGROW>
        elseif startsWith(s.of, 'Boss_') && s.discs(1) > 1e-6
            seats(end + 1, :) = [z + [s.z0, s.z1], s.discs(2) + s.discs(3) / 2 * [-1 1]]; %#ok<AGROW>
        end
    end
end
wall = [min(shell(:)), max(shell(:))];
for s = seats.'
    for q = [s(1), min(s(2), wall(1)), s(1); max(s(1), wall(2)), s(2), s(2)].'     % from, to, the free end
        if q(2) - q(1) > 1e-6
            L = [L; q(1) s(3) q(2) s(3); q(1) s(4) q(2) s(4); q(3) s(3) q(3) s(4)]; %#ok<AGROW>
        end
    end
end
for box = ahead.'
    L = outside(L, box.');
end
end

function L = cutLines(L, y)
% The parts of lines [h1 v1 h2 v2] between two heights.
for k = size(L, 1):-1:1
    [a, b] = deal(L(k, 1:2), L(k, 3:4));
    if a(2) > b(2)
        [a, b] = deal(b, a);
    end
    if b(2) < y(1) || a(2) > y(2)
        L(k, :) = [];
        continue
    end
    v = b - a;
    if a(2) < y(1)
        a = a + v * (y(1) - a(2)) / v(2);
    end
    if b(2) > y(2)
        b = b - v * (b(2) - y(2)) / v(2);
    end
    L(k, :) = [a, b];
end
end

function p = insideOf(q)
% A point inside a polygon, in the middle of its thickest upright strip, and the area [mm²] of
% that strip.
x = uniquetol(sort(q(:, 1)), 1e-9);
p = [mean(q, 1), 0];
next = circshift(q, -1);
for k = 1:numel(x) - 1
    m = (x(k) + x(k + 1)) / 2;
    over = (q(:, 1) - m) .* (next(:, 1) - m) < 0;
    y = sort(q(over, 2) + (m - q(over, 1)) ./ (next(over, 1) - q(over, 1)) .* (next(over, 2) - q(over, 2)));
    for j = 1:2:numel(y) - 1
        a = (x(k + 1) - x(k)) * (y(j + 1) - y(j));
        if a > p(3)
            p = [m, (y(j) + y(j + 1)) / 2, a];
        end
    end
end
end

function m = covered(L, torn)
% Boxes that together cover a view: its lowest and highest line between two neighbouring places;
% one box for a view that is broken off at the lines torn.
z = uniquetol(sort(reshape(L(:, [1 3]), [], 1)), 1e-6, 'DataScale', 1);
m = zeros(0, 4);
[lo, hi] = deal(min(L(:, [1 3]), [], 2), max(L(:, [1 3]), [], 2));
for k = 1:numel(z) - 1
    at = (z(k) + z(k + 1)) / 2;
    in = lo < at & hi > at;
    if any(in)
        y = L(in, [2 4]);
        m(end + 1, :) = [z(k), min(y(:)), z(k + 1), max(y(:))]; %#ok<AGROW>
    end
end
if ~isempty(torn)
    y = torn(:, [2 4]);
    m = [min(m(:, 1)), min(y(:)), max(m(:, 3)), max(y(:))];
end
end
