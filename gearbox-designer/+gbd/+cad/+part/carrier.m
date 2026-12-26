function p = carrier(id, t, s, hub, flex)
%CARRIER The planet carrier: two plates, the posts between the planets and the pin holes.
%   p = gbd.cad.part.carrier(id, t, s, hub), a part of gbd.cad.newPart. Lengths in mm.
%     t     the tooth set: N, the number of planets
%     s     the stage: m, b, ds, dp and brg.d_pin (the output of the stage sizing); dar, when
%           the ring has a tip diameter of its own; plate_t and plate_from (gbd.cad.plan.plates)
%     hub   the bore of plate B on the shaft the carrier drives; or a struct with the bore d
%           and the length L of a hub beyond the plate. Its diameter is hub_ratio d, or the
%           whole number of mm that fits between the pin holes where that is less. Between the
%           hub and a hole stay the edge break of the hole, shaft_edge_chamfer, and the fillet
%           at the foot of the hub, shoulder_fillet. Below hub_ratio_min d (gbd.cad.edit.rule)
%           it is not made so thin: it keeps hub_ratio d, and the finding carrier_hub_over_pins
%           says so. With the fields D and least (gbd.cad.plan.splineHub) the hub has the
%           diameter D of its strength, and the finding names least
%   p = gbd.cad.part.carrier(id, t, s, hub, flex) for flexible pins, flex the sizes of
%   gbd.calc.housingfea.flexPin: only plate B holds them. Its holes have the diameter of the seat and stand in
%   bosses as high as the seat is long, and the plate is plate_t thick. The holes of plate A let the sleeve
%   through. With flex.ring = [r0 r1], the radii of the rim of a coupling with thin discs, a
%   ring on plate B as high as the bosses carries that rim; [] for none.
%   Frame: z = 0 is the outer face of plate A, on the side of the sun's shaft. The plates
%   stand b + 2 c_s apart, c_s = planet_side_clearance: the planets turn between them with c_s
%   to either side, from t_c + c_s to t_c + c_s + b. x and y as in the 3-D view:
%   the planets at theta_k = pi/2 + pi/N + 2 pi k/N, k = 0..N-1, on the radius
%   a = (ds + dp)/2.
%
%   Plates: diameter ds + 2 dp, thickness t_c (gbd.cad.plan.carrierPlate). Plate A lets
%   the sun through: its bore is the sun's tip diameter and twice running_clearance (c).
%   Posts: N, midway between the planets on the radius a, with parallel sides:
%     width      2 a sin(pi/N) - d_ap - 2 c         along the circle, between two planets
%     thickness  2 min(a - r_as - c, r_ar - a - c)  along the radius, between sun and ring
%   The outer side is an arc about the axis, so that the corners keep the clearance to the
%   ring as well (a flat side leaves a corner nearer to it than its middle). Where one of the
%   two sizes is below 5 mm (assumption of the app: a thinner post joins nothing) the carrier
%   has no posts and the finding carrier_post_narrow. A post meets both plates with a fillet
%   on its two sides towards the planets (gbd.cad.plan.postFillet), where it bends.
%
%   Volume in closed form: the discs less the area that bore and pin holes take together,
%   so that it also holds where the bore of plate B meets the pin holes (finding
%   carrier_hub_wide), the posts with their fillets and the hub. The group is that of the stage in the id (1 without
%   one), the material carb_steel.
%     features  'PlateA', 'PlateB' ('Shaft', args.profile); 'Post' ('Pad', args.outline,
%               z0, z1), 'PostPattern' ('CircPattern', args.of, step in degrees);
%               'PostFillet' ('Fillet': the closed path args.sketch in the plane across the
%               radius at args.angle_deg, a post with its four fillets, carried along that
%               radius from r0 to r1), 'PostFilletPattern';
%               'PinHole' ('Pocket', args.circles with the rows [x y d], z0, z1),
%               'PinHolePattern'; with flexible pins 'Boss', 'BossPattern', and 'PinHole' in plate A,
%               'PinSeat' and 'PinSeatPattern' in plate B
%     surfaces  pin_bore_<k> (pin_bore, through both plates; for a flexible pin its seat), hub (seat), plate_a and plate_b
%               (shoulder, the faces towards the planets), face_b (shoulder, the outer face of
%               plate B)
%     refs      AXIS_Z, REF_A in the outer face of plate B, AXIS_P<k> the axis of pin hole k;
%               each with its place center [x y]
%     params    source 's.<field>', 't.<field>', 'hub' for a value of the call, 'rule:<id>'
%   Error gbd:cad:carrier for a bore that is not above zero or takes the whole plate.

THIN = 5;                                  % mm
c = gbd.cad.rule('running_clearance');
[tc, tcFrom] = gbd.cad.plan.carrierPlate(s);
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
[tB, high, seats, ring] = deal(tc, tc, holes, []);
isFlex = nargin > 4 && ~isempty(flex);
if isFlex
    [tB, high, d_pin, ring] = deal(flex.plate_t, flex.s_seat, flex.d_seat, flex.ring);
    holes(:, 3) = flex.hole;
    seats = [pins, repmat(d_pin, N, 1)];
end

% the posts
r_ar = (s.ds + 2 * s.dp) / 2 - s.m;
if isfield(s, 'dar') && ~isempty(s.dar)
    r_ar = s.dar / 2;
end
room = [2 * a * sin(pi / N) - (s.dp + 2 * s.m) - 2 * c, ...
    2 * min(a - (s.ds / 2 + s.m) - c, r_ar - a - c)];
posts = all(room >= THIN);

z = [0, tc, tc + gap, tc + gap + tB, tc + gap + high];
plateA = tube(d_sun / 2, D / 2, z(1), z(2));
plateB = tube(hub.d / 2, D / 2, z(3), z(4));
if hub.L > 0
    plateB = path([hub.d / 2, z(3); D / 2, z(3); D / 2, z(4); D_hub / 2, z(4); ...
        D_hub / 2, z(4) + hub.L; hub.d / 2, z(4) + hub.L]);
elseif ~isempty(ring) && high > tB
    plateB = path([hub.d / 2, z(3); D / 2, z(3); D / 2, z(4); ring(2), z(4); ring(2), z(5); ring(1), z(5); ...
        ring(1), z(4); hub.d / 2, z(4)]);
end
step = 360 / N;
feats = {'PlateA', 'Shaft', 1, struct('profile', plateA)
    'PlateB', 'Shaft', 1, struct('profile', plateB)};
V = tc * (pi / 4 * D^2 - housingArea([], [0 0 d_sun; holes])) + tB * (pi / 4 * D^2 - housingArea([], [0 0 hub.d; seats])) ...
    + pi / 4 * (D_hub^2 - hub.d^2) * hub.L;
if high > tB
    [boss, V] = bosses(V);
    feats = [feats; boss];
end
if posts
    phi = theta(1) + pi / N;
    [post, room(1), side] = postOutline(a, room, phi);
    V = V + N * gap * gbd.cad.profileArea(post);
    feats = [feats; {'Post', 'Pad', 1, struct('outline', post, 'z0', z(2), 'z1', z(3))
        'PostPattern', 'CircPattern', N, struct('of', 'Post', 'step', step)}];
    fillet = gbd.cad.plan.postFillet(room(1), side, gap, D);
    if fillet > 0                          % what two circles leave of the squares round them, at both plates
        V = V + N * (4 - pi) * fillet^2 * diff(side);
        feats = [feats; {'PostFillet', 'Fillet', 1, struct('sketch', filletOutline(room(1), z(2:3), fillet), ...
            'angle_deg', rad2deg(phi), 'r0', side(1), 'r1', side(2))
            'PostFilletPattern', 'CircPattern', N, struct('of', 'PostFillet', 'step', step)}];
    end
end
feats = [feats; {'PinHole', 'Pocket', 1, struct('circles', holes(1, :), 'z0', z(1), 'z1', z(4 - 2 * isFlex))
    'PinHolePattern', 'CircPattern', N, struct('of', 'PinHole', 'step', step)}];
if isFlex
    feats = [feats; {'PinSeat', 'Pocket', 1, struct('circles', seats(1, :), 'z0', z(3), 'z1', z(5))
        'PinSeatPattern', 'CircPattern', N, struct('of', 'PinSeat', 'step', step)}];
end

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
    'plate_t', tc, 'mm', tcFrom
    'plate_gap', gap, 'mm', 's.b, rule:planet_side_clearance'
    'd_sun_bore', d_sun, 'mm', 'rule:running_clearance'
    'd_hub', hub.d, 'mm', 'hub'
    'n_pins', N, '–', 't.N'
    'pin_circle_d', 2 * a, 'mm', 's.ds, s.dp'
    'd_pin', d_pin, 'mm', 's.brg.d_pin'};
if hub.L > 0
    rows = [rows; {'hub_d_out', D_hub, 'mm', hubFrom; 'hub_length', hub.L, 'mm', 'hub'}];
end
if isFlex
    calc = 'calc:gbd.calc.housingfea.flexPin';
    rows{strcmp(rows(:, 1), 'd_pin'), 4} = calc;
    rows = [rows; {'plate_b_t', tB, 'mm', calc; 'pin_seat_L', high, 'mm', calc; 'boss_d', flex.boss, 'mm', calc
        'pin_pass_d', flex.hole, 'mm', calc}];
    if ~isempty(ring)
        rows = [rows; {'rim_d_out', 2 * ring(2), 'mm', 'calc:gbd.cad.plan.diaphragms'
            'rim_d_in', 2 * ring(1), 'mm', 'calc:gbd.cad.plan.diaphragms'}];
    end
end
if posts
    rows = [rows; {'post_w', room(1), 'mm', 'rule:running_clearance'
        'post_t', room(2), 'mm', 'rule:running_clearance'}];
    if fillet > 0
        rows = [rows; {'post_fillet', fillet, 'mm', 'calc:gbd.cad.plan.postFillet'}];
    end
end
p.params = cell2struct(rows, {'name', 'value', 'unit', 'source'}, 2).';

faces = cell(0, 6);
face = z(4 + ~isempty(ring));                          % where the coupling sits, or plate B ends
lines = {'AXIS_Z', 'line', NaN, 'axis', [0 0]; 'REF_A', 'plane', face, 'axial', [0 0]};
for k = 1:N
    faces(end + 1, :) = {sprintf('pin_bore_%d', k), 'pin_bore', d_pin, z(1 + 2 * isFlex), z(5), pins(k, :)}; %#ok<AGROW>
    lines(end + 1, :) = {sprintf('AXIS_P%d', k), 'line', NaN, 'axis', pins(k, :)}; %#ok<AGROW>
end
faces = [faces; {
    'hub', 'seat', hub.d, z(3), z(4) + hub.L, [0 0]
    'plate_a', 'shoulder', NaN, z(2), z(2), [0 0]
    'plate_b', 'shoulder', NaN, z(3), z(3), [0 0]
    'face_b', 'shoulder', NaN, face, face, [0 0]}];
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

    function [f, V] = bosses(V)
        % The bosses of the seats on plate B, with the ring for the rim of the coupling.
        B = [pins, repmat(flex.boss, N, 1)];
        h = [min(hub.L, high - tB), max(high - tB - hub.L, 0)];
        cut = housingArea([], [0 0 hub.d; seats]) - pi / 4 * hub.d^2;
        V = V + h(1) * (housingArea([], [0 0 D_hub; B]) - pi / 4 * D_hub^2 - cut);     % beside the hub
        if isempty(ring)
            V = V + h(2) * (housingArea([], B) - cut);
        else
            V = V + h(2) * (housingArea([], [0 0 2 * ring(2); B]) - housingArea([], [0 0 2 * ring(1); B]) ...
                + N * pi / 4 * flex.boss^2 - cut);
        end
        seg = struct('type', 'arc', 'p', [1; 1] * (pins(1, :) + [flex.boss / 2, 0]), 'c', pins(1, :), 'ccw', true);
        f = {'Boss', 'Pad', 1, struct('outline', seg, 'z0', z(4), 'z1', z(5))
            'BossPattern', 'CircPattern', N, struct('of', 'Boss', 'step', step)};
    end
end

function f = finding(code, varargin)
msg = gbd.calc.shared.say(['cadshaft_' code], varargin{:});
f = struct('code', code, 'msg_tr', msg{1}, 'msg_en', msg{2});
end

function [seg, width, side] = postOutline(a, size, phi)
% The outline of a post on the radius a at the angle phi, size = [width thickness]: three
% straight sides and an arc about the axis; [x y], anticlockwise. width is the one it has, side the
% two radii between which its faces beside the planets run.
r_i = a - size(2) / 2;
R = a + size(2) / 2;
v = min(size(1) / 2, sqrt(R^2 - r_i^2));   % a very wide post ends where the arc meets the inner side
width = 2 * v;
u = sqrt(R^2 - v^2);
side = [r_i, u];
turn = [cos(phi), sin(phi); -sin(phi), cos(phi)];
seg = path([r_i, v; r_i, -v; u, -v; u, v] * turn);
seg(3) = struct('type', 'arc', 'p', seg(3).p, 'c', [0 0], 'ccw', true);
if u - r_i < 1e-9
    seg = seg([1 3]);
end
end

function seg = filletOutline(w, z, r)
% A post of the width w with its four fillets r, cut across the radius through its middle: rows [t z],
% t along the circumference, z the faces of the two plates.
h = w / 2;
seg = path([-h - r, z(1); h + r, z(1); h, z(1) + r; h, z(2) - r; h + r, z(2); -h - r, z(2); -h, z(2) - r; -h, z(1) + r]);
for k = [2 4 6 8]                          % each hollow, about a point beside the post
    out = 1 - 2 * (k > 4);
    up = any(k == [2 8]);
    seg(k) = struct('type', 'arc', 'p', seg(k).p, 'c', [out * (h + r), up * (z(1) + r) + ~up * (z(2) - r)], 'ccw', false);
end
if diff(z) - 2 * r < 1e-9                  % the two hollows of a side meet
    seg([3 7]) = [];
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
