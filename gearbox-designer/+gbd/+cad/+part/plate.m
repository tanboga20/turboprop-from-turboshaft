function p = plate(id, spec)
%PLATE The part of the housing between its halves: a bolted plate with bearing seats.
%   p = gbd.cad.part.plate(id, spec), a part of gbd.cad.newPart. Lengths in mm, in the frame
%   of the assembly as gbd.cad.part.housing. A wall with bearings between two gear stages has
%   to be a part of its own: one with a half of the housing it would shut a stage in. Fields
%   of spec:
%     z0, z1    its two faces, each the joint with a half
%     circles   the outline of the housing at the joint, rows [x y D]
%     seats     rows [x y D B z0], the bearings; z0 is the first face of the seat. A seat that
%               does not reach a face of the plate is made longer up to it
%     passes    rows [x y d], holes for shafts without a bearing
%     relief    rows [x y d z0 z1], room cut out of the bosses for a gear that turns beside them
%     wall      thickness of the bosses round the seats; [] or missing: rule housing_wall
%
%   Features in the order they are built:
%     'Flange'        the plate, with the outline of the joint flanges of the halves ('Pad')
%     'Boss_<k>'      round seat k, the diameter D and twice the wall ('Pad')
%     'Relief_<k>'    ('Pocket'), only where the bosses are, beyond the faces of the plate
%     'Bore_<k>'      seat k, then the passes ('Pocket')
%     'FlangeHoles'   the bolt holes, those of the halves ('Pocket')
%     'DowelHoles'    two holes of housing_dowel_d, those of the halves ('Pocket')
%   args as those of gbd.cad.part.housing. Volume in closed form, section by section. Group 4,
%   material a357.
%     surfaces  seat_<k> (bearing_seat_housing); joint (joint_face, at z0) and joint_front
%               (seal_face, at z1), the two faces that seal against the halves; bolt_holes
%               (bolt_hole) and dowel_holes (dowel_hole), each all holes of its kind together
%     refs      AXIS_Z, REF_A at z0, AXIS_<k> the axis of seat k; each with its place center
%     params    source 'spec.<field>' for a value of the call, 'rule:<id>' for a rule
%   Error gbd:cad:housing for a plate without thickness or a relief that cuts into it.

w = gbd.cad.rule('housing_wall');
source = 'rule:housing_wall';
if isfield(spec, 'wall') && ~isempty(spec.wall)
    w = spec.wall;
    source = 'spec.wall';
end
z = [spec.z0, spec.z1];
relief = reshape(spec.relief, [], 5);
if ~(z(2) > z(1)) || any(relief(:, 4) < z(2) - 1e-6 & relief(:, 5) > z(1) + 1e-6)
    error('gbd:cad:housing', 'The specification makes no plate: it needs a thickness, and no relief may cut into it.');
end
bolt = [];
if isfield(spec, 'bolt')
    bolt = spec.bolt;
end
bolt = gbd.cad.plan.jointSize(bolt);
[flange, bolts, pins] = gbd.cad.part.jointRing(spec.circles, bolt);
[d_bolt, d_dowel] = deal(bolt.hole, gbd.cad.rule('housing_dowel_d'));
seats = reshape(spec.seats, [], 5);
seats = seatsThrough([seats(:, [1 2 3 5]), seats(:, 5) + seats(:, 4), nan(size(seats, 1), 1)], z, 1e-6);
passes = reshape(spec.passes, [], 3);
passes = [passes, repmat([z, NaN], size(passes, 1), 1)];
holes = [seats; passes];
bosses = seats + [0 0 2 * w 0 0 0];

pad = @(name, outline, circles, z) {name, 'Pad', 1, struct('outline', outline, 'circles', circles, 'z0', z(1), 'z1', z(2))};
cut = @(name, circles, z) {name, 'Pocket', 1, struct('outline', [], 'circles', circles, 'z0', z(1), 'z1', z(2))};
feats = pad('Flange', flange, [], z);
for k = 1:size(seats, 1)
    feats(end + 1, :) = pad(sprintf('Boss_%d', k), [], bosses(k, 1:3), bosses(k, 4:5)); %#ok<AGROW>
end
for k = 1:size(relief, 1)
    feats(end + 1, :) = cut(sprintf('Relief_%d', k), relief(k, 1:3), relief(k, 4:5)); %#ok<AGROW>
end
for k = 1:size(holes, 1)
    feats(end + 1, :) = cut(sprintf('Bore_%d', k), holes(k, 1:3), holes(k, 4:5)); %#ok<AGROW>
end
feats = [feats; cut('FlangeHoles', [bolts, repmat(d_bolt, size(bolts, 1), 1)], z); ...
    cut('DowelHoles', [pins, repmat(d_dowel, 2, 1)], z)];

p = gbd.cad.newPart(id, 'housing');
p.group = 4;
p.make_buy = 'make';
p.material = 'a357';
p.qty = 1;
p.features = cell2struct([feats(:, 1:2), repmat({'PartBody'}, size(feats, 1), 1), feats(:, 3:4)], ...
    {'name', 'type', 'body', 'count', 'args'}, 2).';

cuts = unique([z.'; reshape(holes(:, 4:5), [], 1); reshape(relief(:, 4:5), [], 1)]);
V = 0;
for k = 1:numel(cuts) - 1
    at = (cuts(k) + cuts(k + 1)) / 2;
    in = @(X) X(X(:, 4) < at & X(:, 5) > at, 1:3);
    gone = [in(relief); in(holes)];
    if at > z(1) && at < z(2)
        A = housingArea(flange, [in(bosses); gone]) - housingArea([], gone);
    else
        A = housingArea([], [in(bosses); gone]) - housingArea([], gone);
    end
    V = V + A * (cuts(k + 1) - cuts(k));
end
p.volume_mm3 = V - pi / 4 * (size(bolts, 1) * d_bolt^2 + 2 * d_dowel^2) * diff(z);
p.mass_kg = p.volume_mm3 * gbd.cad.material(p.material).rho * p.fill;

rows = {
    'length', diff(z), 'mm', 'spec.z0, spec.z1'
    'wall', w, 'mm', source
    'flange_w', bolt.width, 'mm', 'spec.bolt'
    'flange_t', diff(z), 'mm', 'spec.z0, spec.z1'
    'd_bolt', bolt.d, 'mm', 'spec.bolt'
    'd_bolt_hole', d_bolt, 'mm', 'spec.bolt'
    'n_bolts', size(bolts, 1), '–', 'rule:housing_bolt_pitch'
    'n_dowels', size(pins, 1), '–', 'rule:housing_dowel_d'
    'd_dowel', d_dowel, 'mm', 'rule:housing_dowel_d'};
circles = unique(spec.circles, 'rows', 'stable');
for k = 1:size(circles, 1)
    rows(end + 1, :) = {sprintf('outline_d_%d', k), circles(k, 3), 'mm', 'spec.circles'}; %#ok<AGROW>
end
faces = cell(0, 6);
lines = {'AXIS_Z', 'line', NaN, 'axis', [0 0]; 'REF_A', 'plane', z(1), 'axial', [0 0]};
for k = 1:size(seats, 1)
    q = seats(k, :);
    rows(end + 1, :) = {sprintf('seat_d_%d', k), q(3), 'mm', 'spec.seats'}; %#ok<AGROW>
    rows(end + 1, :) = {sprintf('seat_b_%d', k), q(5) - q(4), 'mm', 'spec.seats'}; %#ok<AGROW>
    faces(end + 1, :) = {sprintf('seat_%d', k), 'bearing_seat_housing', q(3), q(4), q(5), q(1:2)}; %#ok<AGROW>
    lines(end + 1, :) = {sprintf('AXIS_%d', k), 'line', NaN, 'axis', q(1:2)}; %#ok<AGROW>
end
faces = [faces; {'joint', 'joint_face', NaN, z(1), z(1), [0 0]
    'joint_front', 'seal_face', NaN, z(2), z(2), [0 0]
    'bolt_holes', 'bolt_hole', d_bolt, z(1), z(2), [0 0]
    'dowel_holes', 'dowel_hole', d_dowel, z(1), z(2), [0 0]}];
p.params = cell2struct(rows, {'name', 'value', 'unit', 'source'}, 2).';
p.surfaces = cell2struct(faces, {'id', 'type', 'd', 'z0', 'z1', 'center'}, 2).';
p.refs = cell2struct(lines, {'name', 'type', 'z', 'use', 'center'}, 2).';
end
