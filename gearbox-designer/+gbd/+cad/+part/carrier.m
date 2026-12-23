function p = carrier(id, t, s, hub)
%CARRIER The planet carrier: two plates, the posts between the planets and the pin holes.
%   p = gbd.cad.part.carrier(id, t, s, hub), a part of gbd.cad.newPart. Lengths in mm.
%     t     the tooth set: N, the number of planets
%     s     the stage: m, b, ds, dp and brg.d_pin (the output of the stage sizing); dar, when
%           the ring has a tip diameter of its own
%     hub   the bore of plate B on the shaft the carrier drives; or a struct with the bore d
%           and the length L of a hub beyond the plate. Its diameter is hub_ratio d, or the
%           whole number of mm that fits between the pin holes where that is less. Between the
%           hub and a hole stay the edge break of the hole, shaft_edge_chamfer, and the fillet
%           at the foot of the hub, shoulder_fillet. Below hub_ratio_min d (gbd.cad.edit.rule)
%           it is not made so thin: it keeps hub_ratio d, and the finding carrier_hub_over_pins
%           says so. With the fields D and least (gbd.cad.plan.splineHub) the hub has the
%           diameter D of its strength, and the finding names least
%   Frame: z = 0 is the outer face of plate A, on the side of the sun's shaft. The plates
%   stand b + 2 c_s apart, c_s = planet_side_clearance: the planets turn between them with c_s
%   to either side, from t_c + c_s to t_c + c_s + b. x and y as in the 3-D view:
%   the planets at theta_k = pi/2 + pi/N + 2 pi k/N, k = 0..N-1, on the radius
%   a = (ds + dp)/2.
%
%   Plates: diameter ds + 2 dp, thickness t_c = carrier_plate_ratio b. Plate A lets
%   the sun through: its bore is the sun's tip diameter and twice running_clearance (c).
%   Posts: N, midway between the planets on the radius a, with parallel sides:
%     width      2 a sin(pi/N) - d_ap - 2 c         along the circle, between two planets
%     thickness  2 min(a - r_as - c, r_ar - a - c)  along the radius, between sun and ring
%   The outer side is an arc about the axis, so that the corners keep the clearance to the
%   ring as well (a flat side leaves a corner nearer to it than its middle). Where one of the
%   two sizes is below 5 mm (assumption of the app: a thinner post joins nothing) the carrier
%   has no posts and the finding carrier_post_narrow.
%
%   Volume in closed form: the discs less the area that bore and pin holes take together,
%   so that it also holds where the bore of plate B meets the pin holes (finding
%   carrier_hub_wide), the posts and the hub. The group is that of the stage in the id (1 without
%   one), the material carb_steel.
%     features  'PlateA', 'PlateB' ('Shaft', args.profile); 'Post' ('Pad', args.outline,
%               z0, z1), 'PostPattern' ('CircPattern', args.of, step in degrees);
%               'PinHole' ('Pocket', args.circles with the rows [x y d], z0, z1),
%               'PinHolePattern'
%     surfaces  pin_bore_<k> (pin_bore, through both plates), hub (seat), plate_a and plate_b
%               (shoulder, the faces towards the planets), face_b (shoulder, the outer face of
%               plate B)
%     refs      AXIS_Z, REF_A in the outer face of plate B, AXIS_P<k> the axis of pin hole k;
%               each with its place center [x y]
%     params    source 's.<field>', 't.<field>', 'hub' for a value of the call, 'rule:<id>'
%   Error gbd:cad:carrier for a bore that is not above zero or takes the whole plate.

THIN = 5;                                  % mm
c = gbd.cad.rule('running_clearance');
tc = gbd.cad.rule('carrier_plate_ratio') * s.b;
if ~isstruct(hub)
    hub = struct('d', hub, 'L', 0);
end
[N, d_pin] = deal(t.N, s.brg.d_pin);
gap = s.b + 2 * gbd.cad.rule('planet_side_clearance');   % between the plates
a = (s.ds + s.dp) / 2;
free = 2 * a - d_pin;                      % the diameter inside the pin holes
beside = gbd.cad.rule('shaft_edge_chamfer') + gbd.cad.rule('shoulder_fillet');
room4hub = floor(free - 2 * beside + 1e-9);
[D_hub, hubFrom] = deal(gbd.cad.rule('hub_ratio') * hub.d, 'rule:hub_ratio');
least = gbd.cad.edit.rule('hub_ratio_min') * hub.d;
if isfield(hub, 'D')
    [D_hub, least, hubFrom] = deal(hub.D, hub.least, 'calc:gbd.cad.plan.splineHub');
end
tight = D_hub > free - 2 * beside;
if tight && room4hub >= least
    [D_hub, hubFrom, tight] = deal(room4hub, 's.ds, s.dp, s.brg.d_pin', false);
end
D = s.ds + 2 * s.dp;
d_sun = s.ds + 2 * s.m + 2 * c;
if ~(hub.d > 0 && hub.L >= 0 && max([hub.d, d_sun, D_hub * (hub.L > 0)]) < D)
    error('gbd:cad:carrier', 'The bores of the carrier must be above zero and inside its plates of %.4g mm.', D);
end
theta = pi / 2 + pi / N + 2 * pi * (0:N - 1).' / N;
pins = a * [cos(theta), sin(theta)];
holes = [pins, repmat(d_pin, N, 1)];

% the posts
r_ar = (s.ds + 2 * s.dp) / 2 - s.m;
if isfield(s, 'dar') && ~isempty(s.dar)
    r_ar = s.dar / 2;
end
room = [2 * a * sin(pi / N) - (s.dp + 2 * s.m) - 2 * c, ...
    2 * min(a - (s.ds / 2 + s.m) - c, r_ar - a - c)];
posts = all(room >= THIN);

z = [0, tc, tc + gap, 2 * tc + gap];
plateA = tube(d_sun / 2, D / 2, z(1), z(2));
plateB = tube(hub.d / 2, D / 2, z(3), z(4));
if hub.L > 0
    plateB = path([hub.d / 2, z(3); D / 2, z(3); D / 2, z(4); D_hub / 2, z(4); ...
        D_hub / 2, z(4) + hub.L; hub.d / 2, z(4) + hub.L]);
end
step = 360 / N;
feats = {'PlateA', 'Shaft', 1, struct('profile', plateA)
    'PlateB', 'Shaft', 1, struct('profile', plateB)};
V = tc * (pi / 2 * D^2 - housingArea([], [0 0 d_sun; holes]) - housingArea([], [0 0 hub.d; holes])) ...
    + pi / 4 * (D_hub^2 - hub.d^2) * hub.L;
if posts
    [post, room(1)] = postOutline(a, room, theta(1) + pi / N);
    V = V + N * gap * gbd.cad.profileArea(post);
    feats = [feats; {'Post', 'Pad', 1, struct('outline', post, 'z0', z(2), 'z1', z(3))
        'PostPattern', 'CircPattern', N, struct('of', 'Post', 'step', step)}];
end
feats = [feats; {'PinHole', 'Pocket', 1, struct('circles', holes(1, :), 'z0', z(1), 'z1', z(4))
    'PinHolePattern', 'CircPattern', N, struct('of', 'PinHole', 'step', step)}];

p = gbd.cad.newPart(id, 'carrier');
p.group = max([1, str2double(regexp(p.id, '\d$', 'match'))]);
p.make_buy = 'make';
p.material = 'carb_steel';
p.qty = 1;
p.volume_mm3 = V;
p.mass_kg = V * gbd.cad.material(p.material).rho * p.fill;
p.features = cell2struct([feats(:, 1:2), repmat({'PartBody'}, size(feats, 1), 1), feats(:, 3:4)], ...
    {'name', 'type', 'body', 'count', 'args'}, 2).';

rows = {
    'plate_d', D, 'mm', 's.ds, s.dp'
    'plate_t', tc, 'mm', 'rule:carrier_plate_ratio'
    'plate_gap', gap, 'mm', 's.b, rule:planet_side_clearance'
    'd_sun_bore', d_sun, 'mm', 'rule:running_clearance'
    'd_hub', hub.d, 'mm', 'hub'
    'n_pins', N, '–', 't.N'
    'pin_circle_d', 2 * a, 'mm', 's.ds, s.dp'
    'd_pin', d_pin, 'mm', 's.brg.d_pin'};
if hub.L > 0
    rows = [rows; {'hub_d_out', D_hub, 'mm', hubFrom; 'hub_length', hub.L, 'mm', 'hub'}];
end
if posts
    rows = [rows; {'post_w', room(1), 'mm', 'rule:running_clearance'
        'post_t', room(2), 'mm', 'rule:running_clearance'}];
end
p.params = cell2struct(rows, {'name', 'value', 'unit', 'source'}, 2).';

faces = cell(0, 6);
lines = {'AXIS_Z', 'line', NaN, 'axis', [0 0]; 'REF_A', 'plane', z(4), 'axial', [0 0]};
for k = 1:N
    faces(end + 1, :) = {sprintf('pin_bore_%d', k), 'pin_bore', d_pin, z(1), z(4), pins(k, :)}; %#ok<AGROW>
    lines(end + 1, :) = {sprintf('AXIS_P%d', k), 'line', NaN, 'axis', pins(k, :)}; %#ok<AGROW>
end
faces = [faces; {
    'hub', 'seat', hub.d, z(3), z(4) + hub.L, [0 0]
    'plate_a', 'shoulder', NaN, z(2), z(2), [0 0]
    'plate_b', 'shoulder', NaN, z(3), z(3), [0 0]
    'face_b', 'shoulder', NaN, z(4), z(4), [0 0]}];
p.surfaces = cell2struct(faces, {'id', 'type', 'd', 'z0', 'z1', 'center'}, 2).';
p.refs = cell2struct(lines, {'name', 'type', 'z', 'use', 'center'}, 2).';

if ~posts
    p.findings(end + 1) = finding('carrier_post_narrow', c, max(room(1), 0), max(room(2), 0), THIN);
end
if hub.d >= free
    p.findings(end + 1) = finding('carrier_hub_wide', hub.d, free);
elseif hub.L > 0 && tight
    p.findings(end + 1) = finding('carrier_hub_over_pins', D_hub, beside, room4hub, least);
end
end

function f = finding(code, varargin)
msg = gbd.calc.shared.say(['cadshaft_' code], varargin{:});
f = struct('code', code, 'msg_tr', msg{1}, 'msg_en', msg{2});
end

function [seg, width] = postOutline(a, size, phi)
% The outline of a post on the radius a at the angle phi, size = [width thickness]: three
% straight sides and an arc about the axis; [x y], anticlockwise. width is the one it has.
r_i = a - size(2) / 2;
R = a + size(2) / 2;
v = min(size(1) / 2, sqrt(R^2 - r_i^2));   % a very wide post ends where the arc meets the inner side
width = 2 * v;
u = sqrt(R^2 - v^2);
turn = [cos(phi), sin(phi); -sin(phi), cos(phi)];
seg = path([r_i, v; r_i, -v; u, -v; u, v] * turn);
seg(3) = struct('type', 'arc', 'p', seg(3).p, 'c', [0 0], 'ccw', true);
if u - r_i < 1e-9
    seg = seg([1 3]);
end
end

function seg = tube(r_i, r_o, z0, z1)
seg = path([r_i z0; r_o z0; r_o z1; r_i z1]);
end

function seg = path(xy)
% The closed path of straight edges through the rows of xy.
next = circshift(xy, -1);
for k = size(xy, 1):-1:1
    seg(k) = struct('type', 'line', 'p', [xy(k, :); next(k, :)], 'c', [], 'ccw', false);
end
end
