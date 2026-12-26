function parts = housingParts(h)
%HOUSINGPARTS The parts of the housing: two halves and, between two stages, a plate.
%   parts = gbd.cad.plan.housingParts(h): 'housing_rear', 'housing_mid' where h.joint has
%   two planes, and 'housing_front'. Fields of h, lengths in mm in the frame of the assembly:
%     circles   the outline round the stages, rows [x y D] (gbd.cad.hullOutline)
%     zones     rows [z0 z1 D] along z that follow each other: D is NaN for that outline, else
%               the diameter of a nose, a cylinder about the output axis
%     joint     z of the parting plane, or of the two faces of the plate
%     walls     struct array of gbd.cad.plan.wall
%     relief    rows [x y d z0 z1], room for a gear beside the bosses of the plate, [] for none
%     mass      the housing of the mass model [kg], shared by the volumes of the parts; left
%               out, the parts have no mass_model_kg
%     wall      thickness of shell, walls and bosses; left out: rule housing_wall
%     thick     a struct with the thickness of each zone (gbd.cad.plan.thickness) in place of wall
%     ribs      n, t and L of the gussets round the noses (gbd.cad.plan.ribs); left out or []:
%               none
%     bolt      thread and class of the bolts of the joint; left out or []: M6 8.8
%   The halves and the plate have the same bolts and dowels. A seat of a ring gear is a sleeve
%   over the width of the ring on its wall. Its surface has the id ring_seat_<k> and the type
%   ring_seat. The last ones drawn are kept: the next plan of the design asks for the same.

shape = rmfield(h, intersect(fieldnames(h), {'mass', 'bolt'}));
bolt = {'M6', '8.8'};
if isfield(h, 'bolt') && ~isempty(h.bolt)
    bolt = {h.bolt.thread, h.bolt.class};
end
shape.bolt = struct('thread', bolt{1}, 'class', bolt{2});
parts = gbd.calc.shared.remember('housing_parts', {shape}, @() drawn(shape), 12);
if isfield(h, 'mass')
    V = [parts.volume_mm3];
    for k = 1:numel(parts)
        parts(k).mass_model_kg = h.mass * V(k) / sum(V);
    end
end
end

function parts = drawn(h)
t = [];
if isfield(h, 'wall')
    t = h.wall;
end
if isfield(h, 'thick') && ~isempty(h.thick)
    t = h.thick;
end
t = gbd.cad.plan.thickness(t);
bolt = h.bolt;
gussets = gbd.cad.plan.ribs(h);
for k = size(h.zones, 1):-1:1
    circles = h.circles;
    if ~isnan(h.zones(k, 3))
        circles = [0 0 h.zones(k, 3)];
    end
    zones(k) = struct('z0', h.zones(k, 1), 'z1', h.zones(k, 2), 'circles', circles, 'nose', ~isnan(h.zones(k, 3)));
end
ends = [h.zones(1, 1), h.joint(1); h.joint(end), h.zones(end, 2)];
names = {'rear', 'front'};
map = {'spec.z0, spec.z1', 'layout'; 'spec.zones', 'L.env.D_z'; 'spec.circles', 'L.env.D_z'; ...
    'spec.walls', 'layout'; 'spec.seats', 'layout'; 'spec.bolt', 'calc:gbd.cad.plan.jointBolt'; ...
    'spec.wall', 'rule:housing_wall'};
if ~isequal(t, gbd.cad.plan.thickness())
    map{end, 2} = 'calc:gbd.cad.plan.choices';       % walls chosen for this design
end
half = cell(1, 2);
for k = 1:2
    walls = h.walls(strcmp({h.walls.part}, names{k}));
    p = gbd.cad.part.housing(['housing_' names{k}], struct('half', names{k}, 'z0', ends(k, 1), ...
        'z1', ends(k, 2), 'joint', h.joint(1 + (k == 2) * (numel(h.joint) - 1)), 'thick', t, ...
        'zones', zones, 'walls', walls, 'dowels', true, 'bolt', bolt, 'ribs', [gussets(strcmp({gussets.part}, names{k})).args]));
    n = 0;
    for w = walls([walls.ring])
        s = find(abs([p.surfaces.d] - w.seats(3)) < 1e-6 & abs([p.surfaces.z0] - w.seats(5)) < 1e-6, 1);
        n = n + 1;
        p.surfaces(s).id = sprintf('ring_seat_%d', n);
        p.surfaces(s).type = 'ring_seat';
    end
    half{k} = p;
end
parts = [half{:}];
w = h.walls(strcmp({h.walls.part}, 'mid'));
if ~isempty(w)
    mid = gbd.cad.part.plate('housing_mid', struct('z0', h.joint(1), 'z1', h.joint(2), 'circles', h.circles, ...
        'seats', w.seats, 'passes', w.passes, 'relief', h.relief, 'wall', t.hub, 'bolt', bolt));
    parts = [half{1}, mid, half{2}];
end
for k = 1:numel(parts)
    p = gbd.cad.plan.sources(parts(k), map);
    for j = find(startsWith({p.params.name}, 'outline_d_'))
        if ~any(abs(h.circles(:, 3) - p.params(j).value) < 1e-9)
            p.params(j).source = 'layout';           % a nose
        end
    end
    parts(k) = gbd.cad.plan.place(p, [0 0 0]);
end
end
