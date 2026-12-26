function p = shaft(id, spec)
%SHAFT A stepped shaft: its profile, planned volume and functional surfaces.
%   p = gbd.cad.part.shaft(id, spec), a part of gbd.cad.newPart. Lengths in mm, z along the
%   axis of the shaft in the frame of the stations. Fields of spec:
%     d_o, d_i   outer and bore diameter (d_i 0 for a solid shaft)
%     stations   struct array with z0, z1, role and D_brg:
%                  'journal'  under a bearing of the outer diameter D_brg
%                  'seat'     under a gear, 'spline' under a splined hub
%                  'teeth'    a gear to be cut on the shaft (gbd.cad.part.gear), at most one
%                             and none with a flange
%                  'free'     neither (the shaft also runs through any gap)
%     flange     [] or its diameter d, thickness t and first face z (nose, where there is one,
%                the diameter of the shaft from the last shoulder to it); it is one with the
%                shaft and the bore goes on through it. The optional fields holes and dowels
%                have the rows [x y d] of the holes through it for bolts and for dowels
%     clear      optional: beside the teeth no shoulder nearer than this. Its bearing then counts
%                as one without a shoulder
%
%   The body is one revolved feature 'Body' of the diameter d_o from the first to the last
%   station or flange face, with
%     - a shoulder at a bearing: a collar of the diameter d_o + shoulder_ratio (D_brg - d_o)
%       against the ring, as wide as it is high (assumption of the app: a plain proportion
%       for a preliminary design) or as the room to the next station. Bearings that touch
%       share one;
%     - fillets shoulder_fillet in the corners of the steps, chamfers shaft_edge_chamfer on
%       the outer edges of the ends; both at most half of the edge they sit on.
%   Everything on the shaft has the bore d_o, so a shoulder must not lie in its way: without
%   a flange the bearings of each half stop at a shoulder on their inner side, the second one
%   left out where a gear or hub sits between them; with a flange all parts come from the
%   other end and stop at one shoulder, between the last bearing and the flange. Nothing passes
%   teeth either: each side is filled from its own end, and a bearing next to the teeth stops at
%   a shoulder on their side. The finding shaft_no_shoulder names the bearings left without
%   one, which a spacer or a nut holds.
%
%   Splines, keyways and threads are not modelled. The volume is that of the profile (Pappus,
%   gbd.cad.profileArea). Group 3 (shafts), material carb_steel.
%     features  'Body' ('Shaft'), args.profile; with holes in the flange 'PropellerHoles'
%               ('Pocket', args.circles)
%     surfaces  journal_<k> (bearing_seat_shaft), seat_<k> (seat, the shaft side of a
%               gear_bore), spline_<k> (spline_seat), shoulder_<k> (its face against the
%               bearing), flange (flange_face, its outer face), bolt_holes (bolt_hole) and
%               dowel_holes (dowel_hole) in it, each all holes of its kind together
%     refs      AXIS_Z; REF_A in the face of the first shoulder, without one in the first
%               end; each with its place center [x y]
%     params    source 'spec.<field>' for a value of the call, 'rule:<id>' for a rule
%   Error gbd:cad:shaft for diameters or stations that make no shaft.

[item, flange, lo, hi] = readSpec(spec);
[collar, bare] = shoulders(item, flange, spec, lo, hi);

% the outer radius along z: breaks z and the radius R of each length between them
steps = [lo, hi, spec.d_o / 2; collar(:, 1:3)];
nose = [];
if ~isempty(flange)
    steps(end + 1, :) = [flange.z, flange.z + flange.t, flange.d / 2];
    if isfield(flange, 'nose') && flange.nose < spec.d_o && flange.side > 0
        nose = flange.nose;                 % thinner from the last shoulder to the flange
        z1 = max([collar(:, 2); reshape([item.z1], [], 1)]);
        steps(1, 2) = z1;
        steps(end + 1, :) = [z1, flange.z, nose / 2];
        if ~(nose > spec.d_i)
            bad('the end of the shaft behind the flange is no thicker than its bore');
        end
    end
end
z = uniquetol(reshape(steps(:, 1:2), 1, []), 1e-9);
R = zeros(1, numel(z) - 1);
for k = 1:numel(R)
    mid = (z(k) + z(k + 1)) / 2;
    R(k) = max(steps(steps(:, 1) < mid & steps(:, 2) > mid, 3));
end
step = [true, diff(R) ~= 0];
R = R(step);
z = z([step, true]);

p = gbd.cad.newPart(id, 'shaft');
p.group = 3;
p.make_buy = 'make';
p.material = 'carb_steel';
p.qty = 1;
p.profile = outline(z, R, spec.d_i / 2);
[A, rc] = gbd.cad.profileArea(p.profile);
p.volume_mm3 = 2 * pi * rc * A;
p.mass_kg = p.volume_mm3 * gbd.cad.material(p.material).rho * p.fill;
p.features = struct('name', 'Body', 'type', 'Shaft', 'body', 'PartBody', 'count', 1, ...
    'args', struct('profile', p.profile));
[holes, dowels] = deal(zeros(0, 3));
if ~isempty(flange) && isfield(flange, 'holes')
    holes = reshape(flange.holes, [], 3);
end
if ~isempty(flange) && isfield(flange, 'dowels')
    dowels = reshape(flange.dowels, [], 3);
end
through = [holes; dowels];
if ~isempty(through)
    far = hypot(through(:, 1), through(:, 2));
    if any(far + through(:, 3) / 2 >= flange.d / 2) || any(far - through(:, 3) / 2 <= min([spec.d_o, nose]) / 2)
        bad('a bolt hole of the flange cuts its edge or the shaft');
    end
    p.features(2) = struct('name', 'PropellerHoles', 'type', 'Pocket', 'body', 'PartBody', 'count', 1, ...
        'args', struct('outline', [], 'circles', through, 'z0', flange.z, 'z1', flange.z + flange.t));
    p.volume_mm3 = p.volume_mm3 - pi / 4 * sum(through(:, 3).^2) * flange.t;
    p.mass_kg = p.volume_mm3 * gbd.cad.material(p.material).rho * p.fill;
end

rows = {
    'd_o', spec.d_o, 'mm', 'spec.d_o'
    'd_i', spec.d_i, 'mm', 'spec.d_i'
    'length', hi - lo, 'mm', 'spec.stations'
    'end_chamfer', gbd.cad.rule('shaft_edge_chamfer'), 'mm', 'rule:shaft_edge_chamfer'};
if numel(R) > 1
    rows(end + 1, :) = {'fillet', gbd.cad.rule('shoulder_fillet'), 'mm', 'rule:shoulder_fillet'};
end
faces = cell(0, 6);
count = struct('journal', 0, 'seat', 0, 'spline', 0);
types = struct('journal', 'bearing_seat_shaft', 'seat', 'seat', 'spline', 'spline_seat');
for s = item(~strcmp({item.role}, 'teeth'))
    count.(s.role) = count.(s.role) + 1;
    faces(end + 1, :) = {sprintf('%s_%d', s.role, count.(s.role)), types.(s.role), spec.d_o, ...
        s.z0, s.z1, [0 0]}; %#ok<AGROW>
end
for k = 1:size(collar, 1)
    rows(end + 1, :) = {sprintf('d_shoulder_%d', k), 2 * collar(k, 3), 'mm', 'rule:shoulder_ratio'}; %#ok<AGROW>
    faces(end + 1, :) = {sprintf('shoulder_%d', k), 'shoulder', NaN, collar(k, 4), collar(k, 4), [0 0]}; %#ok<AGROW>
end
if ~isempty(nose)
    rows(end + 1, :) = {'d_nose', nose, 'mm', 'spec.flange.nose'};
end
if ~isempty(flange)
    rows = [rows; {'flange_d', flange.d, 'mm', 'spec.flange.d'; 'flange_t', flange.t, 'mm', 'spec.flange.t'}];
    if ~isempty(holes)
        rows = [rows; {'flange_holes_n', size(holes, 1), '–', 'spec.flange.holes'
            'flange_holes_d', holes(1, 3), 'mm', 'spec.flange.holes'
            'flange_circle_d', 2 * hypot(holes(1, 1), holes(1, 2)), 'mm', 'spec.flange.holes'}];
    end
    if ~isempty(dowels)
        rows = [rows; {'flange_dowels_n', size(dowels, 1), '–', 'spec.flange.dowels'
            'flange_dowels_d', dowels(1, 3), 'mm', 'spec.flange.dowels'}];
    end
    out = flange.z + flange.t * (flange.side > 0);
    faces(end + 1, :) = {'flange', 'flange_face', NaN, out, out, [0 0]};
    if ~isempty(holes)
        faces(end + 1, :) = {'bolt_holes', 'bolt_hole', holes(1, 3), flange.z, flange.z + flange.t, [0 0]};
    end
    if ~isempty(dowels)
        faces(end + 1, :) = {'dowel_holes', 'dowel_hole', dowels(1, 3), flange.z, flange.z + flange.t, [0 0]};
    end
end
p.params = cell2struct(rows, {'name', 'value', 'unit', 'source'}, 2).';
p.surfaces = cell2struct(faces, {'id', 'type', 'd', 'z0', 'z1', 'center'}, 2).';
refA = lo;
if ~isempty(collar)
    refA = collar(1, 4);
end
p.refs = cell2struct({'AXIS_Z', 'line', NaN, 'axis', [0 0]; 'REF_A', 'plane', refA, 'axial', [0 0]}, ...
    {'name', 'type', 'z', 'use', 'center'}, 2).';
if ~isempty(bare)
    where = {'', ''};
    langs = {'tr', 'en'};
    for j = 1:2
        where{j} = strjoin(arrayfun(@(k) [gbd.ui.fmt(bare(k, 1), langs{j}) '–' gbd.ui.fmt(bare(k, 2), langs{j})], ...
            1:size(bare, 1), 'UniformOutput', false), '; ');
    end
    msg = gbd.calc.shared.say('cadshaft_shaft_no_shoulder', where);
    p.findings = struct('code', 'shaft_no_shoulder', 'msg_tr', msg{1}, 'msg_en', msg{2});
end
end

function [item, flange, lo, hi] = readSpec(spec)
% The stations other than free ones in the order of z, the flange ([] for none; with side 1
% at the end of larger z, -1 at the other) and the ends of the shaft.
ok = @(x) isnumeric(x) && isscalar(x) && isfinite(x);
if ~(ok(spec.d_o) && ok(spec.d_i) && spec.d_i >= 0 && spec.d_o > spec.d_i)
    bad('the bore must be smaller than the outer diameter');
end
st = reshape(spec.stations, 1, []);
flange = [];
if isfield(spec, 'flange') && ~isempty(spec.flange)
    flange = spec.flange;
    if ~(flange.d > spec.d_o && flange.t > 0)
        bad('the flange must be larger than the shaft');
    end
end
if isempty(st) || any([st.z1] <= [st.z0]) ...
        || ~all(ismember({st.role}, {'journal', 'seat', 'spline', 'teeth', 'free'}))
    bad('a station needs a length above zero and a known role');
end
[~, order] = sort([st.z0]);
st = st(order);
item = st(~strcmp({st.role}, 'free'));
if any([item(2:end).z0] < [item(1:end - 1).z1] - 1e-9)
    bad('two stations overlap');
end
teeth = nnz(strcmp({item.role}, 'teeth'));
if teeth > 1 || teeth && ~isempty(flange)
    bad('it carries one set of teeth at most, and none with a flange');
end
for s = item(strcmp({item.role}, 'journal'))
    if ~(ok(s.D_brg) && s.D_brg > spec.d_o)
        bad('a journal needs the outer diameter of its bearing');
    end
end
lo = min([st.z0]);
hi = max([st.z1]);
if ~isempty(flange)
    lo = min(lo, flange.z);
    hi = max(hi, flange.z + flange.t);
    flange.side = 1 - 2 * (flange.z + flange.t / 2 < (lo + hi) / 2);
    if any([item.z1] > flange.z + 1e-9) && any([item.z0] < flange.z + flange.t - 1e-9)
        bad('the flange must lie beyond the stations');
    end
end
end

function bad(why)
error('gbd:cad:shaft', 'The stations and diameters make no shaft: %s.', why);
end

function [collar, bare] = shoulders(item, flange, spec, lo, hi)
% The collars, rows [z0 z1 radius face] with face the side of the bearing, and the bearings
% without a shoulder, rows [z0 z1].
TOUCH = 1e-6;
% bearings that touch are one block: z0, z1, first and last bearing diameter, 1 for bearings;
% teeth is the place of the block of the teeth, 0 for none
B = zeros(0, 5);
teeth = 0;
for s = item
    if strcmp(s.role, 'teeth')
        teeth = size(B, 1) + 1;
    end
    brg = strcmp(s.role, 'journal');
    if ~brg
        B(end + 1, :) = [s.z0, s.z1, 0, 0, 0]; %#ok<AGROW>
    elseif ~isempty(B) && B(end, 5) && s.z0 - B(end, 2) < TOUCH
        B(end, [2 4]) = [s.z1, s.D_brg];
    else
        B(end + 1, :) = [s.z0, s.z1, s.D_brg, s.D_brg, 1]; %#ok<AGROW>
    end
end
collar = zeros(0, 4);
n = size(B, 1);
j = find(B(:, 5)).';
if isempty(j)
    bare = zeros(0, 2);
    return
end

% the bearings with a shoulder and its side, 1 towards larger z
share = true;                                            % two shoulders share the room between them
if teeth
    share = false;
    beside = teeth + [-1, 1];
    beside = beside(beside >= 1 & beside <= n);
    beside = beside(B(beside, 5) > 0);
    want = [beside.', sign(teeth - beside.')];
elseif isempty(flange)
    at = mean(B(:, 1:2), 2).';
    middle = (at(j(1)) + at(j(end))) / 2;
    if isscalar(j)
        middle = (lo + hi) / 2;
    end
    want = [max(j(at(j) <= middle)), 1];
    right = min(j(at(j) > middle));
    if isscalar(j) && ~isempty(right)
        want = [right, -1];
    elseif ~isempty(right) && right == want(1) + 1       % nothing sits between the two
        want(2, :) = [right, -1];
    end
elseif flange.side > 0
    want = [j(end), 1];
    want = want(j(end) == n, :);
else
    want = [j(1), -1];
    want = want(j(1) == 1, :);
end

% the room at each face of a block ends at the next block, the flange or the end of the shaft
before = [lo; B(1:n - 1, 2)];
after = [B(2:n, 1); hi];
if ~isempty(flange) && flange.side > 0
    after(n) = flange.z;
elseif ~isempty(flange)
    before(1) = flange.z + flange.t;
end
held = false(1, n);
for k = 1:size(want, 1)
    [i, side] = deal(want(k, 1), want(k, 2));
    if side > 0
        [face, D, room] = deal(B(i, 2), B(i, 4), after(i) - B(i, 2));
    else
        [face, D, room] = deal(B(i, 1), B(i, 3), B(i, 1) - before(i));
    end
    if share
        room = room / size(want, 1);
    end
    held(i) = true;                                      % by the neighbour where there is no room
    if room > TOUCH
        height = gbd.cad.rule('shoulder_ratio') * (D - spec.d_o) / 2;
        width = min(height, room);
        % no ring that clears the fillet fits between it and its neighbour
        if room - width < gbd.cad.rule('spacer_least') + gbd.cad.rule('shoulder_fillet')
            width = room;
        end
        z = sort([face, face + side * width]);
        if teeth && isfield(spec, 'clear') && max(B(teeth, 1) - z(2), z(1) - B(teeth, 2)) < spec.clear
            held(i) = false;                             % the hob would hit it
            continue
        end
        collar(end + 1, :) = [z, spec.d_o / 2 + height, face]; %#ok<AGROW>
    end
end
bare = B(B(:, 5).' & ~held, 1:2);
end

function seg = outline(z, R, r_i)
% The closed profile (r, z), anticlockwise from the bore at the first end.
c = gbd.cad.rule('shaft_edge_chamfer');
f0 = gbd.cad.rule('shoulder_fillet');
L = diff(z);
seg = struct('type', {}, 'p', {}, 'c', {}, 'ccw', {});
at = [r_i, z(1)];
c1 = min([c, (R(1) - r_i) / 2, L(1) / 2]);
to([R(1) - c1, z(1)]);
to([R(1), z(1) + c1]);
for k = 1:numel(R) - 1
    s = z(k + 1);
    up = R(k + 1) > R(k);
    f = min([f0, abs(R(k + 1) - R(k)) / 2, L(k + ~up) / 2]);
    if up
        to([R(k), s - f]);
        to([R(k) + f, s], [R(k) + f, s - f]);
        to([R(k + 1), s]);
    else
        to([R(k), s]);
        to([R(k + 1) + f, s]);
        to([R(k + 1), s + f], [R(k + 1) + f, s + f]);
    end
end
c2 = min([c, (R(end) - r_i) / 2, L(end) / 2]);
to([R(end), z(end) - c2]);
to([R(end) - c2, z(end)]);
to([r_i, z(end)]);
to([r_i, z(1)]);

    function to(q, centre)
        % A line to q, or the arc about centre, which every corner of a shaft runs clockwise.
        if nargin > 1
            seg(end + 1) = struct('type', 'arc', 'p', [at; q], 'c', centre, 'ccw', false);
        elseif norm(q - at) > 1e-9
            seg(end + 1) = struct('type', 'line', 'p', [at; q], 'c', [], 'ccw', false);
        else
            return
        end
        at = q;
    end
end
