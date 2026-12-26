function X = places(P, B)
%PLACES Where the parts of the thermal network stand in the section through the gearbox.
%   X = gbd.therm.places(P, B) for the part plan P (gbd.cad.partPlan) and its parts B
%   (gbd.therm.bodies) is a struct by the names of the nodes, '.' and '@' written '_', with
%   rows [y r0 r1 z0 z1] in mm: the part fills the radii r0 to r1 above and below the axis at
%   the height y, from z0 to z1 along the propeller axis. The plane is that of the two axes.
%   Idler shafts stand beside that plane (M3): the section is then unfolded along the way of
%   the power, from the output axis to an idler and on to the input, so that gears that mesh
%   touch in it. Of alike parts it is the one nearest to that plane, highest up. A wall and a length of
%   shell of the housing have the middle of their outline for an axis. Oil and air have no
%   place. The sizes follow the plan; a bearing is drawn with the proportions of
%   gbd.therm.bodies.

X = struct();
parts = P.parts;
id = {parts.id};
of = @(name) parts(strcmp(id, name));
key = @(name) regexprep(name, '[.@]', '_');
xy = vertcat(P.layout.axes.xy);
beside = xy(find(abs(xy(:, 1)) > 1e-3, 1), :);      % the axis of an idler, [] for none
lift = 0;                                   % how much higher the input stands when unfolded
if ~isempty(beside)
    input = xy(strcmp({P.layout.axes.name}, 'input'), :);
    lift = norm(beside) + norm(input - beside) - input(2);
end

for g = B.gear
    p = of(g.id);
    [y, z] = seen(p, lift);
    q = p.gear;
    in = valueOf(p, 'bore', valueOf(p, 'd_i', 0)) / 2;
    teeth = sort([q.df, q.da]) / 2;
    body = [in, q.df / 2];
    if q.internal
        body = [q.df, valueOf(p, 'D_out', q.df)] / 2;
    end
    f = p.surfaces(strcmp({p.surfaces.id}, 'teeth'));
    if g.cut && ~isempty(f)                 % cut into the shaft: the teeth start somewhere along it
        X.(key(g.teeth)) = [y, teeth, z + f(1).z0, z + f(1).z1];
    else
        X.(key(g.teeth)) = [y, teeth, z, z + q.b];
    end
    if ~g.cut
        X.(key(g.body)) = [y, body, z, z + q.b];
    end
end
for s = B.shaft
    p = of(s.id);
    [y, z] = seen(p, lift);
    box = gbd.cad.partBox(p);
    c = [s.node.z];
    cut = [z + box(3), (c(1:end - 1) + c(2:end)) / 2, z + box(6)];
    for k = 1:numel(c)
        X.(key(s.node(k).name)) = [y, valueOf(p, 'd_i', 0) / 2, valueOf(p, 'd_o', 0) / 2, cut(k), cut(k + 1)];
    end
end
for b = B.bearing
    d = of(b.part).bearing.d;
    [~, k] = max(b.xy(:, 2));
    y = unfolded(b.xy(k, :), lift);
    H = (b.D - d) / 2;
    z = b.z + [-1 1] * b.B / 2;
    r = d / 2 + [0, H / 4, 3 * H / 4, H, H + gbd.cad.plan.bossWall(P.layout.cast, b.xy(k, :), b.z)];
    X.(key([b.id '.inner'])) = [y, r(1:2), z];
    X.(key([b.id '.roller'])) = [y, r(2:3), z];
    X.(key([b.id '.outer'])) = [y, r(3:4), z];
    X.(['boss_' regexprep(b.id, '^brg_', '')]) = [y, r(4:5), z];
end
for s = B.planet
    pin = of(s.pin);
    planet = of(['planet' s.tag]);
    [y, z] = seen(planet, 0);
    box = gbd.cad.partBox(pin);
    d = valueOf(pin, 'd', 0) / 2;
    [~, zp] = seen(pin, 0);
    X.(key(s.pin)) = [y, 0, d, zp + box([3 6])];
    if ~s.plain
        X.(key([s.rollers '.roller'])) = [y, d, valueOf(planet, 'bore', 0) / 2, z, z + planet.gear.b];
    end
    c = of(s.carrier);
    box = gbd.cad.partBox(c);
    [y, z] = seen(c, 0);
    X.(key(s.carrier)) = [y, valueOf(c, 'd_hub', 0) / 2, valueOf(c, 'plate_d', 0) / 2, ...
        z + box(6) - valueOf(c, 'hub_length', 0) - valueOf(c, 'plate_t', 0), z + box(6) - valueOf(c, 'hub_length', 0)];
end

% ---- the housing
f = [parts(strcmp({parts.kind}, 'housing')).features];
shell = [f(~cellfun(@isempty, regexp({f.name}, '^Shell(_\d+)?$', 'once'))).args];
walls = P.layout.walls;
[z, order] = sort([walls.z]);
name = {B.case.name};
high = zeros(numel(z) - 1, 2);              % top and bottom of each length of shell
for k = 1:numel(z) - 1
    zm = (z(k) + z(k + 1)) / 2;
    h = heights(shell(find([shell.z0] <= zm & [shell.z1] >= zm, 1)).outline);
    high(k, :) = h + [0, lift * (h(2) > 1 - h(1))];          % not where the outline is a nose
    X.(key(sprintf('case.shell_%d', k))) = [mean(high(k, :)), diff(high(k, :)) / 2 - [P.layout.cast.thick.shell, 0], z(k), z(k + 1)];
end
for k = 1:numel(order)
    h = high(max(k - 1, 1):min(k, end), :);
    h = [min(h(:, 1)), max(h(:, 2))];
    c = B.case(k);
    X.(key(name{k})) = [mean(h), 0, diff(h) / 2, c.z + [-1 1] * gbd.cad.plan.wallAt(P.layout.cast, z(k)) / 2];
end
end

function [y, z] = seen(p, lift)
% The height and the first face of the instance nearest to the plane of the drawing, highest up.
t = vertcat(p.instances.t);
[~, k] = sortrows([-round(t(:, 2), 3), abs(t(:, 1))]);
y = t(k(1), 2);
if lift > 0
    y = unfolded(t(k(1), 1:2), lift);
end
z = t(k(1), 3);
end

function y = unfolded(xy, lift)
% The height of an axis in the unfolded section.
y = xy(2);
if lift > 0 && abs(xy(1)) > 1e-3
    y = norm(xy);
elseif lift > 0 && y > 1e-3
    y = y + lift;
end
end

function x = valueOf(p, name, none)
k = strcmp({p.params.name}, name);
x = none;
if any(k)
    x = p.params(k).value;
end
end

function h = heights(seg)
% The lowest and the highest point of an outline of lines and arcs.
y = [];
for s = seg
    if strcmp(s.type, 'line')
        y = [y; s.p(:, 2)]; %#ok<AGROW>
        continue
    end
    v = s.p - s.c;
    a = atan2(v(:, 2), v(:, 1));
    if ~s.ccw
        a = flipud(a);
    end
    a(2) = a(2) + 2 * pi * (a(2) <= a(1));
    y = [y; s.c(2) + norm(v(1, :)) * sin(linspace(a(1), a(2), 181).')]; %#ok<AGROW>
end
h = [min(y), max(y)];
end
