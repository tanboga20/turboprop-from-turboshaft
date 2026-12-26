function P = rework(P, L, B)
%REWORK The parts of the reducer with what the accessory gearbox asks of them.
%   P = gbd.cad.agb.rework(P, L, B): P the part plan of the reducer alone, L the layout of
%   gbd.cad.agb.plan, B = res.agb. The design of the reducer stays as it is; its parts change so
%   that the two boxes fit together. Volumes stay in closed form, but for the part of a rib that
%   stands in a boss: strips of it are added up.
%     housing     'AgbBosses' ('Pad'): a boss for each mounting bolt, up to the plane of the box;
%                 'AgbHoles' ('Pocket'): the threaded holes in them, drawn with the nominal
%                 diameter. 'AgbPinBosses' and 'AgbPinHoles' are those of the two dowel pins, the
%                 surface 'mount_pins'.
%                 In front of the reducer 'AgbRing' carries the nose on to the box round the
%                 ring that keeps a liner, open for that ring ('AgbRingBore', standOf). Behind it
%                 the box has a collar of its own, and the housing stays as it is there.
%                 In front of the reducer the bosses stand on the side of the nose, two thread
%                 diameters and a wall long; 'AgbSeat<i>' keeps the
%                 seats of its bearings open there
%                 A rib of a nose that would run into the box ends before it ('agb_ribs_cut'
%                 counts them), as the ribs end before the bosses of the other shafts
%     the shaft   with a quill: a bore for its spline at the end ('spline_agb'). A shaft that
%                 runs through the box gets longer: the coupling of the engine comes out behind
%                 it, the propeller flange in front of it
%   Error gbd:cad:agb when the end of the shaft is not a plain hollow end.

M = L.mount;
name = 'housing_rear';
if L.front
    name = 'housing_front';
end
k = find(strcmp({P.parts.id}, name));
h = P.parts(k);
face = L.z_face;                            % the housing keeps the frame of the assembly
if ~L.front
    h = shorterRibs(h, L);
end
stand = standOf(P, L);
if ~isempty(stand)                          % the bores of the housing go through it as well
    h = feature(h, 'AgbRing', 'Pad', [L.take.xy, stand.D(2)], stand.z, added(h, P, L, zeros(0, 3), stand.z, stand));
    first = find(startsWith({h.features.name}, 'Bore_'), 1);
    h.features = h.features([1:first - 1, end, first:end - 1]);
end
if ~strcmp(M.state, 'none')
    n = size(M.bolts, 1);
    discs = [M.bolts, repmat(2 * M.R_boss, n, 1)];
    z = [face, 0];
    if L.front
        z = [face - M.tap - L.wall, face];
    end
    if diff(z) > 1e-6
        h = feature(h, 'AgbBosses', 'Pad', discs, z, added(h, P, L, discs, z, stand));
    end
    q = M.pins;
    pins = ~strcmp(q.state, 'none');
    if pins
        discs = [q.xy, repmat(2 * q.R_boss, 2, 1)];
        at = z;
        if L.front
            at(1) = face - q.h - L.wall;
        end
        if diff(at) > 1e-6
            h = feature(h, 'AgbPinBosses', 'Pad', discs, at, added(h, P, L, discs, at, stand));
        end
        z(1) = min(z(1), at(1));
    end
    if L.front
        s = seatsIn(h, z);
        for i = 1:size(s, 1)
            h = feature(h, sprintf('AgbSeat%d', i), 'Pocket', [0 0 s(i, 1)], s(i, 2:3), 0);
        end
    end
    deep = min(M.tap, diff(z) + ~L.front * (L.wall - 1));
    tap = sort([face, face - L.dir * deep]);
    h = feature(h, 'AgbHoles', 'Pocket', [M.bolts, repmat(M.bore, n, 1)], tap, -n * pi / 4 * M.bore^2 * deep);
    h.params = [reshape(h.params, 1, []), param('agb_bolts_n', n, '–', 'calc:gbd.cad.agb.mount'), ...
        param('agb_bolts_d', M.d, 'mm', 'calc:gbd.cad.agb.mount')];
    if pins
        at = sort([face, face - L.dir * q.h]);
        h = feature(h, 'AgbPinHoles', 'Pocket', [q.xy, repmat(q.d, 2, 1)], at, -pi / 2 * q.d^2 * q.h);
        h.params = [h.params, param('mount_pins_n', 2, '–', 'calc:gbd.cad.agb.mount'), ...
            param('mount_pins_d', q.d, 'mm', 'calc:gbd.cad.agb.mount')];
        h.surfaces = [reshape(h.surfaces, 1, []), struct('id', 'mount_pins', 'type', 'dowel_hole', ...
            'd', q.d, 'z0', at(1), 'z1', at(2), 'center', [0 0])];
    end
end
if ~isempty(stand)
    h = feature(h, 'AgbRingBore', 'Pocket', [L.take.xy, stand.D(1)], stand.bore, 0);
end
P.parts(k) = h;

k = find(strcmp({P.parts.id}, L.take.part));
if ~isempty(L.quill)
    P.parts(k) = rebore(P.parts(k), L.quill);
elseif L.front
    if B.coupling.flange_mm > 0
        flange = P.parts(k).surfaces(strcmp({P.parts(k).surfaces.type}, 'flange_face'));
        thick = P.parts(k).params(strcmp({P.parts(k).params.name}, 'flange_t')).value;
        P.parts(k) = longer(P.parts(k), flange.z1 - thick - 1.5, B.coupling.flange_mm);
    end
else
    E = -L.Z(L.take.far);
    P.parts(k) = longer(P.parts(k), gbd.cad.rule('shaft_edge_chamfer') + 0.5, E);
    for j = 1:numel(P.parts(k).instances)
        P.parts(k).instances(j).t(3) = P.parts(k).instances(j).t(3) - E;
    end
end
end

function V = added(h, P, L, discs, z, stand)
% The volume that bosses on the discs between the heights z bring to the housing h beside the
% bosses and the nose it has, with the collar of standOf in place; without discs that of the
% collar itself, less its bore.
own = zeros(0, 5);                          % x y D z0 z1 of what stands there already
for f = h.features(startsWith({h.features.name}, 'Boss_'))
    own(end + 1, :) = [f.args.circles, f.args.z0, f.args.z1]; %#ok<AGROW>
end
for zone = P.layout.cast.zones.'            % the noses, in front and, where there is one, behind
    if ~isnan(zone(3))
        own(end + 1, :) = [0 0 zone(3) min(zone(1:2)) max(zone(1:2))]; %#ok<AGROW>
    end
end
V = 0;
if ~isempty(stand)
    ring = [L.take.xy, stand.D(2), stand.z];
    if isempty(discs)
        discs = ring(1:3);
        V = -pi / 4 * stand.D(1)^2 * diff(stand.bore);
    else
        own(end + 1, :) = ring;
    end
end
at = unique([z, own(own(:, 4) > z(1) & own(:, 4) < z(2), 4).', own(own(:, 5) > z(1) & own(:, 5) < z(2), 5).']);
for k = 1:numel(at) - 1
    mid = mean(at(k:k + 1));
    here = own(own(:, 4) < mid & own(:, 5) > mid, 1:3);
    V = V + (unionArea([here; discs]) - unionArea(here)) * (at(k + 1) - at(k));
    R = max([0; here(vecnorm(here(:, 1:2), 2, 2) < 1e-6, 3)]) / 2;   % the ribs stand round the main axis
    V = V - inRibs(h, discs, at(k:k + 1), R);
end
end

function V = inRibs(h, discs, z, R)
% The volume of the ribs outside the radius R that lies in the bosses between the heights z.
V = 0;
for i = find(arrayfun(@(f) isfield(f.args, 'angle'), h.features))
    q = h.features(i).args;
    e = [max(z(1), q.z0), min(z(2), q.z1)];
    if diff(e) <= 0
        continue
    end
    at = linspace(e(1), e(2), 21);
    r = interp1(q.z, q.r(2:3), at);
    off = linspace(-q.t / 2, q.t / 2, 21).';
    inner = sqrt(max(q.r(3), R)^2 - off.^2);
    u = [cosd(q.angle), sind(q.angle)];
    for d = discs.'
        [along, beside] = deal(u * d(1:2), [-u(2), u(1)] * d(1:2));
        half = sqrt(max((d(3) / 2)^2 - (off - beside).^2, 0));
        deep = max(min(along + half, r) - max(along - half, inner), 0);   % strips x heights
        V = V + trapz(at, trapz(off, deep, 1));
    end
end
end

function h = shorterRibs(h, L)
% The ribs that reach past the plane of the box lose height where they would run into it.
gap = gbd.cad.rule('running_clearance');
C = L.circles;
C(:, 3) = C(:, 3) + 2 * (gbd.cad.rule('housing_flange_width') + gap);
foot = strcmp(L.mount.kind, 'foot');
D = [L.mount.bolts(foot, :), reshape(L.mount.R(foot), [], 1) + gap];
foot = strcmp(L.mount.pins.kind, 'foot');
D = [D; L.mount.pins.xy(foot, :), reshape(L.mount.pins.R(foot), [], 1) + gap];
a = (0:2:358) * pi / 180;
n = [cos(a); sin(a)];
far = max(C(:, 1:2) * n + C(:, 3) / 2, [], 1);
cut = [];
gone = [];
for i = find(arrayfun(@(f) isfield(f.args, 'angle'), h.features))
    q = h.features(i).args;
    if q.z(2) > L.z_face - 1e-6             % it ends in front of the box
        continue
    end
    share = (L.z_face - q.z(2)) / (q.z(1) - q.z(2));
    r = (q.r(3):0.5:q.r(3) + share * (q.r(2) - q.r(3))).';   % along the rib in the plane of the box
    hit = false(size(r));
    for off = [-1 0 1] * q.t / 2
        xy = r * [cosd(q.angle), sind(q.angle)] + off * [-sind(q.angle), cosd(q.angle)];
        hit = hit | max(xy * n - far, [], 2) < 0;
        for d = D.'
            hit = hit | hypot(xy(:, 1) - d(1), xy(:, 2) - d(2)) < d(3);
        end
    end
    if ~any(hit)
        continue
    end
    cut(end + 1) = i; %#ok<AGROW>
    r_wall = q.r(3) + max(r(find(hit, 1)) - 0.5 - q.r(3), 0) / share;
    if r_wall < q.r(3) + q.t / 2
        gone(end + 1) = i; %#ok<AGROW>
        under = q.r(3)^2 * asin(q.t / (2 * q.r(3))) + q.t / 2 * sqrt(q.r(3)^2 - q.t^2 / 4);
        h = heavier(h, -abs(diff(q.z)) * (q.t * (q.r(2) + q.r(3)) / 2 - under));
    else
        h = heavier(h, -abs(diff(q.z)) * q.t * (q.r(2) - r_wall) / 2);
        h.features(i).args.r(2) = r_wall;
    end
end
if ~isempty(cut)
    h.features(gone) = [];
    n = strcmp({h.params.name}, 'ribs_n');
    h.params(n).value = h.params(n).value - numel(gone);
    h.params(end + 1) = param('agb_ribs_cut', numel(cut), '–', 'calc:gbd.cad.agb.rework');
end
end

function h = feature(h, name, type, circles, z, dV)
h.features(end + 1) = struct('name', name, 'type', type, 'body', 'PartBody', 'count', 1, ...
    'args', struct('outline', [], 'circles', circles, 'z0', z(1), 'z1', z(2)));
h = heavier(h, dV);
end

function p = heavier(p, dV)
p.volume_mm3 = p.volume_mm3 + dV;
p.mass_kg = p.volume_mm3 * gbd.cad.material(p.material).rho * p.fill;
end

function q = param(name, value, unit, source)
q = struct('name', name, 'value', value, 'unit', unit, 'source', source);
end

function s = seatsIn(h, z)
% The bores of the housing about the main axis between the heights z, rows [D z0 z1].
s = zeros(0, 3);
for f = h.features(startsWith({h.features.name}, 'Bore_'))
    e = [max(f.args.z0, z(1)), min(f.args.z1, z(2))];
    if norm(f.args.circles(1:2)) < 1e-6 && diff(e) > 1e-6
        s(end + 1, :) = [f.args.circles(3), e]; %#ok<AGROW>
    end
end
end

function p = rebore(p, q)
% A bore of the diameter q.D_ei to the depth q.depth at the end z = 0 of a hollow shaft.
s = p.profile;
P3 = cat(3, s.p);
r = squeeze(P3(1, 1, :));
z = squeeze(P3(1, 2, :));
low = find(z < 1e-9 & r <= min(r(z < 1e-9)) + 1e-9, 1);        % its inner corner
before = mod(low - 2, numel(s)) + 1;                            % the edge that comes down the bore
r_i = r(low);
if ~strcmp(s(before).type, 'line') || abs(diff(s(before).p(:, 1))) > 1e-9 || s(before).p(1, 2) < q.depth + 1 ...
        || s(low).p(2, 1) < q.D_ei / 2 || r_i >= q.D_ei / 2
    error('gbd:cad:agb', 'The end of the part %s takes no spline of %.4g mm.', p.id, q.D_ei);
end
line = @(a, b) struct('type', 'line', 'p', [a; b], 'c', [], 'ccw', false);
R = q.D_ei / 2;
top = s(before).p(1, :);
new = [line(top, [r_i, q.depth]), line([r_i, q.depth], [R, q.depth]), line([R, q.depth], [R, 0])];
s(low).p(1, :) = [R, 0];
if low == 1
    s = [reshape(s(1:end - 1), 1, []), new];
else
    s = [reshape(s(1:before - 1), 1, []), new, reshape(s(low:end), 1, [])];
end
p = withProfile(p, orderfields(s, p.profile));
p.volume_mm3 = p.volume_mm3 - pi * (R^2 - r_i^2) * q.depth;
p = heavier(p, 0);
p.surfaces(end + 1) = struct('id', 'spline_agb', 'type', 'spline_seat', 'd', q.D_ei, 'z0', 0, 'z1', q.depth, 'center', [0 0]);
p.params = [reshape(p.params, 1, []), param('agb_bore_d', q.D_ei, 'mm', 'calc:gbd.agb.run'), ...
    param('agb_bore_depth', q.depth, 'mm', 'layout')];
end

function p = longer(p, at, E)
% A shaft made longer by E at the height at, where it is a plain cylinder: everything above
% moves up.
s = p.profile;
A = 0;
for k = 1:numel(s)
    q = s(k).p(:, 2);
    if min(q) < at && max(q) > at           % the outside goes up, the bore comes down
        if ~strcmp(s(k).type, 'line') || abs(diff(s(k).p(:, 1))) > 1e-9
            error('gbd:cad:agb', 'The part %s is no plain cylinder at z = %.4g mm.', p.id, at);
        end
        A = A + sign(diff(q)) * pi * s(k).p(1, 1)^2;
    end
    s(k).p(:, 2) = up(q);
    if ~isempty(s(k).c)
        s(k).c(2) = s(k).c(2) + E * (mean(q) > at);
    end
end
p = withProfile(p, s);
for k = 1:numel(p.features)
    if isfield(p.features(k).args, 'z0')
        [p.features(k).args.z0, p.features(k).args.z1] = deal(up(p.features(k).args.z0), up(p.features(k).args.z1));
    end
end
for k = 1:numel(p.surfaces)                 % the spline at the end keeps its length
    if p.surfaces(k).z0 > at
        [p.surfaces(k).z0, p.surfaces(k).z1] = deal(up(p.surfaces(k).z0), up(p.surfaces(k).z1));
    end
end
for k = 1:numel(p.refs)
    p.refs(k).z = up(p.refs(k).z);
end
k = strcmp({p.params.name}, 'length');
p.params(k).value = p.params(k).value + E;
p.params = [reshape(p.params, 1, []), param('agb_longer', E, 'mm', 'layout')];
p = heavier(p, A * E);

    function z = up(z)
        z = z + E * (z > at);
    end
end

function p = withProfile(p, s)
p.profile = s;
k = find(strcmp({p.features.type}, 'Shaft'), 1);
p.features(k).args.profile = s;
end
