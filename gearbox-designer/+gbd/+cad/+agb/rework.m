function P = rework(P, L, B)
%REWORK The parts of the reducer with what the accessory gearbox asks of them.
%   P = gbd.cad.agb.rework(P, L, B): P the part plan of the reducer alone, L the layout of
%   gbd.cad.agb.plan, B = res.agb. The design of the reducer stays as it is; its parts change so
%   that the two boxes fit together. Volumes stay in closed form.
%     housing     'AgbBosses' ('Pad'): a boss for each mounting bolt, up to the plane of the box;
%                 'AgbHoles' ('Pocket'): the threaded holes in them, drawn with the nominal
%                 diameter. Where the box stands off the bearing boss it is driven through,
%                 'AgbRing' carries that boss on to it, open by the bore of the bearing.
%                 In front of the reducer the bosses stand on the side of the nose, two thread
%                 diameters and a wall long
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
if ~strcmp(M.state, 'none')
    n = size(M.bolts, 1);
    discs = [M.bolts, repmat(2 * M.R_boss, n, 1)];
    if L.front
        zone = P.layout.cast.zones(end, :);
        z = [face - M.tap - L.wall, face];
        [~, A] = gbd.cad.hullOutline([0 0 zone(3)]);
        A = unionWith(zone(3) / 2, discs) - A;
    else
        z = [face, 0];
        A = n * pi * M.R_boss^2;
    end
    if diff(z) > 1e-6
        h = feature(h, 'AgbBosses', 'Pad', discs, z, A * diff(z));
    end
    deep = min(M.tap, diff(z) + ~L.front * (L.wall - 1));
    tap = sort([face, face - L.dir * deep]);
    h = feature(h, 'AgbHoles', 'Pocket', [M.bolts, repmat(M.d, n, 1)], tap, -n * pi / 4 * M.d^2 * deep);
    h.params = [reshape(h.params, 1, []), param('agb_bolts_n', n, '–', 'calc:gbd.cad.agb.mount'), ...
        param('agb_bolts_d', M.d, 'mm', 'calc:gbd.cad.agb.mount')];
end
if ~L.front && face < L.take.z - 1e-6       % the bearing boss carried on to the box
    D = bearingAt(P, L.take);
    [Do, Di] = deal(D + 2 * gbd.cad.rule('housing_wall'), D);
    h = feature(h, 'AgbRing', 'Pad', [L.take.xy, Do], [face, L.take.z], pi / 4 * (Do^2 - Di^2) * (L.take.z - face));
    h = feature(h, 'AgbRingBore', 'Pocket', [L.take.xy, Di], [face, L.take.z], 0);
end
P.parts(k) = h;

k = find(strcmp({P.parts.id}, L.take.part));
if ~isempty(L.quill)
    P.parts(k) = rebore(P.parts(k), L.quill);
elseif L.front
    if B.coupling.flange_mm > 0
        flange = P.parts(k).surfaces(strcmp({P.parts(k).surfaces.type}, 'flange_face'));
        P.parts(k) = longer(P.parts(k), flange.z1 - gbd.cad.rule('flange_t') - 1.5, B.coupling.flange_mm);
    end
else
    E = -L.Z(L.take.far);
    P.parts(k) = longer(P.parts(k), gbd.cad.rule('shaft_edge_chamfer') + 0.5, E);
    for j = 1:numel(P.parts(k).instances)
        P.parts(k).instances(j).t(3) = P.parts(k).instances(j).t(3) - E;
    end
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

function A = unionWith(R, discs)
% The area of a disc of the radius R about the axis together with discs that overlap it but not
% each other.
A = pi * R^2;
for d = discs.'
    r = d(3) / 2;
    a = hypot(d(1), d(2));
    A = A + pi * r^2;
    if a < R + r
        u = (a^2 + r^2 - R^2) / (2 * a * r);
        v = (a^2 + R^2 - r^2) / (2 * a * R);
        A = A - r^2 * acos(u) - R^2 * acos(v) + sqrt((R + r - a) * (a + r - R) * (a - r + R) * (a + r + R)) / 2;
    end
end
end

function D = bearingAt(P, t)
% The outer diameter of the bearing at the end of the take-off shaft.
D = 0;
for p = P.parts(startsWith({P.parts.id}, 'brg_'))
    for q = reshape(p.instances, 1, [])
        if norm(q.t(1:2) - t.xy) < 1e-6 && abs(q.t(3) - t.z) < 1e-6
            D = p.bearing.D;
        end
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
