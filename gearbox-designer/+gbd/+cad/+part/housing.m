function p = housing(id, spec)
%HOUSING One half of the housing: shell, walls, bearing seats and the joint flange.
%   p = gbd.cad.part.housing(id, spec), a part of gbd.cad.newPart. Lengths in mm, in the
%   frame of the assembly: the output axis is z, z = 0 the rear face of the housing, an
%   offset input axis lies towards +y. Fields of spec:
%     half     'rear' (closed at z0, open at the joint z1) or 'front' (open at z0, closed at z1)
%     z0, z1   the ends of the half
%     joint    z of the parting plane, z1 of the rear and z0 of the front half
%     zones    struct array with z0, z1 and circles, rows [x y D]: the outside of the housing is
%              the outline around the circles (gbd.cad.hullOutline). The zones of the whole
%              housing can be given to both halves; each takes its own share. Where two
%              zones meet, one outline must hold the other
%     walls    struct array with z, seats and passes. A wall at the closed end is the end
%              wall, z its outer face; any other z is the middle plane of an inner wall
%                seats   rows [x y D B], the outer diameter and width of a bearing. Seats of one
%                        wall on one axis lie side by side, from the outer face of an end wall
%                        inwards, about the middle plane of an inner wall. A fifth column z0
%                        gives the first face of each seat instead; its boss may then stand out
%                        of the half. Seats that do not reach a face of the wall are made longer
%                        up to it, so that the hole goes through
%                passes  rows [x y d], a hole through the wall for a shaft without a bearing
%                hold    optional, [] or what holds the ring gear of the one seat of this wall
%                        (gbd.cad.plan.ringHold): the sleeve is then sleeve_d wide from
%                        z_sleeve(1) to (2), with a lip, a groove and the grooves of the pins
%                side    optional, for the seats of an inner wall: 1 or -1 starts them at the
%                        far face of the wall and leads them towards larger or smaller z, where
%                        a part turns close to the other side; 0 or [] about its middle plane
%     ribs     optional, a struct array of the args of gussets (gbd.cad.part.gussetAt), those
%              round a nose of this half (gbd.cad.plan.ribs)
%     wall     wall thickness; [] or missing: rule housing_wall
%     bolt     optional, thread and class of the bolts of the joint (gbd.cad.plan.jointSize);
%              left out or []: M6 8.8
%     dowels   true for two holes of housing_dowel_d in the flange ('DowelHoles', a pocket),
%              for the dowels that centre the parts on each other
%
%   Features in the order they are built, so that each cut goes through what is before it:
%     'Shell'          the outer outline of a zone ('Pad'); 'Shell_2', ... for more zones
%     'Flange'         the outline at the joint, larger all round by the width its bolts ask for and
%                      housing_flange_t thick ('Pad')
%     'Rib_<k>'        a gusset between a nose and the wall it stands on ('Pad' with the
%                      args of gbd.cad.part.gussetAt)
%     'Cavity'         the outline moved inwards by the wall ('Pocket'), the wall short of the
%                      closed end and of a step to a smaller zone; 'Cavity_2', ...
%     'Wall_<k>'       an inner wall ('Pad'), its edge in the middle of the shell
%     'Boss_<k>'       around seat k: the diameter D and twice the wall, the width B, at
%                      least that of the wall ('Pad')
%     'Bore_<k>'       seat k, then the passes ('Pocket')
%     'RingLip', 'RingGroove', 'RingEntry', 'PinGrooves'   of a ring gear that is held: the
%                      bore of the lip, the groove of the snap ring, the bore ahead of it, the
%                      grooves of all pins in one 'Pocket', from the lip to the open end of
%                      the sleeve, so that the pins can be pushed in after the ring
%     'FlangeHoles'    one 'Pocket' with all bolt holes, evenly spaced along the middle line of
%                      the flange, at most housing_bolt_pitch apart (gbd.cad.plan.jointSize)
%   args of a pad or pocket: outline (a path [x y]) or circles (rows [x y d]), the other [],
%   and z0, z1. The flange and its holes follow the largest outline at the joint, so both
%   halves have them alike.
%
%   Volume in closed form: between two neighbouring z of the features the section does not
%   change; its area is that of the outlines and discs together, less the bores. Bosses may
%   therefore run into the shell or into each other. Findings: housing_seat_outside (a seat
%   or pass cuts the inner face of the shell; one wholly beside a nose has a boss of its own
%   there), housing_seats_meet (two bearings run into each other). Group 4, material a357.
%     surfaces  bolt_holes (bolt_hole) and dowel_holes (dowel_hole), each all holes of its
%               kind together; seat_<k> (bearing_seat_housing), joint (joint_face), flange
%               (flange_face, the side of the bolt heads)
%     refs      AXIS_Z (the output axis); REF_A in the joint; with a seat off the output axis
%               also AXIS_<k>, the axis of seat k, for every seat; each with its place center
%     params    source 'spec.<field>' for a value of the call, 'rule:<id>' for a rule
%   Error gbd:cad:housing for zones, walls or a joint that do not make a housing.

rear = strcmp(spec.half, 'rear');
if ~rear && ~strcmp(spec.half, 'front')
    bad('half must be ''rear'' or ''front''');
end
TOL = 1e-6;
w = gbd.cad.rule('housing_wall');
source = 'rule:housing_wall';
if isfield(spec, 'wall') && ~isempty(spec.wall)
    w = spec.wall;
    source = 'spec.wall';
end
bolt = [];
if isfield(spec, 'bolt')
    bolt = spec.bolt;
end
bolt = gbd.cad.plan.jointSize(bolt);
[width, t, d_bolt] = deal(bolt.width, gbd.cad.rule('housing_flange_t'), bolt.hole);
dowels = isfield(spec, 'dowels') && isequal(spec.dowels, true);
ends = [spec.z0, spec.z1];
if ends(2) - ends(1) <= w + t || abs(spec.joint - ends(1 + rear)) > TOL
    bad('a half must be longer than its end wall and flange and end at the joint');
end

% ---- the outside, the cavity and the flange
given = reshape(spec.zones, 1, []);
[~, order] = sort([given.z0]);
given = given(order);
at = given([given.z0] <= spec.joint + TOL & [given.z1] >= spec.joint - TOL);
zones = given(min([given.z1], ends(2)) - max([given.z0], ends(1)) > TOL);
n = numel(zones);
if n == 0 || zones(1).z0 > ends(1) + TOL || zones(n).z1 < ends(2) - TOL ...
        || any(abs([zones(1:n - 1).z1] - [zones(2:n).z0]) > TOL)
    bad('the zones must follow each other from one end of the half to the other');
end
Z = [max([zones.z0], ends(1)); min([zones.z1], ends(2))].';
C = Z;                                     % the cavity of each zone
C(1, 1) = C(1, 1) + w * rear;
C(n, 2) = C(n, 2) - w * ~rear;
[outer, inner] = deal(cell(1, n));
area = zeros(1, n);
for k = 1:n
    [outer{k}, area(k)] = gbd.cad.hullOutline(zones(k).circles);
    inner{k} = gbd.cad.hullOutline(movedCircles(zones(k).circles, -2 * w));
end
for k = 1:n - 1
    nested(zones(k), zones(k + 1));
    shift = w * sign(area(k + 1) - area(k));             % the step's plate lies in the larger zone
    if abs(area(k + 1) - area(k)) > 1e-9 * area(k)
        C(k, 2) = C(k, 2) + shift;
        C(k + 1, 1) = C(k + 1, 1) + shift;
    end
end
if any(C(:, 2) - C(:, 1) <= 0)
    bad('a zone is no longer than the walls at its ends');
end
if numel(at) > 1
    nested(at(1), at(2));
end
[~, k] = max(arrayfun(@(q) areaOf(q.circles), at));
[flange, bolts, pins] = jointRing(at(k).circles, bolt);
flangeZ = spec.joint + t * [-rear, ~rear];

% ---- the walls with their seats and passes
walls = zeros(0, 2);
[seats, passes] = deal(zeros(0, 6));                     % x y D z0 z1 z of the wall
rings = zeros(0, 6);                                     % what is cut out beside a ring gear
[ringNames, ringPins, sleeves] = deal({}, {}, zeros(0, 4));       % sleeves: seat, D z0 z1
for q = reshape(spec.walls, 1, [])
    atEnd = abs(q.z - ends(2 - rear)) <= TOL;
    zw = q.z + w * [-1, 1] / 2;
    if atEnd
        zw = q.z + w * [-~rear, rear];
    end
    if zw(1) < ends(1) - TOL || zw(2) > ends(2) + TOL
        bad(sprintf('the wall at z = %.4g mm lies outside the half', q.z));
    end
    if ~atEnd
        walls(end + 1, :) = zw; %#ok<AGROW>
    end
    side = 0;
    if isfield(q, 'side') && ~isempty(q.side)
        side = q.side;
    end
    left = q.seats;
    if size(left, 2) > 4
        given = [left(:, [1 2 3 5]), left(:, 5) + left(:, 4), repmat(q.z, size(left, 1), 1)];
        seats = [seats; seatsThrough(given, zw, TOL)]; %#ok<AGROW>
        left = [];
    end
    while ~isempty(left)
        on = hypot(left(:, 1) - left(1, 1), left(:, 2) - left(1, 2)) < TOL;
        S = left(on, :);
        left = left(~on, :);
        S(end, 4) = S(end, 4) + max(0, w - sum(S(:, 4)));
        far = cumsum(S(:, 4));
        span = [far - S(:, 4), far];
        if atEnd && rear || ~atEnd && side > 0
            span = zw(1) + span;
        elseif atEnd || side < 0
            span = zw(2) - fliplr(span);
        else
            span = q.z - far(end) / 2 + span;
        end
        seats = [seats; S(:, 1:3), span, repmat(q.z, size(S, 1), 1)]; %#ok<AGROW>
    end
    if isfield(q, 'hold') && ~isempty(q.hold)
        h = q.hold;
        if h.groove_z(1) < h.lip_z(1)                    % the open end lies towards smaller z
            entry = [h.z_sleeve(1), h.groove_z(1)];
            slot = [h.z_sleeve(1), seats(end, 5)];       % the pins come in from there as well
        else
            entry = [h.groove_z(2), h.z_sleeve(2)];
            slot = [seats(end, 4), h.z_sleeve(2)];
        end
        Dr = seats(end, 3);
        rings = [rings; 0 0 h.lip_d h.lip_z q.z; 0 0 h.groove_d h.groove_z q.z; 0 0 Dr entry q.z]; %#ok<AGROW>
        ringNames = [ringNames, {'RingLip', 'RingGroove', 'RingEntry'}]; %#ok<AGROW>
        ringPins{end + 1} = [Dr / 2 * cosd(h.at(:)), Dr / 2 * sind(h.at(:)), ...
            repmat([h.d, slot, q.z], h.n, 1)]; %#ok<AGROW>
        sleeves(end + 1, :) = [size(seats, 1), h.sleeve_d, h.z_sleeve]; %#ok<AGROW>
    end
    for r = reshape(q.passes, [], 3).'
        passes(end + 1, :) = [r.', zw, q.z]; %#ok<AGROW>
    end
end
holes = [seats; passes];
bosses = seats + [0 0 2 * w 0 0 0];
for s = sleeves.'
    bosses(s(1), 3:5) = s(2:4).';
end
allHoles = [holes; rings; vertcat(ringPins{:}, zeros(0, 6))];

% ---- the features
feats = cell(0, 4);
for k = 1:n
    feats(end + 1, :) = {numbered('Shell', k), 'Pad', 1, solid(outer{k}, [], Z(k, :))}; %#ok<AGROW>
end
feats(end + 1, :) = {'Flange', 'Pad', 1, solid(flange, [], flangeZ)};
ribs = [];
if isfield(spec, 'ribs')
    ribs = reshape(spec.ribs, 1, []);
end
for k = 1:numel(ribs)
    feats(end + 1, :) = {sprintf('Rib_%d', k), 'Pad', 1, ribs(k)}; %#ok<AGROW>
end
for k = 1:n
    feats(end + 1, :) = {numbered('Cavity', k), 'Pocket', 1, solid(inner{k}, [], C(k, :))}; %#ok<AGROW>
end
for k = 1:size(walls, 1)
    on = find(Z(:, 1) < walls(k, 2) - TOL & Z(:, 2) > walls(k, 1) + TOL);
    [~, small] = min(area(on));                          % at a step the larger zone has its plate
    edge = gbd.cad.hullOutline(movedCircles(zones(on(small)).circles, -w));
    feats(end + 1, :) = {sprintf('Wall_%d', k), 'Pad', 1, solid(edge, [], walls(k, :))}; %#ok<AGROW>
end
for k = 1:size(seats, 1)
    feats(end + 1, :) = {sprintf('Boss_%d', k), 'Pad', 1, solid([], bosses(k, 1:3), bosses(k, 4:5))}; %#ok<AGROW>
end
for k = 1:size(holes, 1)
    feats(end + 1, :) = {sprintf('Bore_%d', k), 'Pocket', 1, solid([], holes(k, 1:3), holes(k, 4:5))}; %#ok<AGROW>
end
for k = 1:size(rings, 1)
    feats(end + 1, :) = {ringNames{k}, 'Pocket', 1, solid([], rings(k, 1:3), rings(k, 4:5))}; %#ok<AGROW>
end
for k = 1:numel(ringPins)
    q = ringPins{k};
    feats(end + 1, :) = {numbered('PinGrooves', k), 'Pocket', 1, solid([], q(:, 1:3), q(1, 4:5))}; %#ok<AGROW>
end
feats(end + 1, :) = {'FlangeHoles', 'Pocket', 1, ...
    solid([], [bolts, repmat(d_bolt, size(bolts, 1), 1)], flangeZ)};
if dowels
    d_dowel = gbd.cad.rule('housing_dowel_d');
    feats(end + 1, :) = {'DowelHoles', 'Pocket', 1, solid([], [pins, repmat(d_dowel, 2, 1)], flangeZ)};
end

p = gbd.cad.newPart(id, 'housing');
p.group = 4;
p.make_buy = 'make';
p.material = 'a357';
p.qty = 1;
p.features = cell2struct([feats(:, 1:2), repmat({'PartBody'}, size(feats, 1), 1), feats(:, 3:4)], ...
    {'name', 'type', 'body', 'count', 'args'}, 2).';

% ---- the volume, section by section
cuts = unique([Z(:); C(:); flangeZ(:); walls(:); reshape(allHoles(:, 4:5), [], 1); reshape(bosses(:, 4:5), [], 1); ribEnds(ribs)]);
V = 0;
for k = 1:numel(cuts) - 1
    z = (cuts(k) + cuts(k + 1)) / 2;
    in = @(X) X(:, 1) < z & X(:, 2) > z;
    B = bosses(in(bosses(:, 4:5)), 1:3);
    H = allHoles(in(allHoles(:, 4:5)), 1:3);
    shell = outer(in(Z));
    if in(flangeZ)
        shell = {flange};
    end
    cavity = inner(in(C));
    if isempty(shell)                                    % a boss that stands out of the half
        A = housingArea([], [B; H]);
    elseif isempty(cavity) || any(in(walls))
        A = housingArea(shell{1}, [B; H]);
    else                                                 % bores lie in their bosses here
        A = housingArea(shell{1}, B) - housingArea(cavity{1}, B) + housingArea([], B);
    end
    A = A + sum(arrayfun(@(q) ribArea(q, z), ribs));      % the gussets, linear along z
    V = V + (A - housingArea([], H)) * (cuts(k + 1) - cuts(k));
end
p.volume_mm3 = V - size(bolts, 1) * pi / 4 * d_bolt^2 * t;
if dowels
    p.volume_mm3 = p.volume_mm3 - 2 * pi / 4 * d_dowel^2 * t;
end
p.mass_kg = p.volume_mm3 * gbd.cad.material(p.material).rho * p.fill;

% ---- parameters, surfaces, references, findings
rows = {
    'length', ends(2) - ends(1), 'mm', 'spec.z0, spec.z1'
    'wall', w, 'mm', source
    'flange_w', width, 'mm', 'spec.bolt'
    'flange_t', t, 'mm', 'rule:housing_flange_t'
    'd_bolt', bolt.d, 'mm', 'spec.bolt'
    'd_bolt_hole', d_bolt, 'mm', 'spec.bolt'
    'n_bolts', size(bolts, 1), '–', 'rule:housing_bolt_pitch'};
if dowels
    rows(end + 1, :) = {'n_dowels', size(pins, 1), '–', 'rule:housing_dowel_d'};
    rows(end + 1, :) = {'d_dowel', d_dowel, 'mm', 'rule:housing_dowel_d'};
end
for q = reshape(spec.walls, 1, [])
    if isfield(q, 'hold') && ~isempty(q.hold)
        h = q.hold;
        calc = 'calc:gbd.cad.plan.ringHold';
        rows = [rows; {'ring_pins_n', h.n, '–', calc; 'ring_pins_d', h.d, 'mm', calc; 'ring_sleeve_d', h.sleeve_d, 'mm', calc
            'ring_lip_d', h.lip_d, 'mm', calc; 'ring_lip_t', diff(h.lip_z), 'mm', 'rule:housing_wall'
            'ring_groove_d', h.groove_d, 'mm', 'rule:ring_snap_depth'; 'ring_groove_w', diff(h.groove_z), 'mm', 'rule:ring_snap_t'}]; %#ok<AGROW>
    end
end
if ~isempty(ribs)
    rows = [rows; {'ribs_n', numel(ribs), '–', 'rule:rib_n'; 'ribs_t', ribs(1).t, 'mm', 'rule:rib_t_ratio'
        'ribs_L', abs(diff(ribs(1).z)), 'mm', 'rule:rib_L_ratio'}];
end
circles = unique(vertcat(zones.circles), 'rows', 'stable');
for k = 1:size(circles, 1)
    rows(end + 1, :) = {sprintf('outline_d_%d', k), circles(k, 3), 'mm', 'spec.zones'}; %#ok<AGROW>
end
faces = cell(0, 6);
lines = {'AXIS_Z', 'line', NaN, 'axis', [0 0]; 'REF_A', 'plane', spec.joint, 'axial', [0 0]};
offset = any(hypot(seats(:, 1), seats(:, 2)) > TOL);
for k = 1:size(seats, 1)
    q = seats(k, :);
    rows(end + 1, :) = {sprintf('seat_d_%d', k), q(3), 'mm', 'spec.walls'}; %#ok<AGROW>
    rows(end + 1, :) = {sprintf('seat_b_%d', k), q(5) - q(4), 'mm', 'spec.walls'}; %#ok<AGROW>
    faces(end + 1, :) = {sprintf('seat_%d', k), 'bearing_seat_housing', q(3), q(4), q(5), q(1:2)}; %#ok<AGROW>
    if offset
        lines(end + 1, :) = {sprintf('AXIS_%d', k), 'line', NaN, 'axis', q(1:2)}; %#ok<AGROW>
    end
end
back = flangeZ(2 - rear);
faces = [faces; {'joint', 'joint_face', NaN, spec.joint, spec.joint, [0 0]
    'flange', 'flange_face', NaN, back, back, [0 0]
    'bolt_holes', 'bolt_hole', d_bolt, flangeZ(1), flangeZ(2), [0 0]}];
if dowels
    faces(end + 1, :) = {'dowel_holes', 'dowel_hole', d_dowel, flangeZ(1), flangeZ(2), [0 0]};
end
p.params = cell2struct(rows, {'name', 'value', 'unit', 'source'}, 2).';
p.surfaces = cell2struct(faces, {'id', 'type', 'd', 'z0', 'z1', 'center'}, 2).';
p.refs = cell2struct(lines, {'name', 'type', 'z', 'use', 'center'}, 2).';

for k = 1:size(holes, 1)
    q = holes(k, :);
    fits = true;                                         % in each zone it passes through
    for i = find(Z(:, 1) < q(5) - TOL & Z(:, 2) > q(4) + TOL).'
        A = housingArea(outer{i}, zeros(0, 3)) + housingArea([], q(1:3));
        beside = housingArea(outer{i}, q(1:3)) >= A * (1 - 1e-9);    % in a boss of its own
        fits = fits && (beside || housingArea(inner{i}, q(1:3)) <= housingArea(inner{i}, zeros(0, 3)) * (1 + 1e-9));
    end
    if ~fits
        p.findings(end + 1) = finding('housing_seat_outside', q(6), q(3));
    end
end
for i = 1:size(seats, 1)
    for j = i + 1:size(seats, 1)
        d = hypot(seats(i, 1) - seats(j, 1), seats(i, 2) - seats(j, 2));
        if d < (seats(i, 3) + seats(j, 3)) / 2 - TOL ...
                && min(seats([i j], 5)) - max(seats([i j], 4)) > TOL
            p.findings(end + 1) = finding('housing_seats_meet', seats(i, 6), seats(i, 3), seats(j, 3), d);
        end
    end
end
end

function z = ribEnds(ribs)
z = zeros(0, 1);
if ~isempty(ribs)
    z = reshape([ribs.z0, ribs.z1], [], 1);
end
end

function A = ribArea(q, z)
% The part of the section of a gusset outside the nose it leans on, whose radius is r(3).
A = 0;
if z > q.z0 && z < q.z1
    R = q.r(3);
    under = R^2 * asin(q.t / (2 * R)) + q.t / 2 * sqrt(R^2 - q.t^2 / 4);
    A = interp1(q.z, q.r(2:3), z) * q.t - under;
end
end

function bad(why)
error('gbd:cad:housing', 'The specification makes no housing: %s.', why);
end

function f = finding(code, varargin)
msg = gbd.calc.shared.say(['cadshaft_' code], varargin{:});
f = struct('code', code, 'msg_tr', msg{1}, 'msg_en', msg{2});
end

function s = numbered(name, k)
s = name;
if k > 1
    s = sprintf('%s_%d', name, k);
end
end

function a = solid(outline, circles, z)
% The args of a pad or pocket.
a = struct('outline', outline, 'circles', circles, 'z0', z(1), 'z1', z(2));
end

function nested(a, b)
% One outline must hold the other where two zones meet.
A = [areaOf(a.circles), areaOf(b.circles), areaOf([a.circles; b.circles])];
if A(3) > max(A(1:2)) * (1 + 1e-9)
    bad('where two zones meet, one outline must hold the other');
end
end

function A = areaOf(circles)
[~, A] = gbd.cad.hullOutline(circles);
end
