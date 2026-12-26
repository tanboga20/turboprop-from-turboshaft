function box = partBox(part)
%PARTBOX The bounding box of a planned part in its own frame, in closed form.
%   box = gbd.cad.partBox(part) is [xmin ymin zmin xmax ymax zmax] in mm for a part of
%   gbd.cad.newPart, as made or as jsondecode gives it back.
%
%   It is the box of the features that add material: a 'Shaft' (args.profile, turned about
%   Z), a 'Pad' (args.outline or args.circles between z0 and z1) with the turns of its
%   'CircPattern', a 'Rod' (a round bar with flat ends from args.from to args.to), a 'Rib' (a
%   circle drawn along args.path with rounded corners, with the farthest points of each bend) and
%   the surface of a propeller blade (args.sections; the splines through their points, so that
%   between two sections it may reach a little farther). Two kinds of cuts reach the outside of a
%   turned part.
%   A straight edge ('Flat', 'Flat_2' ..., gbd.cad.part.flatCut) over the whole length, as a
%   retaining ring has it beside the ring of a close shaft: the part ends there.
%   The tooth spaces of an external gear:
%   the tip circle is left only on the teeth, so that a side of the box is the tip radius
%   where a tooth stands on the axis, and less where a space does. At the angle u from the
%   middle of a space the outline reaches max(r cos(phi(r) - u)) over the flank, phi(r) the
%   half-angle of the space at the radius r (gbd.cad.toothSpace), and the tip radius from
%   phi(ra) on. The space of a helical gear turns by b/lead over the face width, and the
%   section that reaches farthest counts.
%   Error gbd:cad:partBox for a part without such a feature.

features = listOf(part.features);
space = features(cellfun(@(f) any(strcmp(f.type, {'Pocket', 'CloseSurface'})), features));
box = [Inf Inf Inf -Inf -Inf -Inf];
for k = 1:numel(features)
    f = features{k};
    if strcmp(f.type, 'Shaft')
        lines = listOf(f.args.profile);
        if ~isempty(part.gear) && ~part.gear.internal && ~isempty(space)
            [box, lines] = teeth(box, part.gear, space{1}.args, lines);
        end
        if ~isempty(lines)
            e = extremes(lines, 0);        % [rmin zmin rmax zmax]
            s = edged(e(3), edgesOf(features, e([2 4])));
            box = joined(box, [s(1:2), e(2), s(3:4), e(4)]);
        end
    elseif strcmp(f.type, 'Pad')
        for turn = turnsOf(f.name, features)
            e = [Inf Inf -Inf -Inf];
            if isfield(f.args, 'outline') && ~isempty(f.args.outline)
                e = extremes(listOf(f.args.outline), turn);
            end
            if isfield(f.args, 'circles') && ~isempty(f.args.circles)
                c = reshape(f.args.circles, [], 3);
                at = [c(:, 1) * cos(turn) - c(:, 2) * sin(turn), c(:, 1) * sin(turn) + c(:, 2) * cos(turn)];
                R = c(:, 3) / 2;
                e = [min([e(1:2); at - R], [], 1), max([e(3:4); at + R], [], 1)];
            end
            box = joined(box, [e(1:2), f.args.z0, e(3:4), f.args.z1]);
        end
    elseif isfield(f.args, 'sections')
        for q = reshape(f.args.sections, 1, [])
            l = [0; cumsum(vecnorm(diff(q.points), 2, 2))];
            xy = interp1(l, q.points, linspace(0, l(end), 40 * numel(l)), 'spline');
            box = joined(box, [min(xy), q.z, max(xy), q.z]);
        end
    elseif strcmp(f.type, 'Rod')
        ends = [reshape(f.args.from, 1, 3); reshape(f.args.to, 1, 3)];
        box = joined(box, discs(ends, repmat(diff(ends), 2, 1), f.args.d / 2));
    elseif strcmp(f.type, 'Rib')
        [at, way] = alongPath(reshape(f.args.path, [], 3), f.args.r, 180, true);
        box = joined(box, discs(at, way, f.args.d / 2));
    end
end
if ~all(isfinite(box))
    error('gbd:cad:partBox', 'The part %s has no feature that gives it a size.', part.id);
end
end

function [box, rest] = teeth(box, G, cut, lines)
% The box joined with that of the teeth of an external gear, and the lines of its profile
% that lie before or behind the teeth; G its data, cut the args of its tooth space.
g = gbd.cad.gearData(G.z, G.mn, G.beta, G.alpha_n, G.x, G.internal, G.da);
flank = gbd.cad.toothSpace(g, G.z, 400).flank;
r = hypot(flank(:, 1), flank(:, 2));
phi = atan2(flank(:, 1), flank(:, 2));
pitch = 2 * pi / G.z;
twist = 0;
if G.beta ~= 0
    twist = 2 * pi * (cut.z1 - cut.z0) / cut.lead * (1 - 2 * strcmp(cut.hand, 'left'));
end
side = zeros(1, 4);                        % towards -x, -y, +x, +y
for k = 1:4
    u = (k + 1) * pi / 2 - pi / 2 + [0, -twist];         % from the middle of the space on +Y
    u = sort(u) / pitch;
    if floor(u(2) - 0.5) > floor(u(1) - 0.5) || mod(u(1) - 0.5, 1) == 0
        u = pi / G.z;                      % the middle of a tooth passes the axis
    else
        u = max(abs(u - round(u))) * pitch;
    end
    side(k) = g.ra;
    if u < phi(end)
        side(k) = max(r .* cos(phi - u));
    end
end
box = joined(box, [-side(1:2), cut.z0, side(3:4), cut.z1]);
tol = 1e-6;
z = cellfun(@(s) s.p(:, 2).', lines, 'UniformOutput', false);
z = vertcat(z{:});
rest = lines(min(z, [], 2) < cut.z0 - tol | max(z, [], 2) > cut.z1 + tol);
end

function E = edgesOf(features, z)
% The straight edges cut from a turned part over its whole length z = [z0 z1], rows [ux uy f]: the
% unit vector towards the edge and its distance from the axis.
E = zeros(0, 3);
for k = 1:numel(features)
    f = features{k};
    if ~(strcmp(f.type, 'Pocket') && startsWith(f.name, 'Flat') && f.args.z0 < z(1) + 1e-6 && f.args.z1 > z(2) - 1e-6)
        continue
    end
    lines = listOf(f.args.outline);
    m = mean(lines{cellfun(@(e) strcmp(e.type, 'line'), lines)}.p, 1);        % the edge is square to it
    E(end + 1, :) = [m / norm(m), norm(m)]; %#ok<AGROW>
end
end

function s = edged(R, E)
% The sides [-x -y +x +y] of a disc of the radius R with the straight edges E. What is left is
% convex. Its farthest points are those of the disc, the ends of an edge and the corners where
% two edges meet, as far as no edge cuts them off.
at = R * [-1 0; 0 -1; 1 0; 0 1];
for k = 1:size(E, 1)
    half = sqrt(max(R^2 - E(k, 3)^2, 0));
    if half > 0
        at = [at; E(k, 1:2) * E(k, 3) + [half; -half] .* [-E(k, 2), E(k, 1)]]; %#ok<AGROW>
    end
    for j = 1:k - 1
        if abs(det(E([j k], 1:2))) > 1e-9
            at(end + 1, :) = (E([j k], 1:2) \ E([j k], 3)).'; %#ok<AGROW>
        end
    end
end
left = all(at * E(:, 1:2).' <= E(:, 3).' + 1e-9, 2) & vecnorm(at, 2, 2) <= R + 1e-9;
s = [min(at(left, :), [], 1), max(at(left, :), [], 1)];
end

function b = discs(at, way, r)
% The box of discs of the radius r round the rows at [x y z], each square to its row of way. A
% disc square to the unit vector u reaches r sqrt(1 - u_i^2) along the axis i.
way = way ./ vecnorm(way, 2, 2);
reach = r * sqrt(max(1 - way.^2, 0));
b = [min(at - reach, [], 1), max(at + reach, [], 1)];
end

function t = turnsOf(name, features)
% The angles [rad] at which a pad stands: its own place and those of its patterns.
t = 0;
for k = 1:numel(features)
    f = features{k};
    if strcmp(f.type, 'CircPattern') && strcmp(f.args.of, name)
        t = [t, deg2rad(f.args.step) * (1:f.count - 1)]; %#ok<AGROW>
    end
end
end

function e = extremes(lines, turn)
% [min of the first, min of the second coordinate, max, max] of a path turned about the origin.
Q = [cos(turn), sin(turn); -sin(turn), cos(turn)];       % for points in rows
xy = zeros(0, 2);
for k = 1:numel(lines)
    p = lines{k}.p * Q;
    xy = [xy; p]; %#ok<AGROW>
    if strcmp(lines{k}.type, 'arc')
        c = reshape(lines{k}.c, 1, []) * Q;
        v = p - c;
        R = hypot(v(1, 1), v(1, 2));
        a = atan2(v(:, 2), v(:, 1));
        if ~lines{k}.ccw
            a = flipud(a);
        end
        sweep = mod(a(2) - a(1), 2 * pi);
        if sweep < 1e-9
            sweep = 2 * pi;                % ends that coincide: a full circle
        end
        for q = (0:3) * pi / 2             % the points farthest along the axes
            if mod(q - a(1), 2 * pi) <= sweep
                xy(end + 1, :) = c + R * [cos(q), sin(q)]; %#ok<AGROW>
            end
        end
    end
end
e = [min(xy, [], 1), max(xy, [], 1)];
end

function box = joined(box, other)
box = [min(box(1:3), other(1:3)), max(box(4:6), other(4:6))];
end
