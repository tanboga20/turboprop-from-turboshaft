function V = bodies(P)
%BODIES What the oil system has to keep clear of, as upright cylinders.
%   V = bodies(P) for a part plan P (gbd.cad.partPlan). Lengths in mm in the frame of the
%   assembly. Fields:
%     turning     rows [x y z0 z1 R]: the room every turning part sweeps, step by step along
%                 its axis, its teeth as a full tip cylinder. A carrier and what it carries
%                 turn about the axis of their stage
%     part        the id of the part of each row of turning
%     seats       struct array of the bearing seats in the housing: xy, D, z0, z1, wall (the
%                 row of P.layout.walls that holds it), host (the housing half), part and
%                 instance of the bearing in it, mid and B, the middle and the length of the
%                 stretch where the bearing lies in the seat
%     rings       rows [x y z0 z1 R]: the ring gears with their seats
%     zones       struct array of the stretches of the housing with one outline: z0, z1, shell
%                 and cavity, the outlines (gbd.cad.hullOutline) of its outside and inside
%     shell, cavity   those of the largest outline, span [z0 z1] the stretch that has it
%     flange      outline of the joint flanges; flangeZ rows [z0 z1], one per part
%     joints      the planes in which two parts of the housing meet
%     bolts       rows [x y z0 z1 R] of the holes in the flanges
%     walls       struct array: name, z0, z1, host
%     parts       struct array id, z0, z1, plate of the parts of the housing; plate is true
%                 for one without a shell, bolted between the halves
%     z0, L, w    its rear and front face and its wall thickness

w = P.parts(strcmp({P.parts.id}, 'housing_rear'));
halves = P.parts(strcmp({P.parts.kind}, 'housing'));
V.turning = zeros(0, 5);
V.part = {};
for p = P.parts
    if any(strcmp(p.kind, {'housing', 'ring', 'bearing', 'liner'})) && ~startsWith(p.id, 'planet_rollers')
        continue
    end
    steps = stepsOf(p);
    t = vertcat(p.instances.t);
    orbit = startsWith(p.id, 'planet');
    if orbit
        axis = mean(t(:, 1:2), 1);
        rows = [axis, t(1, 3) + steps(1, 1), t(1, 3) + steps(end, 2), ...
            hypot(t(1, 1) - axis(1), t(1, 2) - axis(2)) + max(steps(:, 3))];
    else
        rows = zeros(0, 5);
        for k = 1:size(t, 1)
            rows = [rows; repmat(t(k, 1:2), size(steps, 1), 1), t(k, 3) + steps(:, 1:2), steps(:, 3)]; %#ok<AGROW>
        end
    end
    V.turning = [V.turning; rows];
    V.part = [V.part, repmat({p.id}, 1, size(rows, 1))];
end

wall = valueOf(w, 'wall');
V.w = wall;
[V.zones, V.parts] = deal(struct('z0', {}, 'z1', {}, 'shell', {}, 'cavity', {}), struct('id', {}, 'z0', {}, 'z1', {}, 'plate', {}));
V.flange = [];
V.flangeZ = zeros(0, 2);
V.bolts = zeros(0, 5);
for p = halves
    span = zeros(0, 2);
    plate = true;
    for f = p.features
        a = f.args;
        if startsWith(f.name, 'Shell')
            inside = p.features(strcmp({p.features.name}, strrep(f.name, 'Shell', 'Cavity'))).args.outline;
            V.zones(end + 1) = struct('z0', a.z0, 'z1', a.z1, 'shell', a.outline, 'cavity', inside);
            span(end + 1, :) = [a.z0, a.z1]; %#ok<AGROW>
            plate = false;
        elseif strcmp(f.name, 'Flange')
            V.flange = a.outline;
            V.flangeZ(end + 1, :) = [a.z0, a.z1];
            span(end + 1, :) = [a.z0, a.z1]; %#ok<AGROW>
        elseif any(strcmp(f.name, {'FlangeHoles', 'DowelHoles'}))
            n = size(a.circles, 1);
            V.bolts = [V.bolts; a.circles(:, 1:2), repmat([a.z0, a.z1], n, 1), a.circles(:, 3) / 2];
        end
    end
    V.parts(end + 1) = struct('id', p.id, 'z0', min(span(:, 1)), 'z1', max(span(:, 2)), 'plate', plate);
end
[V.z0, V.L] = deal(min([V.parts.z0]), max([V.parts.z1]));
faces = uniquetol([[V.parts.z0], [V.parts.z1]], 1e-6, 'DataScale', 1);
V.joints = faces(faces > V.z0 + 1e-6 & faces < V.L - 1e-6);
A = arrayfun(@(q) gbd.cad.profileArea(q.shell), V.zones);
[~, k] = max(A);
[V.shell, V.cavity] = deal(V.zones(k).shell, V.zones(k).cavity);
main = V.zones(A > A(k) * (1 - 1e-9));
V.span = [min([main.z0]), max([main.z1])];

V.walls = struct('name', {}, 'z0', {}, 'z1', {}, 'host', {});
for q = P.layout.walls
    zw = q.z + wall / 2 * [-1, 1];
    if strcmp(q.name, 'rear')
        zw = V.z0 + [0, wall];
    elseif strcmp(q.name, 'front')
        zw = V.L - [wall, 0];
    end
    k = hostAt(V, mean(zw));
    if V.parts(k).plate
        zw = [V.parts(k).z0, V.parts(k).z1];               % bolted between the halves
    end
    V.walls(end + 1) = struct('name', q.name, 'z0', zw(1), 'z1', zw(2), 'host', V.parts(k).id);
end

V.seats = struct('xy', {}, 'D', {}, 'z0', {}, 'z1', {}, 'wall', {}, 'host', {}, 'part', {}, 'instance', {}, ...
    'mid', {}, 'B', {});
V.rings = zeros(0, 5);
for p = halves
    for s = p.surfaces
        if strcmp(s.type, 'ring_seat')
            V.rings(end + 1, :) = [s.center, s.z0, s.z1, s.d / 2 + wall];
        elseif strcmp(s.type, 'bearing_seat_housing')
            [part, instance, z] = bearingAt(P, s);
            % the wall it stands in or, beside another seat, the nearest one
            gap = max(max([V.walls.z0] - s.z1, s.z0 - [V.walls.z1]), 0);
            [~, k] = min(gap);
            V.seats(end + 1) = struct('xy', s.center, 'D', s.d, 'z0', s.z0, 'z1', s.z1, 'wall', k, ...
                'host', p.id, 'part', part, 'instance', instance, 'mid', mean(z), 'B', diff(z));
        end
    end
end
end

function rows = stepsOf(p)
% [z0 z1 R] of a part about its own axis, the largest radius between two heights.
q = zeros(0, 4);                           % z from, z to, r at both
flat = zeros(0, 3);
for f = p.features
    if strcmp(f.type, 'Shaft')
        for e = f.args.profile
            [z, k] = sort(e.p(:, 2));
            q(end + 1, :) = [z.', e.p(k, 1).']; %#ok<AGROW>
        end
    elseif strcmp(f.type, 'Pad')
        r = 0;
        if ~isempty(f.args.outline)
            xy = vertcat(f.args.outline.p);
            r = max(hypot(xy(:, 1), xy(:, 2)));
        end
        flat(end + 1, :) = [f.args.z0, f.args.z1, r]; %#ok<AGROW>
    end
end
z = uniquetol([q(:, 1); q(:, 2); flat(:, 1); flat(:, 2)], 1e-7, 'DataScale', 1);
rows = zeros(0, 3);
for k = 1:numel(z) - 1
    m = (z(k) + z(k + 1)) / 2;
    on = q(:, 1) < m & q(:, 2) > m;
    r = [0; max(q(on, 3:4), [], 2); flat(flat(:, 1) < m & flat(:, 2) > m, 3)];
    rows(end + 1, :) = [z(k), z(k + 1), max(r)]; %#ok<AGROW>
end
rows = rows(rows(:, 3) > 0, :);
end

function v = valueOf(p, name)
v = p.params(strcmp({p.params.name}, name)).value;
end

function [part, instance, z] = bearingAt(P, s)
% The bearing that stands in a seat, the one on its axis that shares most of its length,
% and the stretch z [z0 z1] they share.
[part, instance, z] = deal('', NaN, [s.z0, s.z1]);
most = 0;
for p = P.parts(strcmp({P.parts.kind}, 'bearing') & startsWith({P.parts.id}, 'brg_'))
    for k = 1:numel(p.instances)
        t = p.instances(k).t;
        both = [max(s.z0, t(3)), min(s.z1, t(3) + p.bearing.B)];
        if norm(t(1:2) - s.center) < 1e-6 && diff(both) > most
            most = diff(both);
            [part, instance, z] = deal(p.id, k, both);
        end
    end
end
end
