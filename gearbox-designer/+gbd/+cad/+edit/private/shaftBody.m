function B = shaftBody(E)
%SHAFTBODY The profile and the operations of a shaft body.
%   B = shaftBody(E) for a list whose geometry gbd.cad.edit.check finds no error in:
%     blank    closed profile (r, z) of the steps with their chamfers, fillets and the bore,
%              the path of gbd.cad.part.shaft
%     profile  the same with the grooves, reliefs and centre holes
%     dV       the volume each item adds or, below zero, takes away [mm³]; their sum is the
%              volume of the body, without tooth spaces
%     cuts     features (name, type, body, count, args) of the operations, one per item
%   A relief takes the place of the fillet in its corner. The volume of a keyway and of a
%   cross hole is that of the material between the cutter and the bore, by a numerical
%   integral over the width (relative tolerance 1e-12).
%
%   args of the operations, with item (its id) and dV_mm3:
%     'Groove' (a cut turned about Z)   profile, closed (r, z); it reaches 1 mm beyond the
%         surface it is cut from
%     'Pocket' of a keyway or cross hole   sketch, a closed path [t z] in the plane whose
%         normal is the radius at angle_deg, t in the direction in which the angle grows; the
%         pocket runs along that radius from r0 to r1

OVER = 1;
S = shaftSteps(E);
items = E.items;
dV = zeros(1, numel(items));
dV(S.k) = pi * S.R.^2 .* (S.z1 - S.z0);
dV(strcmp({items.type}, 'bore')) = -pi * S.ri^2 * (S.z1(end) - S.z0(1));
cuts = struct('name', {}, 'type', {}, 'body', {}, 'count', {}, 'args', {});
for k = 1:numel(items)
    I = items(k);
    j = find(strcmp({items(S.k).id}, I.on), 1);
    switch I.type
        case 'chamfer'
            [R, z, up] = cornerPoint(S, j, I.side);
            dV(k) = -revolved([R, z; R - I.c, z; R, z + up * I.c]);
        case 'fillet'
            if isempty(itemAt(S, items, 'relief', j, I.side))
                [R, z, up] = cornerPoint(S, j, I.side);
                dV(k) = revolved(rootFillet(R, z, up, I.r));
            end
        case 'groove'
            z = S.z0(j) + [I.z, I.z + I.L];
            cut = polygon([I.d / 2, z(1); S.R(j), z(1); S.R(j), z(2); I.d / 2, z(2)]);
            dV(k) = -revolved(cut);
            cuts(end + 1) = cutFeature('Groove', 'Groove', I, dV(k), ...
                struct('profile', drawnOut(cut, 1, S.R(j), OVER))); %#ok<AGROW>
        case 'relief'
            [R, z, up] = cornerPoint(S, j, I.side);
            path = reliefPath(I, R, z, up);
            cut = [edge([R, z], path(1).p(1, :)), path, edge(path(end).p(2, :), [R, z])];
            dV(k) = -revolved(cut);
            cuts(end + 1) = cutFeature('Relief', 'Groove', I, dV(k), ...
                struct('profile', drawnOut(cut, 1, R, OVER))); %#ok<AGROW>
        case 'centre_hole'
            [z, up] = deal(S.z0(1), 1);
            if strcmp(I.side, 'end')
                [z, up] = deal(S.z1(end), -1);
            end
            cut = polygon([0, z; centrePoints(I, z, up)]);
            dV(k) = -revolved(cut);
            cuts(end + 1) = cutFeature('CentreHole', 'Groove', I, dV(k), ...
                struct('profile', drawnOut(cut, 2, z, -up * OVER))); %#ok<AGROW>
        case 'keyway'
            [dV(k), args] = keyway(I, S.R(j), S.z0(j), OVER);
            cuts(end + 1) = cutFeature('Keyway', 'Pocket', I, dV(k), args); %#ok<AGROW>
        case 'cross_hole'
            [dV(k), args] = crossHole(I, S.R(j), S.ri, S.z0(j), OVER);
            cuts(end + 1) = cutFeature('CrossHole', 'Pocket', I, dV(k), args); %#ok<AGROW>
    end
end
B = struct('blank', outline(S, items, false), 'profile', outline(S, items, true), 'dV', dV, 'cuts', cuts);
end

function [R, z, up] = cornerPoint(S, j, side)
% The corner of step j and the way along z into the step.
R = S.R(j);
[z, up] = deal(S.z0(j), 1);
if strcmp(side, 'end')
    [z, up] = deal(S.z1(j), -1);
end
end

function k = itemAt(S, items, type, j, side)
% The item of the type at this end of step j, [] for none.
k = find(strcmp({items.type}, type) & strcmp({items.on}, items(S.k(j)).id) & strcmp({items.side}, side), 1);
end

% ---------------------------------------------------------------- the operations

function [dV, args] = keyway(I, R, z0, over)
bottom = R - I.t;
z = z0 + [I.z, I.z + I.L];
h = I.b / 2;
if strcmp(I.form, 'B')
    sketch = polygon([-h, z(1); h, z(1); h, z(2); -h, z(2)]);
    len = @(t) I.L * ones(size(t));
else
    [lo, hi] = deal(z(1) + h, z(2) - h);
    sketch = [edge([h, lo], [h, hi]), arc([h, hi], [-h, hi], [0, hi], true), ...
        edge([-h, hi], [-h, lo]), arc([-h, lo], [h, lo], [0, lo], true)];
    if hi - lo < 1e-12
        sketch = sketch([2 4]);
    end
    len = @(t) I.L - I.b + 2 * sqrt(h^2 - t.^2);
end
dV = -overWidth(h, @(t) len(t) .* max(sqrt(R^2 - t.^2) - bottom, 0), 0);
args = struct('sketch', sketch, 'angle_deg', I.a, 'r0', bottom, 'r1', R + over);
end

function [dV, args] = crossHole(I, R, ri, z0, over)
h = I.d / 2;
z = z0 + I.z;
dV = -I.n * overWidth(h, @(t) 2 * sqrt(h^2 - t.^2) .* (sqrt(R^2 - t.^2) - sqrt(max(ri^2 - t.^2, 0))), ri);
args = struct('sketch', arc([h, z], [h, z], [0, z], true), 'angle_deg', I.a, ...
    'r0', -(R + over) * (I.n == 2), 'r1', R + over);
end

function f = cutFeature(prefix, type, I, dV, args)
args.item = I.id;
args.dV_mm3 = dV;
f = struct('name', [prefix '_' regexp(I.id, '\d+$', 'match', 'once')], 'type', type, 'body', 'PartBody', ...
    'count', 1, 'args', args);
end

function V = overWidth(h, f, kink)
% The integral of f(t) from -h to h, with t = h sin(phi) as f may end like a root there.
at = [];
if kink > 0 && kink < h
    at = asin(kink / h) * [-1 1];
end
V = integral(@(phi) h * cos(phi) .* f(h * sin(phi)), -pi / 2, pi / 2, 'RelTol', 1e-12, 'AbsTol', 1e-9, ...
    'Waypoints', at);
end

% ---------------------------------------------------------------- the profile

function seg = outline(S, items, full)
% The profile from the bore at the first end, anticlockwise with r to the right and z up;
% full with the grooves, reliefs and centre holes.
seg = struct('type', {}, 'p', {}, 'c', {}, 'ccw', {});
hole = {[], []};
if full
    for q = find(strcmp({items.type}, 'centre_hole'))
        if strcmp(items(q).side, 'end')
            hole{2} = centrePoints(items(q), S.z1(end), -1);
        else
            hole{1} = flipud(centrePoints(items(q), S.z0(1), 1));
        end
    end
end
if isempty(hole{1})
    hole{1} = [S.ri, S.z0(1)];
end
if isempty(hole{2})
    hole{2} = [S.ri, S.z1(end)];
end
at = hole{1}(1, :);
line(hole{1});
for j = 1:S.n
    join(cornerPath(S, items, j, 'start', full));
    if full
        g = find(strcmp({items.type}, 'groove') & strcmp({items.on}, items(S.k(j)).id));
        [~, order] = sort([items(g).z]);
        for q = g(order)
            z = S.z0(j) + [items(q).z, items(q).z + items(q).L];
            [R, r] = deal(S.R(j), items(q).d / 2);
            line([R, z(1); r, z(1); r, z(2); R, z(2)]);
        end
    end
    join(cornerPath(S, items, j, 'end', full));
end
line([hole{2}; hole{1}(1, :)]);

    function join(path)
        for e = path
            line(e.p(1, :));
            if strcmp(e.type, 'arc')
                seg(end + 1) = e; %#ok<AGROW>
                at = e.p(2, :);
            else
                line(e.p(2, :));
            end
        end
    end

    function line(points)
        for p = points.'
            if norm(p.' - at) > 1e-9
                seg(end + 1) = edge(at, p.'); %#ok<AGROW>
                at = p.';
            end
        end
    end
end

function path = cornerPath(S, items, j, side, full)
% The end of step j along the profile: with its chamfer, fillet or relief, or sharp.
[R, z, up] = cornerPoint(S, j, side);
c = itemAt(S, items, 'chamfer', j, side);
f = itemAt(S, items, 'fillet', j, side);
u = itemAt(S, items, 'relief', j, side);
path = edge([R, z], [R, z]);
if ~isempty(c)
    path = edge([R - items(c).c, z], [R, z + up * items(c).c]);
elseif ~isempty(u) && full
    path = turned(reliefPath(items(u), R, z, up));
elseif ~isempty(f) && isempty(u)
    r = items(f).r;
    path = arc([R + r, z], [R, z + up * r], [R + r, z + up * r], up < 0);
end
if up < 0
    path = turned(path);
end
end

function p = centrePoints(I, z, up)
% The corners of a centre hole from its rim inwards to the axis.
cone = (I.d2 - I.d) / 2 / tand(30);
p = [I.d2 / 2, z; I.d / 2, z + up * cone; I.d / 2, z + up * I.t; 0, z + up * I.t];
end

function seg = rootFillet(R, z, up, r)
% The material a fillet adds in the root corner (R, z) of a step.
seg = [edge([R, z], [R + r, z]), arc([R + r, z], [R, z + up * r], [R + r, z + up * r], up < 0), ...
    edge([R, z + up * r], [R, z])];
end

function seg = reliefPath(I, R, z, up)
% The undercut of ISO 4755 from the cylinder of radius R to the shoulder at z: a flank of
% 30°, the bottom of the diameter d, the radius r at the shoulder. The corner between flank
% and bottom is left sharp.
g = I.d / 2;
p = [R, z + up * I.L; g, z + up * (I.L - (R - g) / tand(30)); g, z + up * I.r; g + I.r, z];
seg = [edge(p(1, :), p(2, :)), edge(p(2, :), p(3, :)), arc(p(3, :), p(4, :), [g + I.r, z + up * I.r], up > 0)];
end

% ---------------------------------------------------------------- edges

function e = edge(p, q)
e = struct('type', 'line', 'p', [p; q], 'c', [], 'ccw', false);
end

function e = arc(p, q, centre, ccw)
e = struct('type', 'arc', 'p', [p; q], 'c', centre, 'ccw', ccw);
end

function seg = turned(seg)
% The path the other way round.
seg = flip(seg);
for k = 1:numel(seg)
    seg(k).p = flipud(seg(k).p);
    seg(k).ccw = strcmp(seg(k).type, 'arc') && ~seg(k).ccw;
end
end

function out = drawnOut(seg, axis, value, shift)
% The path with its edge at the coordinate value (1 r, 2 z) moved by shift.
for k = 1:numel(seg)
    if strcmp(seg(k).type, 'line') && all(abs(seg(k).p(:, axis) - value) < 1e-9)
        seg(k).p(:, axis) = value + shift;
    end
end
out = seg([]);
n = numel(seg);
for k = 1:n
    if strcmp(seg(k).type, 'arc') || norm(diff(seg(k).p)) > 1e-12
        out(end + 1) = seg(k); %#ok<AGROW>
    end
    next = seg(mod(k, n) + 1).p(1, :);
    if norm(next - seg(k).p(2, :)) > 1e-12
        out(end + 1) = edge(seg(k).p(2, :), next); %#ok<AGROW>
    end
end
end
