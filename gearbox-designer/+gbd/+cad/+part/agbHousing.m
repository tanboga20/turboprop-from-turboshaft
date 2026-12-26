function p = agbHousing(id, spec)
%AGBHOUSING One half of the housing of the accessory gearbox: a tray with bearing seats, pads and
%   the bosses of its mounting bolts.
%   p = gbd.cad.part.agbHousing(id, spec), a part of gbd.cad.newPart in the frame of the
%   assembly, group 6, material a357. Lengths in mm. Fields of spec:
%     name      {tr, en}
%     circles   rows [x y D]: the outside is the outline about them (gbd.cad.hullOutline)
%     z         [z_wall z_joint]: the outer face of the end wall and the parting plane, either
%               one the higher
%     wall      thickness of the end wall and of the shell
%     bosses    rows [x y D z0 z1], solid discs about seats, columns and feet; they may run into
%               the wall and into each other and may stand out of the tray
%     pads      rows [x y D z0 z1], the solid discs of the drive pads outside the end wall
%     cores     rows [x y D z0 z1], room cut out of the pads from the inside; each within its pad
%               and the wall behind it. What stands in them again is a boss
%     holes     rows [x y D z0 z1], what is bored at the end: seats, passes, seal seats, pilot
%               recesses, studs, bolts. Each within the metal that is there
%     groups    cellstr, one name per row of holes: rows of one name are one 'Pocket'. The holes
%               of a group have the same ends and do not touch each other
%     seats     rows [x y D z0 z1] of the bearings, for the surfaces
%     axes      rows [x y], the references AXIS_1, AXIS_2, ...
%     params    rows {name, value, unit, source}
%     surfaces  rows {id, type, d, z0, z1, [x y]}
%
%   Features in their order: 'Shell' ('Pad'), 'Flange' (as those of gbd.cad.part.housing: its
%   width, thickness, bolts and dowels), 'Pad_<k>', 'Cavity' ('Pocket'), 'Core_<k>', 'Boss_<k>'
%   ('Pad'), the groups of holes, 'FlangeHoles', 'DowelHoles' ('Pocket').
%   Volume in closed form, section by section between the heights at which something starts or
%   ends (housingArea).
%   Error gbd:cad:agb for a tray that is not deeper than its wall and flange.

w = spec.wall;
bolt = gbd.cad.plan.jointSize([]);                       % M6 8.8, the least joint of the app
[width, t, d_bolt, d_dowel] = deal(bolt.width, gbd.cad.rule('housing_flange_t'), bolt.hole, gbd.cad.rule('housing_dowel_d'));
up = sign(spec.z(2) - spec.z(1));                        % from the wall to the joint
if abs(diff(spec.z)) <= w + 1e-6 || abs(diff(spec.z)) < t
    error('gbd:cad:agb', 'The half %s is no deeper than its wall and its flange.', id);
end
Zs = sort(spec.z);
Zf = sort([spec.z(2), spec.z(2) - up * t]);
Zc = sort([spec.z(1) + up * w, spec.z(2)]);
outer = gbd.cad.hullOutline(spec.circles);
inner = gbd.cad.hullOutline(movedCircles(spec.circles, -2 * w));
[flange, bolts, pins] = gbd.cad.part.jointRing(spec.circles, bolt);

pad = @(name, outline, circles, z) {name, 'Pad', struct('outline', outline, 'circles', circles, 'z0', z(1), 'z1', z(2))};
cut = @(name, outline, circles, z) {name, 'Pocket', struct('outline', outline, 'circles', circles, 'z0', z(1), 'z1', z(2))};
F = [pad('Shell', outer, [], Zs); pad('Flange', flange, [], Zf)];
for k = 1:size(spec.pads, 1)
    F(end + 1, :) = pad(sprintf('Pad_%d', k), [], spec.pads(k, 1:3), sort(spec.pads(k, 4:5))); %#ok<AGROW>
end
F(end + 1, :) = cut('Cavity', inner, [], Zc);
for k = 1:size(spec.cores, 1)
    F(end + 1, :) = cut(sprintf('Core_%d', k), [], spec.cores(k, 1:3), sort(spec.cores(k, 4:5))); %#ok<AGROW>
end
for k = 1:size(spec.bosses, 1)
    F(end + 1, :) = pad(sprintf('Boss_%d', k), [], spec.bosses(k, 1:3), sort(spec.bosses(k, 4:5))); %#ok<AGROW>
end
for g = unique(spec.groups, 'stable')
    on = strcmp(spec.groups, g{1});
    H = spec.holes(on, :);
    F(end + 1, :) = cut(g{1}, [], H(:, 1:3), sort(H(1, 4:5))); %#ok<AGROW>
end
F(end + 1, :) = cut('FlangeHoles', [], [bolts, repmat(d_bolt, size(bolts, 1), 1)], Zf);
F(end + 1, :) = cut('DowelHoles', [], [pins, repmat(d_dowel, 2, 1)], Zf);

p = gbd.cad.newPart(id, 'housing');
[p.name_tr, p.name_en] = deal(spec.name{:});
[p.group, p.make_buy, p.material, p.qty] = deal(6, 'make', 'a357', 1);
n = size(F, 1);
p.features = cell2struct([F(:, 1:2), repmat({'PartBody', 1}, n, 1), F(:, 3)], {'name', 'type', 'body', 'count', 'args'}, 2).';

% ---- the volume, section by section
rows = @(X) [X(:, 1:3), sort(X(:, 4:5), 2)];
[P, C, B, H] = deal(rows(spec.pads), rows(spec.cores), rows(spec.bosses), rows(spec.holes));
z = unique(round([Zs, Zf, Zc, reshape([P(:, 4:5); C(:, 4:5); B(:, 4:5); H(:, 4:5)], 1, [])], 9));
V = 0;
for k = 1:numel(z) - 1
    at = (z(k) + z(k + 1)) / 2;
    in = @(X) X(X(:, 4) < at & X(:, 5) > at, 1:3);
    within = @(Z) at > Z(1) && at < Z(2);
    [Pk, Ck, Bk, Hk] = deal(in(P), in(C), in(B), in(H));
    [shell, hollow] = deal([]);
    if within(Zs)
        shell = outer;
    end
    if within(Zf)
        shell = flange;
    end
    if within(Zc)
        hollow = inner;
    end
    A = housingArea(shell, [Pk; Bk]) - housingArea([], Hk);
    if ~isempty(hollow) || ~isempty(Ck)
        A = A - housingArea(hollow, [Ck; Bk]) + housingArea([], Bk);
    end
    V = V + A * (z(k + 1) - z(k));
end
p.volume_mm3 = V - pi / 4 * (size(bolts, 1) * d_bolt^2 + 2 * d_dowel^2) * t;
p.mass_kg = p.volume_mm3 * gbd.cad.material(p.material).rho * p.fill;

list = [{'length', diff(Zs), 'mm', 'layout'; 'wall', w, 'mm', 'rule:housing_wall'
    'flange_w', width, 'mm', 'rule:housing_flange_width'; 'flange_t', t, 'mm', 'rule:housing_flange_t'
    'd_bolt_hole', d_bolt, 'mm', 'ISO 273'; 'n_bolts', size(bolts, 1), '–', 'rule:housing_bolt_pitch'
    'n_dowels', 2, '–', 'rule:housing_dowel_d'; 'd_dowel', d_dowel, 'mm', 'rule:housing_dowel_d'}; spec.params];
faces = cell(0, 6);
for k = 1:size(spec.seats, 1)
    q = [spec.seats(k, 1:3), sort(spec.seats(k, 4:5))];
    faces(end + 1, :) = {sprintf('seat_%d', k), 'bearing_seat_housing', q(3), q(4), q(5), q(1:2)}; %#ok<AGROW>
    list(end + 1, :) = {sprintf('seat_d_%d', k), q(3), 'mm', 'layout'}; %#ok<AGROW>
end
back = Zf(1 + (up < 0));
faces = [faces; spec.surfaces; {'joint', 'joint_face', NaN, spec.z(2), spec.z(2), [0 0]
    'flange', 'flange_face', NaN, back, back, [0 0]}];
p.params = cell2struct(list, {'name', 'value', 'unit', 'source'}, 2).';
p.surfaces = cell2struct(faces, {'id', 'type', 'd', 'z0', 'z1', 'center'}, 2).';
lines = {'AXIS_Z', 'line', NaN, 'axis', [0 0]; 'REF_A', 'plane', spec.z(2), 'axial', [0 0]};
for k = 1:size(spec.axes, 1)
    lines(end + 1, :) = {sprintf('AXIS_%d', k), 'line', NaN, 'axis', spec.axes(k, :)}; %#ok<AGROW>
end
p.refs = cell2struct(lines, {'name', 'type', 'z', 'use', 'center'}, 2).';
end
